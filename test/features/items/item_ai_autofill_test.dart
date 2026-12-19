import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:bokrah_retailer/app/features/categories/domain/entities/category_entity.dart';
import 'package:bokrah_retailer/app/features/companies/domain/entities/company_entity.dart';
import 'package:bokrah_retailer/app/features/departments/domain/entities/department_entity.dart';
import 'package:bokrah_retailer/app/features/items/data/services/item_ai_autofill_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_ai_suggestion.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/services/local_item_autofill_engine.dart';

void main() {
  final departments = [
    DepartmentEntity(id: 1, name: 'الكهرباء والأسلاك'),
    DepartmentEntity(id: 2, name: 'المواد الغذائية والمشروبات'),
    DepartmentEntity(id: 3, name: 'الإلكترونيات والجوالات'),
  ];

  final categories = [
    CategoryEntity(id: 10, name: 'كابلات الشبكة'),
    CategoryEntity(id: 20, name: 'الألبان والعصائر'),
    CategoryEntity(id: 30, name: 'هواتف ذكية'),
  ];

  final companies = [
    CompanyEntity(
      id: 100,
      arabicName: 'شركة المراعي',
      englishName: 'Almarai',
      brands: const ['المراعي', 'لوزين'],
    ),
    CompanyEntity(
      id: 200,
      arabicName: 'شركة الفنار',
      englishName: 'Alfanar',
      brands: const ['الفنار'],
    ),
  ];

  group('LocalItemAutofillEngine', () {
    test(
      'infers meter, 305m roll, color, and electrical dept for CAT6 cable',
      () {
        final suggestion = LocalItemAutofillEngine.suggest(
          itemName: 'سلك شبكة CAT6 أزرق 305م',
          isArabic: true,
          departments: departments,
          categories: categories,
          companies: companies,
        );

        expect(suggestion.baseUnitName, 'متر');
        expect(suggestion.extraUnits.first.name, 'لفة');
        expect(suggestion.extraUnits.first.quantityInParent, 305.0);
        expect(suggestion.colors, contains('أزرق'));
        expect(suggestion.departmentId, 1);
        expect(suggestion.categoryId, 10);
        expect(suggestion.shortDescription, isNotEmpty);
        expect(suggestion.fullDescription, isNotEmpty);
        expect(suggestion.advantages, isNotEmpty);
      },
    );

    test('matches store company and logical dairy units for Almarai milk', () {
      final suggestion = LocalItemAutofillEngine.suggest(
        itemName: 'حليب المراعي 1 لتر',
        isArabic: true,
        departments: departments,
        categories: categories,
        companies: companies,
      );

      expect(suggestion.companyId, 100);
      expect(suggestion.brand, 'المراعي');
      expect(suggestion.departmentId, 2);
      expect(suggestion.categoryId, 20);
      expect(suggestion.baseUnitName, 'حبة');
      expect(
        suggestion.extraUnits.any(
          (u) => u.name == 'كرتون' && u.quantityInParent == 12.0,
        ),
        isTrue,
      );
    });

    test('builds chained UnitEngine hierarchy for bagged cement', () {
      final suggestion = LocalItemAutofillEngine.suggest(
        itemName: 'أسمنت أبيض 2025',
        isArabic: true,
      );

      expect(suggestion.baseUnitName, 'كيلوجرام');
      expect(suggestion.manufactureYear, 2025);
      expect(suggestion.colors, contains('أبيض'));

      final units = LocalItemAutofillEngine.buildUnitsFromSuggestion(
        suggestion,
      );
      final base = units.firstWhere((u) => u.isItemBaseUnit);
      final bag = units.firstWhere((u) => u.name == 'كيس');
      final ton = units.firstWhere((u) => u.name == 'طن');

      expect(base.name, 'كيلوجرام');
      expect(bag.factor, 50.0);
      expect(ton.parentUnitId, bag.id);
      expect(ton.factor, 1000.0);
    });

    test('handles English high-value used device without carton units', () {
      final suggestion = LocalItemAutofillEngine.suggest(
        itemName: 'iPhone 15 Pro Black Used',
        isArabic: false,
      );

      expect(suggestion.usageStatus, ItemUsageStatus.used);
      expect(suggestion.brand, 'Apple');
      expect(suggestion.colors, contains('Black'));
      expect(suggestion.baseUnitName, 'Piece');
      expect(suggestion.extraUnits, isEmpty);
    });
  });

  group('ItemAiAutofillService', () {
    test('uses local engine directly in offline mode', () async {
      final service = ItemAiAutofillService(
        client: MockClient(
          (_) async => throw StateError('No network expected'),
        ),
      );

      final result = await service.suggestItem(
        itemName: 'دهان جوتن أبيض',
        config: const ItemAiConfig(provider: ItemAiProvider.offline),
        isArabic: true,
      );

      expect(result.source, ItemAiSuggestionSource.localFallback);
      expect(result.baseUnitName, 'لتر');
      expect(result.brand, 'جوتن');
    });

    test('parses Gemini JSON response and validates catalog IDs', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.host, 'generativelanguage.googleapis.com');
        final payload = {
          'candidates': [
            {
              'content': {
                'parts': [
                  {
                    'text': '''```json
{
  "subname": "4مم نحاس صافي",
  "popularNames": ["سلك الفنار", "كيبل 4مم"],
  "usageStatus": "new",
  "departmentId": 1,
  "categoryId": 9999,
  "companyId": 200,
  "companyName": "شركة الفنار",
  "brand": "الفنار",
  "manufactureYear": 2025,
  "shortDescription": "سلك كهرباء نحاس عالي الجودة 4مم.",
  "fullDescription": "سلك كهرباء معتمد للتمديدات المنزلية والتجارية.",
  "baseUnitName": "متر",
  "extraUnits": [
    {"name": "لفة", "quantityInParent": 100, "parentUnitName": null}
  ],
  "colors": ["أحمر", "أسود"],
  "advantages": ["عزل حراري ممتاز", "مطابق للمواصفات السعودية"]
}
```''',
                  },
                ],
              },
            },
          ],
        };
        return http.Response.bytes(
          utf8.encode(jsonEncode(payload)),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = ItemAiAutofillService(client: mockClient);
      final result = await service.suggestItem(
        itemName: 'سلك كهرباء الفنار 4مم',
        config: const ItemAiConfig(
          provider: ItemAiProvider.gemini,
          apiKey: 'test-key',
        ),
        isArabic: true,
        departments: departments,
        categories: categories,
        companies: companies,
      );

      expect(result.source, ItemAiSuggestionSource.gemini);
      expect(result.subname, '4مم نحاس صافي');
      expect(result.departmentId, 1);
      // Invalid categoryId (9999) falls back cleanly instead of passing through.
      expect(result.categoryId, isNot(9999));
      expect(result.companyId, 200);
      expect(result.baseUnitName, 'متر');
      expect(result.extraUnits.single.quantityInParent, 100.0);
      expect(result.colors, ['أحمر', 'أسود']);
    });

    test('parses OpenAI-compatible JSON response', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, '/v1/chat/completions');
        expect(request.headers['Authorization'], 'Bearer openai-key');
        final payload = {
          'choices': [
            {
              'message': {
                'content': jsonEncode({
                  'subname': '500ml Bottle',
                  'popularNames': ['Water Bottle'],
                  'usageStatus': 'new',
                  'shortDescription': 'Pure drinking water 500ml.',
                  'fullDescription': 'Pure bottled drinking water for retail.',
                  'baseUnitName': 'Piece',
                  'extraUnits': [
                    {'name': 'Carton', 'quantityInParent': 24},
                  ],
                  'colors': <String>[],
                  'advantages': ['Refreshing', 'Sealed cap'],
                }),
              },
            },
          ],
        };
        return http.Response.bytes(
          utf8.encode(jsonEncode(payload)),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = ItemAiAutofillService(client: mockClient);
      final result = await service.suggestItem(
        itemName: 'Mineral Water 500ml',
        config: const ItemAiConfig(
          provider: ItemAiProvider.openai,
          apiKey: 'openai-key',
        ),
        isArabic: false,
      );

      expect(result.source, ItemAiSuggestionSource.openai);
      expect(result.baseUnitName, 'Piece');
      expect(result.extraUnits.single.name, 'Carton');
      expect(result.extraUnits.single.quantityInParent, 24.0);
    });

    test('falls back to local engine when remote AI fails', () async {
      final mockClient = MockClient(
        (_) async => http.Response('Internal Server Error', 500),
      );

      final service = ItemAiAutofillService(client: mockClient);
      final result = await service.suggestItem(
        itemName: 'أرز بسمتي 10 كجم',
        config: const ItemAiConfig(
          provider: ItemAiProvider.gemini,
          apiKey: 'test-key',
        ),
        isArabic: true,
      );

      expect(result.source, ItemAiSuggestionSource.localFallback);
      expect(result.fallbackReason, isNotNull);
      expect(result.baseUnitName, 'كيلوجرام');
      expect(result.extraUnits.first.quantityInParent, 10.0);
    });
  });
}
