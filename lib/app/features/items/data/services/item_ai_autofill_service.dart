import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:bokrah_retailer/app/features/categories/domain/entities/category_entity.dart';
import 'package:bokrah_retailer/app/features/companies/domain/entities/company_entity.dart';
import 'package:bokrah_retailer/app/features/departments/domain/entities/department_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_ai_suggestion.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/services/local_item_autofill_engine.dart';

/// Runtime configuration for [ItemAiAutofillService].
class ItemAiConfig {
  final ItemAiProvider provider;
  final String apiKey;
  final String model;
  final String baseUrl;

  const ItemAiConfig({
    this.provider = ItemAiProvider.gemini,
    this.apiKey = '',
    this.model = '',
    this.baseUrl = '',
  });

  static const String defaultGeminiModel = 'gemini-2.5-flash';
  static const String defaultOpenAiModel = 'gpt-4o-mini';
  static const String defaultOpenAiBaseUrl = 'https://api.openai.com/v1';

  String get effectiveModel {
    final trimmed = model.trim();
    if (trimmed.isNotEmpty) return trimmed;
    return switch (provider) {
      ItemAiProvider.gemini => defaultGeminiModel,
      ItemAiProvider.openai => defaultOpenAiModel,
      ItemAiProvider.offline => '',
    };
  }

  String get effectiveOpenAiBaseUrl {
    final trimmed = baseUrl.trim();
    if (trimmed.isEmpty) return defaultOpenAiBaseUrl;
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  String get effectiveApiKey {
    final trimmed = apiKey.trim();
    if (trimmed.isNotEmpty) return trimmed;
    return switch (provider) {
      ItemAiProvider.gemini => const String.fromEnvironment(
        'GEMINI_API_KEY',
        defaultValue: '',
      ),
      ItemAiProvider.openai => const String.fromEnvironment(
        'OPENAI_API_KEY',
        defaultValue: '',
      ),
      ItemAiProvider.offline => '',
    };
  }
}

/// Hybrid AI item auto-fill service.
///
/// Calls Gemini or an OpenAI-compatible API when configured with an API key,
/// and automatically falls back to [LocalItemAutofillEngine] when offline,
/// unconfigured, or if the remote API fails.
class ItemAiAutofillService {
  final http.Client _client;
  final Duration timeout;

  ItemAiAutofillService({
    http.Client? client,
    this.timeout = const Duration(seconds: 18),
  }) : _client = client ?? http.Client();

  Future<ItemAiSuggestion> suggestItem({
    required String itemName,
    required ItemAiConfig config,
    bool isArabic = true,
    List<DepartmentEntity> departments = const [],
    List<CategoryEntity> categories = const [],
    List<CompanyEntity> companies = const [],
  }) async {
    final trimmed = itemName.trim();
    if (trimmed.isEmpty) {
      return const ItemAiSuggestion();
    }

    final localBaseline = LocalItemAutofillEngine.suggest(
      itemName: trimmed,
      isArabic: isArabic,
      departments: departments,
      categories: categories,
      companies: companies,
    );

    if (config.provider == ItemAiProvider.offline) {
      return localBaseline;
    }

    final apiKey = config.effectiveApiKey;
    if (apiKey.isEmpty) {
      return localBaseline;
    }

    try {
      final prompt = _buildPrompt(
        itemName: trimmed,
        isArabic: isArabic,
        departments: departments,
        categories: categories,
        companies: companies,
      );

      final rawJsonText = switch (config.provider) {
        ItemAiProvider.gemini => await _callGemini(
          apiKey: apiKey,
          model: config.effectiveModel,
          prompt: prompt,
        ),
        ItemAiProvider.openai => await _callOpenAi(
          apiKey: apiKey,
          model: config.effectiveModel,
          baseUrl: config.effectiveOpenAiBaseUrl,
          prompt: prompt,
        ),
        ItemAiProvider.offline => '',
      };

      final parsed = _parseSuggestionJson(
        rawJsonText,
        source: config.provider == ItemAiProvider.gemini
            ? ItemAiSuggestionSource.gemini
            : ItemAiSuggestionSource.openai,
        departments: departments,
        categories: categories,
        companies: companies,
        fallback: localBaseline,
      );

      if (parsed != null && !parsed.isEmpty) {
        return parsed;
      }

      return localBaseline.copyWith(
        fallbackReason: 'AI returned an empty response.',
      );
    } catch (e) {
      return localBaseline.copyWith(fallbackReason: _summarizeError(e));
    }
  }

  Future<String> _callGemini({
    required String apiKey,
    required String model,
    required String prompt,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${Uri.encodeQueryComponent(apiKey)}',
    );

    final response = await _client
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt},
                ],
              },
            ],
            'generationConfig': {
              'temperature': 0.2,
              'responseMimeType': 'application/json',
            },
          }),
        )
        .timeout(timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Gemini HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('Gemini returned no candidates');
    }
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    final text = parts != null && parts.isNotEmpty
        ? (parts.first['text'] as String? ?? '')
        : '';
    return text;
  }

  Future<String> _callOpenAi({
    required String apiKey,
    required String model,
    required String baseUrl,
    required String prompt,
  }) async {
    final uri = Uri.parse('$baseUrl/chat/completions');

    final response = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': model,
            'temperature': 0.2,
            'response_format': {'type': 'json_object'},
            'messages': [
              {
                'role': 'system',
                'content':
                    'You are a retail POS catalog assistant. Always respond with valid JSON only.',
              },
              {'role': 'user', 'content': prompt},
            ],
          }),
        )
        .timeout(timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('OpenAI HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('OpenAI returned no choices');
    }
    final message = choices.first['message'] as Map<String, dynamic>?;
    return message?['content'] as String? ?? '';
  }

  String _buildPrompt({
    required String itemName,
    required bool isArabic,
    required List<DepartmentEntity> departments,
    required List<CategoryEntity> categories,
    required List<CompanyEntity> companies,
  }) {
    final lang = isArabic ? 'Arabic' : 'English';
    final deptList = departments
        .where((d) => d.id != null)
        .take(40)
        .map((d) => '${d.id}:${d.name}')
        .join(', ');
    final catList = categories
        .where((c) => c.id != null)
        .take(60)
        .map((c) => '${c.id}:${c.name}')
        .join(', ');
    final compList = companies
        .where((c) => c.id != null)
        .take(40)
        .map((c) => '${c.id}:${c.localizedName(isArabic)}')
        .join(', ');

    return '''
Generate logical retail POS item details in $lang for the item name: "$itemName".

Existing store catalog options (pick matching IDs only if clearly relevant, otherwise null):
- Departments: [${deptList.isEmpty ? 'none' : deptList}]
- Categories: [${catList.isEmpty ? 'none' : catList}]
- Companies: [${compList.isEmpty ? 'none' : compList}]

Return ONLY a single JSON object with these keys:
{
  "subname": string or null (short model/size/variant subtitle),
  "popularNames": array of up to 3 common/local search aliases,
  "usageStatus": "new" | "renew" | "used",
  "departmentId": integer from Departments above or null,
  "categoryId": integer from Categories above or null,
  "companyId": integer from Companies above or null,
  "companyName": string or null (manufacturer/company name if known),
  "brand": string or null (brand name if known),
  "manufactureYear": integer (1900..2100) or null,
  "shortDescription": concise 1-sentence POS/invoice summary,
  "fullDescription": 2-3 sentence detailed product description,
  "baseUnitName": logical smallest selling unit (e.g. حبة/متر/كيلوجرام/لتر or Piece/Meter/Kilogram/Liter),
  "extraUnits": array of logical larger packaging units: [{"name": string, "quantityInParent": number > 0, "parentUnitName": string or null}],
  "colors": array of color names if applicable or implied by the item name,
  "advantages": array of 2-4 concise practical selling points
}
Make the units and packaging strictly logical for "$itemName" (for example, electrical cable -> base "متر", roll "لفة" = 100 or 305; bottled drink -> base "حبة", pack "شدة" = 6, carton "كرتون" = 24; smartphone -> base "حبة" with empty extraUnits).
''';
  }

  ItemAiSuggestion? _parseSuggestionJson(
    String rawText, {
    required ItemAiSuggestionSource source,
    required List<DepartmentEntity> departments,
    required List<CategoryEntity> categories,
    required List<CompanyEntity> companies,
    required ItemAiSuggestion fallback,
  }) {
    final cleaned = _stripCodeFences(rawText);
    if (cleaned.isEmpty) return null;

    final dynamic decoded = jsonDecode(cleaned);
    if (decoded is! Map<String, dynamic>) return null;

    final validDeptIds = departments.map((d) => d.id).whereType<int>().toSet();
    final validCatIds = categories.map((c) => c.id).whereType<int>().toSet();
    final validCompIds = companies.map((c) => c.id).whereType<int>().toSet();

    final parsedDeptId = _asInt(decoded['departmentId']);
    final parsedCatId = _asInt(decoded['categoryId']);
    final parsedCompId = _asInt(decoded['companyId']);
    final parsedYear = _asInt(decoded['manufactureYear']);

    final rawUnits = decoded['extraUnits'];
    final parsedUnits = <SuggestedUnit>[];
    if (rawUnits is List) {
      for (final entry in rawUnits) {
        if (entry is! Map) continue;
        final name = _asNonEmptyString(entry['name']);
        final qty = _asDouble(entry['quantityInParent']);
        if (name != null && qty != null && qty > 0) {
          parsedUnits.add(
            SuggestedUnit(
              name: name,
              quantityInParent: qty,
              parentUnitName: _asNonEmptyString(entry['parentUnitName']),
              generalName: _asNonEmptyString(entry['generalName']),
            ),
          );
        }
      }
    }

    final usageRaw = _asNonEmptyString(decoded['usageStatus']);
    final baseUnit =
        _asNonEmptyString(decoded['baseUnitName']) ?? fallback.baseUnitName;

    return ItemAiSuggestion(
      subname: _asNonEmptyString(decoded['subname']) ?? fallback.subname,
      popularNames: _asStringList(decoded['popularNames']),
      usageStatus: usageRaw != null
          ? ItemUsageStatus.fromString(usageRaw)
          : fallback.usageStatus,
      departmentId:
          (parsedDeptId != null && validDeptIds.contains(parsedDeptId))
          ? parsedDeptId
          : fallback.departmentId,
      categoryId: (parsedCatId != null && validCatIds.contains(parsedCatId))
          ? parsedCatId
          : fallback.categoryId,
      companyId: (parsedCompId != null && validCompIds.contains(parsedCompId))
          ? parsedCompId
          : fallback.companyId,
      companyName:
          _asNonEmptyString(decoded['companyName']) ?? fallback.companyName,
      brand: _asNonEmptyString(decoded['brand']) ?? fallback.brand,
      manufactureYear:
          (parsedYear != null && parsedYear >= 1900 && parsedYear <= 2100)
          ? parsedYear
          : fallback.manufactureYear,
      shortDescription:
          _asNonEmptyString(decoded['shortDescription']) ??
          fallback.shortDescription,
      fullDescription:
          _asNonEmptyString(decoded['fullDescription']) ??
          fallback.fullDescription,
      baseUnitName: baseUnit,
      extraUnits: parsedUnits,
      colors: _asStringList(decoded['colors']),
      advantages: _asStringList(decoded['advantages']),
      source: source,
    );
  }

  static String _stripCodeFences(String text) {
    var s = text.trim();
    if (s.startsWith('```')) {
      final firstNewline = s.indexOf('\n');
      if (firstNewline != -1) {
        s = s.substring(firstNewline + 1);
      }
      if (s.endsWith('```')) {
        s = s.substring(0, s.length - 3);
      }
    }
    return s.trim();
  }

  static String? _asNonEmptyString(dynamic value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static double? _asDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  static List<String> _asStringList(dynamic value) {
    if (value is! List) return const [];
    final out = <String>[];
    for (final item in value) {
      if (item is String && item.trim().isNotEmpty) {
        final t = item.trim();
        if (!out.any((e) => e.toLowerCase() == t.toLowerCase())) {
          out.add(t);
        }
      }
    }
    return out;
  }

  static String _summarizeError(Object error) {
    if (error is TimeoutException) return 'Request timed out';
    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    return raw.length > 100 ? '${raw.substring(0, 100)}...' : raw;
  }
}
