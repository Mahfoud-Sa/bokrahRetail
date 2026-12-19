import 'package:bokrah_retailer/app/features/categories/domain/entities/category_entity.dart';
import 'package:bokrah_retailer/app/features/companies/domain/entities/company_entity.dart';
import 'package:bokrah_retailer/app/features/departments/domain/entities/department_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_ai_suggestion.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/services/unit_engine.dart';

/// Pure, offline retail knowledge engine that infers logical item attributes
/// (units, descriptions, popular names, brand/company, department/category,
/// colors, usage status, and advantages) from an item's name.
///
/// Works in Arabic and English with zero external dependencies and serves both
/// as the default offline assistant and as the fallback when remote AI is
/// unconfigured or unreachable.
class LocalItemAutofillEngine {
  const LocalItemAutofillEngine._();

  /// Generates a logical [ItemAiSuggestion] from [itemName] and the store's
  /// existing catalog metadata ([departments], [categories], [companies]).
  static ItemAiSuggestion suggest({
    required String itemName,
    bool isArabic = true,
    List<DepartmentEntity> departments = const [],
    List<CategoryEntity> categories = const [],
    List<CompanyEntity> companies = const [],
    String? fallbackReason,
  }) {
    final cleaned = itemName.trim();
    if (cleaned.isEmpty) {
      return ItemAiSuggestion(
        source: ItemAiSuggestionSource.localFallback,
        fallbackReason: fallbackReason,
      );
    }

    final normalized = _normalizeText(cleaned);
    final preferArabic = _containsArabic(cleaned) || isArabic;

    final usageStatus = _detectUsageStatus(normalized);
    final manufactureYear = _extractYear(cleaned);
    final colors = _extractColors(normalized, preferArabic: preferArabic);
    final brandMatch = _matchBrandAndCompany(
      cleaned,
      normalized,
      companies: companies,
      preferArabic: preferArabic,
    );
    final archetype = _classifyArchetype(normalized);
    final subname = _extractSubname(
      cleaned,
      archetype: archetype,
      brand: brandMatch.brand,
      preferArabic: preferArabic,
    );

    final matchedDeptId = _matchDepartment(
      normalized,
      archetype: archetype,
      departments: departments,
    );
    final matchedCatId = _matchCategory(
      normalized,
      archetype: archetype,
      categories: categories,
    );

    final unitPlan = _buildUnitPlan(
      cleaned,
      normalized,
      archetype: archetype,
      preferArabic: preferArabic,
    );

    final popularNames = _buildPopularNames(
      cleaned,
      archetype: archetype,
      brand: brandMatch.brand,
      preferArabic: preferArabic,
    );

    final shortDesc = _buildShortDescription(
      cleaned,
      archetype: archetype,
      brand: brandMatch.brand,
      baseUnit: unitPlan.baseUnit,
      preferArabic: preferArabic,
    );

    final fullDesc = _buildFullDescription(
      cleaned,
      archetype: archetype,
      brand: brandMatch.brand,
      company: brandMatch.companyName,
      baseUnit: unitPlan.baseUnit,
      extraUnits: unitPlan.extraUnits,
      colors: colors,
      usageStatus: usageStatus,
      preferArabic: preferArabic,
    );

    final advantages = _buildAdvantages(
      archetype: archetype,
      usageStatus: usageStatus,
      preferArabic: preferArabic,
    );

    return ItemAiSuggestion(
      subname: subname,
      popularNames: popularNames,
      usageStatus: usageStatus,
      departmentId: matchedDeptId,
      categoryId: matchedCatId,
      companyId: brandMatch.companyId,
      companyName: brandMatch.companyName,
      brand: brandMatch.brand,
      manufactureYear: manufactureYear,
      shortDescription: shortDesc,
      fullDescription: fullDesc,
      baseUnitName: unitPlan.baseUnit,
      extraUnits: unitPlan.extraUnits,
      colors: colors,
      advantages: advantages,
      source: ItemAiSuggestionSource.localFallback,
      fallbackReason: fallbackReason,
    );
  }

  /// Converts a suggestion's base unit and extra packaging units into a
  /// resolved [UnitEngine] chain ready to bind to [ItemUnitsSection].
  static List<UnitEntity> buildUnitsFromSuggestion(
    ItemAiSuggestion suggestion, {
    String fallbackBaseUnit = 'حبة',
    int itemId = 0,
  }) {
    final baseName =
        (suggestion.baseUnitName != null &&
            suggestion.baseUnitName!.trim().isNotEmpty)
        ? suggestion.baseUnitName!.trim()
        : fallbackBaseUnit;

    var chain = UnitEngine.resolveChain([
      UnitEntity(
        name: baseName,
        factor: 1.0,
        itemId: itemId,
        isItemBaseUnit: true,
      ),
    ]);

    for (final extra in suggestion.extraUnits) {
      final unitName = extra.name.trim();
      if (unitName.isEmpty || extra.quantityInParent <= 0) continue;

      int? parentId;
      if (extra.parentUnitName != null &&
          extra.parentUnitName!.trim().isNotEmpty) {
        final normalizedParent = normalizeUnitName(extra.parentUnitName!);
        parentId = chain
            .where((u) => normalizeUnitName(u.name) == normalizedParent)
            .firstOrNull
            ?.id;
      }

      chain = UnitEngine.addUnit(
        currentUnits: chain,
        name: unitName,
        quantityInParent: extra.quantityInParent,
        parentUnitId: parentId,
        generalName: extra.generalName,
        itemId: itemId,
      );
    }

    return chain;
  }

  static bool _containsArabic(String text) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(text);

  static String _normalizeText(String raw) {
    return raw
        .trim()
        .toLowerCase()
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp(r'[\u064B-\u0652]'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  static ItemUsageStatus _detectUsageStatus(String normalized) {
    const usedTerms = [
      'مستعمل',
      'مستخدم',
      'used',
      'second hand',
      'secondhand',
      'pre-owned',
      'preowned',
    ];
    for (final term in usedTerms) {
      if (normalized.contains(term)) return ItemUsageStatus.used;
    }

    const renewTerms = [
      'مجدد',
      'معاد تصنيع',
      'open box',
      'openbox',
      'refurbished',
      'renewed',
      'renew',
    ];
    for (final term in renewTerms) {
      if (normalized.contains(term)) return ItemUsageStatus.renew;
    }

    return ItemUsageStatus.newItem;
  }

  static int? _extractYear(String raw) {
    final matches = RegExp(r'\b(20[1-3]\d)\b').allMatches(raw);
    for (final m in matches) {
      final parsed = int.tryParse(m.group(1)!);
      if (parsed != null && parsed >= 2010 && parsed <= 2035) {
        return parsed;
      }
    }
    return null;
  }

  static List<String> _extractColors(
    String normalized, {
    required bool preferArabic,
  }) {
    const colorMap = <(List<String>, String, String)>[
      (['ابيض', 'بيضاء', 'white'], 'أبيض', 'White'),
      (['اسود', 'سوداء', 'black'], 'أسود', 'Black'),
      (['احمر', 'حمراء', 'red'], 'أحمر', 'Red'),
      (['ازرق', 'زرقاء', 'كحلي', 'blue', 'navy'], 'أزرق', 'Blue'),
      (['اخضر', 'خضراء', 'green'], 'أخضر', 'Green'),
      (['اصفر', 'صفراء', 'yellow'], 'أصفر', 'Yellow'),
      (['رمادي', 'رصاصي', 'gray', 'grey'], 'رمادي', 'Gray'),
      (['فضي', 'سلفر', 'silver'], 'فضي', 'Silver'),
      (['ذهبي', 'gold'], 'ذهبي', 'Gold'),
      (['بني', 'brown'], 'بني', 'Brown'),
      (['برتقالي', 'orange'], 'برتقالي', 'Orange'),
      (['وردي', 'زهري', 'pink'], 'وردي', 'Pink'),
      (['بنفسجي', 'موف', 'purple', 'violet'], 'بنفسجي', 'Purple'),
      (['شفاف', 'transparent', 'clear'], 'شفاف', 'Transparent'),
      (['نحاسي', 'copper'], 'نحاسي', 'Copper'),
      (['بيج', 'beige'], 'بيج', 'Beige'),
    ];

    final found = <String>[];
    for (final entry in colorMap) {
      if (entry.$1.any((kw) => _containsWordOrArabic(normalized, kw))) {
        final label = preferArabic ? entry.$2 : entry.$3;
        if (!found.contains(label)) found.add(label);
      }
    }
    return found;
  }

  static bool _containsWordOrArabic(String normalized, String keyword) {
    if (_containsArabic(keyword)) {
      return normalized.contains(keyword);
    }
    return RegExp('\\b${RegExp.escape(keyword)}\\b').hasMatch(normalized);
  }

  static _BrandCompanyMatch _matchBrandAndCompany(
    String raw,
    String normalized, {
    required List<CompanyEntity> companies,
    required bool preferArabic,
  }) {
    // 1. First match against the user's own companies & their brands.
    for (final company in companies) {
      final candidates = <String>[
        company.arabicName,
        company.englishName,
        company.name,
        ...company.brands,
      ].where((s) => s.trim().length >= 2);

      for (final candidate in candidates) {
        final normCand = _normalizeText(candidate);
        if (normCand.length >= 2 && _containsWordOrArabic(normalized, normCand)) {
          final matchedBrand = company.brands.firstWhere(
            (b) => _containsWordOrArabic(normalized, _normalizeText(b)),
            orElse: () => company.brands.isNotEmpty
                ? company.brands.first
                : company.localizedName(preferArabic),
          );
          return _BrandCompanyMatch(
            companyId: company.id,
            companyName: company.localizedName(preferArabic),
            brand: matchedBrand,
          );
        }
      }
    }

    // 2. Fall back to well-known regional & global retail brands.
    const knownBrands = <(List<String>, String, String, String, String)>[
      (['المراعي', 'almarai'], 'المراعي', 'Almarai', 'شركة المراعي', 'Almarai Co.'),
      (['نادك', 'nadec'], 'نادك', 'Nadec', 'شركة نادك', 'NADEC'),
      (['الصافي', 'alsafi'], 'الصافي', 'Al Safi', 'الصافي دانون', 'Al Safi Danone'),
      (['بيبسي', 'pepsi'], 'بيبسي', 'Pepsi', 'بيبسيكو', 'PepsiCo'),
      (['كوكاكولا', 'كوكا كولا', 'coca cola', 'cocacola'], 'كوكاكولا', 'Coca-Cola', 'كوكاكولا', 'The Coca-Cola Company'),
      (['نستله', 'nestle'], 'نستله', 'Nestlé', 'نستله', 'Nestlé'),
      (['ليبتون', 'lipton'], 'ليبتون', 'Lipton', 'يونيليفر', 'Unilever'),
      (['اندومي', 'indomie'], 'إندومي', 'Indomie', 'إندوفود', 'Indofood'),
      (['ديتول', 'dettol'], 'ديتول', 'Dettol', 'ريكيت', 'Reckitt'),
      (['اريال', 'ariel'], 'أريال', 'Ariel', 'بروكتر آند جامبل', 'Procter & Gamble'),
      (['تايد', 'tide'], 'تايد', 'Tide', 'بروكتر آند جامبل', 'Procter & Gamble'),
      (['فيري', 'fairy'], 'فيري', 'Fairy', 'بروكتر آند جامبل', 'Procter & Gamble'),
      (['كلوركس', 'clorox'], 'كلوركس', 'Clorox', 'كلوركس', 'Clorox'),
      (['سامسونج', 'samsung'], 'سامسونج', 'Samsung', 'سامسونج للإلكترونيات', 'Samsung Electronics'),
      (['ايفون', 'ابل', 'iphone', 'apple', 'macbook', 'ipad'], 'أبل', 'Apple', 'شركة أبل', 'Apple Inc.'),
      (['شاومي', 'xiaomi', 'redmi'], 'شاومي', 'Xiaomi', 'شاومي', 'Xiaomi'),
      (['هواوي', 'huawei'], 'هواوي', 'Huawei', 'هواوي', 'Huawei'),
      (['سوني', 'sony'], 'سوني', 'Sony', 'سوني', 'Sony'),
      (['ال جي', 'lg'], 'إل جي', 'LG', 'إل جي للإلكترونيات', 'LG Electronics'),
      (['فيليبس', 'philips'], 'فيليبس', 'Philips', 'فيليبس', 'Philips'),
      (['بوش', 'bosch'], 'بوش', 'Bosch', 'بوش', 'Bosch'),
      (['ماكيتا', 'makita'], 'ماكيتا', 'Makita', 'ماكيتا', 'Makita'),
      (['شنايدر', 'schneider'], 'شنايدر', 'Schneider', 'شنايدر إلكتريك', 'Schneider Electric'),
      (['الفنار', 'alfanar'], 'الفنار', 'Alfanar', 'شركة الفنار', 'Alfanar'),
      (['السويدي', 'elsewedy', 'el sewedy'], 'السويدي', 'Elsewedy', 'السويدي إلكتريك', 'Elsewedy Electric'),
      (['كابلات الرياض', 'riyadh cables'], 'كابلات الرياض', 'Riyadh Cables', 'كابلات الرياض', 'Riyadh Cables'),
      (['جوتن', 'jotun'], 'جوتن', 'Jotun', 'دهانات جوتن', 'Jotun Paints'),
      (['الجزيره', 'al jazeera', 'jazeera paints'], 'الجزيرة', 'Jazeera', 'دهانات الجزيرة', 'Jazeera Paints'),
      (['توشيبا', 'toshiba'], 'توشيبا', 'Toshiba', 'توشيبا', 'Toshiba'),
      (['انكر', 'anker'], 'أنكر', 'Anker', 'أنكر', 'Anker'),
      (['هشبي', 'hp'], 'HP', 'HP', 'إتش بي', 'HP Inc.'),
      (['ديل', 'dell'], 'Dell', 'Dell', 'ديل', 'Dell Technologies'),
      (['لينوفو', 'lenovo'], 'لينوفو', 'Lenovo', 'لينوفو', 'Lenovo'),
      (['نايك', 'nike'], 'نايك', 'Nike', 'نايك', 'Nike'),
      (['اديداس', 'adidas'], 'أديداس', 'Adidas', 'أديداس', 'Adidas'),
    ];

    for (final entry in knownBrands) {
      if (entry.$1.any((kw) => _containsWordOrArabic(normalized, kw))) {
        final brandName = preferArabic ? entry.$2 : entry.$3;
        final compName = preferArabic ? entry.$4 : entry.$5;
        // Check if that known company exists in the user's companies list.
        final matchedCompany = companies.where((c) {
          final cn = _normalizeText(c.name);
          final ca = _normalizeText(c.arabicName);
          final ce = _normalizeText(c.englishName);
          return entry.$1.any(
            (kw) => cn.contains(kw) || ca.contains(kw) || ce.contains(kw),
          );
        }).firstOrNull;

        return _BrandCompanyMatch(
          companyId: matchedCompany?.id,
          companyName: matchedCompany?.localizedName(preferArabic) ?? compName,
          brand: brandName,
        );
      }
    }

    return const _BrandCompanyMatch();
  }

  static _ProductArchetype _classifyArchetype(String normalized) {
    bool matchesAny(List<String> keywords) =>
        keywords.any((kw) => _containsWordOrArabic(normalized, kw));

    if (matchesAny([
      'سلك',
      'اسلاك',
      'كابل',
      'كيبل',
      'كابلات',
      'cable',
      'wire',
      'cat6',
      'cat5',
      'انبوب',
      'ماسوره',
      'مواسير',
      'خرطوم',
      'لي ماء',
      'لي غاز',
      'hose',
      'pipe',
      'حبل',
      'rope',
      'قماش',
      'fabric',
      'شريط ليد',
      'led strip',
    ])) {
      return _ProductArchetype.cableOrLength;
    }

    if (matchesAny([
      'دهان',
      'بويه',
      'طلاء',
      'ورنيش',
      'معجون حائط',
      'paint',
      'primer',
      'varnish',
      'زيت محرك',
      'زيت سياره',
      'engine oil',
      'motor oil',
    ])) {
      return _ProductArchetype.bulkLiquidOrPaint;
    }

    if (matchesAny([
      'ماء',
      'مياه',
      'عصير',
      'حليب',
      'لبن',
      'بيبسي',
      'كوكاكولا',
      'مشروب',
      'قهوه بارده',
      'شراب',
      'water',
      'juice',
      'milk',
      'soda',
      'pepsi',
      'cola',
      'drink',
      'beverage',
    ])) {
      return _ProductArchetype.beverage;
    }

    if (matchesAny([
      'اسمنت',
      'سمنت',
      'جبس',
      'غراء بلاط',
      'cement',
      'gypsum',
    ])) {
      return _ProductArchetype.buildingBagged;
    }

    if (matchesAny([
      'ارز',
      'رز',
      'سكر',
      'دقيق',
      'طحين',
      'قهوه',
      'بن',
      'شاي',
      'بهارات',
      'ملح',
      'عدس',
      'فاصوليا',
      'حمص',
      'تمر',
      'عسل',
      'مكسرات',
      'لحم',
      'دجاج',
      'سمك',
      'جبن',
      'خضار',
      'فواكه',
      'rice',
      'sugar',
      'flour',
      'coffee',
      'tea',
      'spices',
      'dates',
      'honey',
      'meat',
      'chicken',
      'cheese',
    ])) {
      return _ProductArchetype.weightGrocery;
    }

    if (matchesAny([
      'شامبو',
      'صابون',
      'منظف',
      'كلور',
      'كلوركس',
      'ديتول',
      'معقم',
      'مطهر',
      'غسيل',
      'مسحوق',
      'اريال',
      'تايد',
      'فيري',
      'زيت طبخ',
      'زيت زيتون',
      'زيت ذره',
      'زيت دوار',
      'shampoo',
      'soap',
      'detergent',
      'cleaner',
      'bleach',
      'cooking oil',
      'olive oil',
    ])) {
      return _ProductArchetype.householdLiquidOrDetergent;
    }

    if (matchesAny([
      'بسكويت',
      'شيبس',
      'شوكولاته',
      'حلاوه',
      'مكرونه',
      'معكرونه',
      'اندومي',
      'نودلز',
      'تونه',
      'فول',
      'صلصه',
      'كاتشب',
      'مايونيز',
      'مربي',
      'biscuit',
      'chips',
      'chocolate',
      'pasta',
      'noodles',
      'tuna',
      'sauce',
      'ketchup',
    ])) {
      return _ProductArchetype.packagedGrocery;
    }

    if (matchesAny([
      'ورق',
      'a4',
      'a3',
      'قلم',
      'اقلام',
      'دفتر',
      'كراسه',
      'ملف',
      'ممحاه',
      'مسطره',
      'دباسه',
      'paper',
      'pen',
      'pencil',
      'notebook',
      'folder',
      'stapler',
    ])) {
      return _ProductArchetype.stationery;
    }

    if (matchesAny([
      'جوال',
      'هاتف',
      'موبايل',
      'ايفون',
      'جالكسي',
      'لابتوب',
      'لاب توب',
      'كمبيوتر',
      'حاسوب',
      'شاشه',
      'تلفزيون',
      'طابعه',
      'تابلت',
      'ايباد',
      'راوتر',
      'مكيف',
      'ثلاجه',
      'غساله',
      'phone',
      'iphone',
      'smartphone',
      'laptop',
      'monitor',
      'tv',
      'printer',
      'tablet',
      'ipad',
      'router',
    ])) {
      return _ProductArchetype.highValueDevice;
    }

    if (matchesAny([
      'لمبه',
      'مصباح',
      'كشاف',
      'مفتاح كهرباء',
      'فيش',
      'مقبس',
      'قاطع',
      'توصيله',
      'شاحن',
      'سماعه',
      'بطاريه',
      'مسمار',
      'برغي',
      'مفك',
      'شنيور',
      'دريل',
      'bulb',
      'lamp',
      'led',
      'switch',
      'socket',
      'breaker',
      'charger',
      'earphone',
      'headphone',
      'battery',
      'screw',
      'drill',
    ])) {
      return _ProductArchetype.electricalOrAccessory;
    }

    if (matchesAny([
      'ثوب',
      'قميص',
      'تيشيرت',
      'بنطلون',
      'حذاء',
      'جزمه',
      'شماغ',
      'غتره',
      'جوارب',
      'شراب',
      'جاكيت',
      'عبايه',
      'shirt',
      't-shirt',
      'pants',
      'jeans',
      'shoes',
      'sneakers',
      'socks',
      'jacket',
    ])) {
      return _ProductArchetype.apparel;
    }

    return _ProductArchetype.general;
  }

  static String? _extractSubname(
    String raw, {
    required _ProductArchetype archetype,
    required String? brand,
    required bool preferArabic,
  }) {
    final specMatches = RegExp(
      r'\b(\d+(?:\.\d+)?\s*(?:مم|ملم|متر|م|سم|لتر|مل|كجم|كيلو|جم|جرام|واط|فولت|امبير|بوصة|انش|جيجا|تيرا|mm|cm|m|l|ml|kg|g|w|v|a|gb|tb|inch|cat\d))\b',
      caseSensitive: false,
    ).allMatches(raw);

    final specs = specMatches
        .map((m) => m.group(1)!.trim())
        .toSet()
        .toList();

    if (specs.isNotEmpty) {
      return specs.join(' • ');
    }

    final variantMatch = RegExp(
      r'\b(pro max|pro|plus|ultra|mini|max|lite|xl|xxl|large|medium|small|كبير|وسط|صغير|اصلي|فاخر|ممتاز)\b',
      caseSensitive: false,
    ).firstMatch(raw);
    if (variantMatch != null) {
      return variantMatch.group(1)!.trim();
    }

    if (brand != null && brand.isNotEmpty) {
      return preferArabic ? 'إصدار $brand القياسي' : '$brand Standard Edition';
    }

    return switch (archetype) {
      _ProductArchetype.cableOrLength =>
        preferArabic ? 'قياسي معتمد' : 'Certified Standard',
      _ProductArchetype.highValueDevice =>
        preferArabic ? 'الإصدار القياسي' : 'Standard Model',
      _ => null,
    };
  }

  static int? _matchDepartment(
    String normalized, {
    required _ProductArchetype archetype,
    required List<DepartmentEntity> departments,
  }) {
    if (departments.isEmpty) return null;

    final keywords = _archetypeCategoryKeywords(archetype);
    return _scoreBestMatch<DepartmentEntity>(
      items: departments,
      itemName: normalized,
      domainKeywords: keywords,
      getId: (d) => d.id,
      getText: (d) => '${d.name} ${d.description ?? ''}',
    );
  }

  static int? _matchCategory(
    String normalized, {
    required _ProductArchetype archetype,
    required List<CategoryEntity> categories,
  }) {
    if (categories.isEmpty) return null;

    final keywords = _archetypeCategoryKeywords(archetype);
    return _scoreBestMatch<CategoryEntity>(
      items: categories,
      itemName: normalized,
      domainKeywords: keywords,
      getId: (c) => c.id,
      getText: (c) => '${c.name} ${c.description ?? ''}',
    );
  }

  static int? _scoreBestMatch<T>({
    required List<T> items,
    required String itemName,
    required List<String> domainKeywords,
    required int? Function(T) getId,
    required String Function(T) getText,
  }) {
    final nameTokens = itemName
        .split(RegExp(r'[\s\-_/]+'))
        .where((t) => t.length >= 2)
        .toList();

    int? bestId;
    var bestScore = 0;

    for (final item in items) {
      final id = getId(item);
      if (id == null) continue;
      final candidate = _normalizeText(getText(item));
      if (candidate.isEmpty) continue;

      var score = 0;
      for (final token in nameTokens) {
        if (candidate.contains(token)) score += 4;
      }
      for (final kw in domainKeywords) {
        if (candidate.contains(kw)) score += 3;
      }

      if (score > bestScore) {
        bestScore = score;
        bestId = id;
      }
    }

    return bestScore >= 3 ? bestId : null;
  }

  static List<String> _archetypeCategoryKeywords(_ProductArchetype archetype) {
    return switch (archetype) {
      _ProductArchetype.cableOrLength => [
        'كهرباء',
        'اسلاك',
        'كابلات',
        'سباكه',
        'بناء',
        'انشاءات',
        'electrical',
        'cables',
        'plumbing',
        'hardware',
      ],
      _ProductArchetype.bulkLiquidOrPaint => [
        'دهانات',
        'اصباغ',
        'بناء',
        'سيارات',
        'زيوت',
        'paint',
        'automotive',
        'hardware',
      ],
      _ProductArchetype.beverage => [
        'مشروبات',
        'عصائر',
        'مياه',
        'البان',
        'مواد غذائيه',
        'غذائيه',
        'سوبرماركت',
        'beverages',
        'drinks',
        'dairy',
        'grocery',
        'food',
      ],
      _ProductArchetype.buildingBagged => [
        'مواد بناء',
        'بناء',
        'اسمنت',
        'انشاءات',
        'construction',
        'building',
      ],
      _ProductArchetype.weightGrocery => [
        'مواد غذائيه',
        'غذائيه',
        'حبوب',
        'تموينات',
        'بقاله',
        'عطاره',
        'grocery',
        'food',
        'grains',
      ],
      _ProductArchetype.householdLiquidOrDetergent => [
        'منظفات',
        'نظافه',
        'عنايه',
        'منزليه',
        'cleaning',
        'detergents',
        'household',
      ],
      _ProductArchetype.packagedGrocery => [
        'مواد غذائيه',
        'غذائيه',
        'حلويات',
        'وجبات',
        'بقاله',
        'معلبات',
        'snacks',
        'grocery',
        'food',
      ],
      _ProductArchetype.stationery => [
        'قرطاسيه',
        'مكتبيه',
        'ادوات مكتبيه',
        'مكتبه',
        'stationery',
        'office',
      ],
      _ProductArchetype.highValueDevice => [
        'الكترونيات',
        'جوالات',
        'هواتف',
        'حاسب',
        'كمبيوتر',
        'اجهزه',
        'electronics',
        'mobiles',
        'computers',
      ],
      _ProductArchetype.electricalOrAccessory => [
        'كهرباء',
        'اناره',
        'اضاءه',
        'اكسسوارات',
        'الكترونيات',
        'ادوات',
        'electrical',
        'lighting',
        'accessories',
        'tools',
      ],
      _ProductArchetype.apparel => [
        'ملابس',
        'ازياء',
        'احذيه',
        'apparel',
        'clothing',
        'fashion',
        'shoes',
      ],
      _ProductArchetype.general => ['عام', 'متنوع', 'general'],
    };
  }

  static _UnitPlan _buildUnitPlan(
    String raw,
    String normalized, {
    required _ProductArchetype archetype,
    required bool preferArabic,
  }) {
    final piece = preferArabic ? 'حبة' : 'Piece';
    final meter = preferArabic ? 'متر' : 'Meter';
    final kg = preferArabic ? 'كيلوجرام' : 'Kilogram';
    final liter = preferArabic ? 'لتر' : 'Liter';
    final roll = preferArabic ? 'لفة' : 'Roll';
    final carton = preferArabic ? 'كرتون' : 'Carton';
    final pack = preferArabic ? 'شدة' : 'Pack';
    final box = preferArabic ? 'علبة' : 'Box';
    final dozen = preferArabic ? 'درزن' : 'Dozen';
    final bag = preferArabic ? 'كيس' : 'Bag';
    final gallon = preferArabic ? 'جالون' : 'Gallon';
    final bucket = preferArabic ? 'دلو' : 'Bucket';
    final ream = preferArabic ? 'رزمة' : 'Ream';
    final pair = preferArabic ? 'زوج' : 'Pair';
    final ton = preferArabic ? 'طن' : 'Ton';

    switch (archetype) {
      case _ProductArchetype.cableOrLength:
        final explicitMeters = _extractNumericBefore(
          raw,
          r'(?:متر|م|m|meter|meters)',
        );
        final isNetworkCable =
            normalized.contains('cat6') ||
            normalized.contains('cat5') ||
            normalized.contains('شبكه') ||
            normalized.contains('انترنت') ||
            normalized.contains('network');
        final isHose =
            normalized.contains('خرطوم') ||
            normalized.contains('لي ') ||
            normalized.contains('hose');
        final rollLength =
            explicitMeters ??
            (isNetworkCable
                ? 305.0
                : isHose
                ? 50.0
                : 100.0);
        return _UnitPlan(
          baseUnit: meter,
          extraUnits: [
            SuggestedUnit(name: roll, quantityInParent: rollLength),
            if (!isNetworkCable)
              SuggestedUnit(
                name: carton,
                quantityInParent: 6,
                parentUnitName: roll,
              ),
          ],
        );

      case _ProductArchetype.bulkLiquidOrPaint:
        final isPaint =
            normalized.contains('دهان') ||
            normalized.contains('بويه') ||
            normalized.contains('طلاء') ||
            normalized.contains('paint');
        if (isPaint) {
          return _UnitPlan(
            baseUnit: liter,
            extraUnits: [
              SuggestedUnit(name: gallon, quantityInParent: 4),
              SuggestedUnit(name: bucket, quantityInParent: 18),
            ],
          );
        }
        return _UnitPlan(
          baseUnit: liter,
          extraUnits: [
            SuggestedUnit(name: gallon, quantityInParent: 4),
            SuggestedUnit(
              name: carton,
              quantityInParent: 4,
              parentUnitName: gallon,
            ),
          ],
        );

      case _ProductArchetype.beverage:
        final isLargeBottle =
            normalized.contains('1 لتر') ||
            normalized.contains('1.5') ||
            normalized.contains('2 لتر') ||
            normalized.contains('1l') ||
            normalized.contains('2l');
        final cartonCount = isLargeBottle ? 12.0 : 24.0;
        return _UnitPlan(
          baseUnit: piece,
          extraUnits: [
            SuggestedUnit(name: pack, quantityInParent: 6),
            SuggestedUnit(name: carton, quantityInParent: cartonCount),
          ],
        );

      case _ProductArchetype.buildingBagged:
        return _UnitPlan(
          baseUnit: kg,
          extraUnits: [
            SuggestedUnit(name: bag, quantityInParent: 50),
            SuggestedUnit(
              name: ton,
              quantityInParent: 20,
              parentUnitName: bag,
            ),
          ],
        );

      case _ProductArchetype.weightGrocery:
        final explicitKg = _extractNumericBefore(
          raw,
          r'(?:كجم|كيلو|كيلوجرام|kg)',
        );
        final bagWeight = explicitKg ?? 5.0;
        return _UnitPlan(
          baseUnit: kg,
          extraUnits: [
            SuggestedUnit(name: bag, quantityInParent: bagWeight),
            if (bagWeight < 25)
              SuggestedUnit(
                name: preferArabic ? 'شوال' : 'Sack',
                quantityInParent: 25,
              ),
          ],
        );

      case _ProductArchetype.householdLiquidOrDetergent:
        return _UnitPlan(
          baseUnit: piece,
          extraUnits: [
            SuggestedUnit(name: pack, quantityInParent: 6),
            SuggestedUnit(name: carton, quantityInParent: 12),
          ],
        );

      case _ProductArchetype.packagedGrocery:
        final isNoodles =
            normalized.contains('اندومي') || normalized.contains('noodles');
        return _UnitPlan(
          baseUnit: piece,
          extraUnits: [
            SuggestedUnit(name: box, quantityInParent: isNoodles ? 10 : 12),
            SuggestedUnit(name: carton, quantityInParent: isNoodles ? 40 : 24),
          ],
        );

      case _ProductArchetype.stationery:
        final isPaper =
            normalized.contains('ورق') ||
            normalized.contains('a4') ||
            normalized.contains('a3') ||
            normalized.contains('paper');
        if (isPaper) {
          return _UnitPlan(
            baseUnit: ream,
            extraUnits: [SuggestedUnit(name: carton, quantityInParent: 5)],
          );
        }
        return _UnitPlan(
          baseUnit: piece,
          extraUnits: [
            SuggestedUnit(name: dozen, quantityInParent: 12),
            SuggestedUnit(
              name: carton,
              quantityInParent: 12,
              parentUnitName: dozen,
            ),
          ],
        );

      case _ProductArchetype.highValueDevice:
        return _UnitPlan(baseUnit: piece, extraUnits: const []);

      case _ProductArchetype.electricalOrAccessory:
        return _UnitPlan(
          baseUnit: piece,
          extraUnits: [
            SuggestedUnit(name: box, quantityInParent: 10),
            SuggestedUnit(
              name: carton,
              quantityInParent: 10,
              parentUnitName: box,
            ),
          ],
        );

      case _ProductArchetype.apparel:
        final isPairItem =
            normalized.contains('حذاء') ||
            normalized.contains('جزمه') ||
            normalized.contains('جوارب') ||
            normalized.contains('شراب') ||
            normalized.contains('shoes') ||
            normalized.contains('socks');
        return _UnitPlan(
          baseUnit: isPairItem ? pair : piece,
          extraUnits: [SuggestedUnit(name: dozen, quantityInParent: 12)],
        );

      case _ProductArchetype.general:
        return _UnitPlan(
          baseUnit: piece,
          extraUnits: [SuggestedUnit(name: carton, quantityInParent: 12)],
        );
    }
  }

  static double? _extractNumericBefore(String raw, String unitPattern) {
    final match = RegExp(
      '(\\d+(?:\\.\\d+)?)\\s*$unitPattern(?=\$|\\s|[^a-zA-Z0-9\\u0600-\\u06FF])',
      caseSensitive: false,
    ).firstMatch(raw);
    if (match == null) return null;
    final val = double.tryParse(match.group(1)!);
    return (val != null && val > 0) ? val : null;
  }

  static List<String> _buildPopularNames(
    String cleaned, {
    required _ProductArchetype archetype,
    required String? brand,
    required bool preferArabic,
  }) {
    final names = <String>[];
    final words = cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length >= 2) {
      final shortForm = words.take(2).join(' ');
      if (shortForm.toLowerCase() != cleaned.toLowerCase()) {
        names.add(shortForm);
      }
    }

    if (brand != null &&
        brand.isNotEmpty &&
        !cleaned.toLowerCase().contains(brand.toLowerCase())) {
      names.add('$cleaned $brand');
    }

    final alias = switch (archetype) {
      _ProductArchetype.cableOrLength =>
        preferArabic ? 'سلك / كابل' : 'Cable / Wire',
      _ProductArchetype.beverage =>
        preferArabic ? 'مشروب بارد' : 'Cold Drink',
      _ProductArchetype.bulkLiquidOrPaint =>
        preferArabic ? 'بوية / دهان' : 'Paint / Coating',
      _ProductArchetype.stationery =>
        preferArabic ? 'أدوات مكتبية' : 'Office Supply',
      _ => null,
    };
    if (alias != null &&
        !names.any((n) => n.toLowerCase() == alias.toLowerCase())) {
      names.add(alias);
    }

    return names.take(3).toList();
  }

  static String _buildShortDescription(
    String cleaned, {
    required _ProductArchetype archetype,
    required String? brand,
    required String baseUnit,
    required bool preferArabic,
  }) {
    final brandSuffix = (brand != null && brand.isNotEmpty)
        ? (preferArabic ? ' من $brand' : ' by $brand')
        : '';

    if (preferArabic) {
      return switch (archetype) {
        _ProductArchetype.cableOrLength =>
          '$cleaned$brandSuffix — يباع بوحدة $baseUnit ومناسب للتمديدات والاستخدام التجاري.',
        _ProductArchetype.bulkLiquidOrPaint =>
          '$cleaned$brandSuffix — عالي التغطية والثبات، متوفر بوحدة $baseUnit والعبوات الأكبر.',
        _ProductArchetype.beverage =>
          '$cleaned$brandSuffix — مشروب منعش مناسب للبيع بالتجزئة والجملة.',
        _ProductArchetype.buildingBagged =>
          '$cleaned$brandSuffix — مادة بناء معتمدة للمشاريع والأعمال الإنشائية.',
        _ProductArchetype.weightGrocery =>
          '$cleaned$brandSuffix — منتج غذائي مختار بعناية، يباع بالوزن ($baseUnit) أو بالعبوة.',
        _ProductArchetype.householdLiquidOrDetergent =>
          '$cleaned$brandSuffix — فعال في التنظيف ومناسب للاستخدام المنزلي والتجاري.',
        _ProductArchetype.packagedGrocery =>
          '$cleaned$brandSuffix — منتج غذائي مغلف جاهز للبيع السريع بالتجزئة والجملة.',
        _ProductArchetype.stationery =>
          '$cleaned$brandSuffix — مستلزم مكتبي ومدرسي عملي بجودة موثوقة.',
        _ProductArchetype.highValueDevice =>
          '$cleaned$brandSuffix — جهاز إلكتروني بمواصفات عملية وأداء موثوق.',
        _ProductArchetype.electricalOrAccessory =>
          '$cleaned$brandSuffix — منتج كهربائي/إكسسوار عملي مطابق لمعايير السلامة.',
        _ProductArchetype.apparel =>
          '$cleaned$brandSuffix — خامة مريحة وتصميم عملي مناسب للاستخدام اليومي.',
        _ProductArchetype.general =>
          '$cleaned$brandSuffix — منتج عالي الجودة متوفر بوحدة $baseUnit.',
      };
    }

    return switch (archetype) {
      _ProductArchetype.cableOrLength =>
        '$cleaned$brandSuffix — sold per $baseUnit for reliable electrical and utility installations.',
      _ProductArchetype.bulkLiquidOrPaint =>
        '$cleaned$brandSuffix — durable liquid/coating available per $baseUnit and bulk containers.',
      _ProductArchetype.beverage =>
        '$cleaned$brandSuffix — refreshing beverage ready for retail and wholesale.',
      _ProductArchetype.buildingBagged =>
        '$cleaned$brandSuffix — certified construction material for site and retail supply.',
      _ProductArchetype.weightGrocery =>
        '$cleaned$brandSuffix — quality grocery product priced by weight ($baseUnit) or bag.',
      _ProductArchetype.householdLiquidOrDetergent =>
        '$cleaned$brandSuffix — effective cleaning product for home and commercial use.',
      _ProductArchetype.packagedGrocery =>
        '$cleaned$brandSuffix — sealed retail grocery item ready for quick checkout.',
      _ProductArchetype.stationery =>
        '$cleaned$brandSuffix — practical office and school supply with dependable quality.',
      _ProductArchetype.highValueDevice =>
        '$cleaned$brandSuffix — reliable electronic device built for everyday performance.',
      _ProductArchetype.electricalOrAccessory =>
        '$cleaned$brandSuffix — safe, practical electrical/accessory item for daily use.',
      _ProductArchetype.apparel =>
        '$cleaned$brandSuffix — comfortable material and practical everyday design.',
      _ProductArchetype.general =>
        '$cleaned$brandSuffix — quality retail item sold per $baseUnit.',
    };
  }

  static String _buildFullDescription(
    String cleaned, {
    required _ProductArchetype archetype,
    required String? brand,
    required String? company,
    required String baseUnit,
    required List<SuggestedUnit> extraUnits,
    required List<String> colors,
    required ItemUsageStatus usageStatus,
    required bool preferArabic,
  }) {
    final parts = <String>[];
    if (preferArabic) {
      parts.add('$cleaned منتج مخصص للبيع في نقاط البيع بالتجزئة والجملة.');
      if (brand != null && brand.isNotEmpty) {
        parts.add(
          company != null && company.isNotEmpty && company != brand
              ? 'العلامة التجارية: $brand (الشركة المصنعة: $company).'
              : 'العلامة التجارية: $brand.',
        );
      }
      parts.add('حالة الصنف: ${usageStatus.labelAr}.');
      if (colors.isNotEmpty) {
        parts.add('الألوان المتوفرة: ${colors.join('، ')}.');
      }
      if (extraUnits.isNotEmpty) {
        final unitSummary = extraUnits
            .map(
              (u) =>
                  '${u.name} (${UnitEngine.formatNumber(u.quantityInParent)} ${u.parentUnitName ?? baseUnit})',
            )
            .join('، ');
        parts.add('الوحدة الأساسية: $baseUnit، مع وحدات تعبئة إضافية: $unitSummary.');
      } else {
        parts.add('الوحدة الأساسية: $baseUnit.');
      }
    } else {
      parts.add('$cleaned is prepared for both retail and wholesale checkout.');
      if (brand != null && brand.isNotEmpty) {
        parts.add(
          company != null && company.isNotEmpty && company != brand
              ? 'Brand: $brand (Manufacturer: $company).'
              : 'Brand: $brand.',
        );
      }
      parts.add('Condition: ${usageStatus.labelEn}.');
      if (colors.isNotEmpty) {
        parts.add('Available colors: ${colors.join(', ')}.');
      }
      if (extraUnits.isNotEmpty) {
        final unitSummary = extraUnits
            .map(
              (u) =>
                  '${u.name} (${UnitEngine.formatNumber(u.quantityInParent)} ${u.parentUnitName ?? baseUnit})',
            )
            .join(', ');
        parts.add('Base unit: $baseUnit, with packaging units: $unitSummary.');
      } else {
        parts.add('Base unit: $baseUnit.');
      }
    }
    return parts.join(' ');
  }

  static List<String> _buildAdvantages({
    required _ProductArchetype archetype,
    required ItemUsageStatus usageStatus,
    required bool preferArabic,
  }) {
    final list = <String>[];
    if (preferArabic) {
      list.addAll(switch (archetype) {
        _ProductArchetype.cableOrLength => [
          'مطابق للمواصفات القياسية للسلامة',
          'عزل متين وعمر افتراضي طويل',
          'متوفر بالبيع بالمتر أو باللفة الكاملة',
        ],
        _ProductArchetype.bulkLiquidOrPaint => [
          'تغطية عالية وثبات ممتاز للون',
          'سهل الاستخدام والتخزين',
          'مناسب للاستخدام الداخلي والتجاري',
        ],
        _ProductArchetype.beverage => [
          'تعبئة محكمة تحفظ الطعم والجودة',
          'مناسب للبيع الفردي وبالكرتون',
        ],
        _ProductArchetype.buildingBagged => [
          'جودة عالية ومطابق لمعايير البناء',
          'تغليف متين يحمي من الرطوبة',
        ],
        _ProductArchetype.weightGrocery => [
          'منتج طازج ومختار بعناية',
          'مرونة في البيع بالوزن أو بالعبوة',
        ],
        _ProductArchetype.householdLiquidOrDetergent => [
          'فعالية عالية في التنظيف',
          'عبوة عملية واقتصادية',
        ],
        _ProductArchetype.packagedGrocery => [
          'تغليف محكم يحافظ على النكهة',
          'سهل التخزين والعرض على الرفوف',
        ],
        _ProductArchetype.stationery => [
          'عملي للاستخدام المكتبي والدراسي اليومي',
          'جودة تصنيع عالية',
        ],
        _ProductArchetype.highValueDevice => [
          'أداء مستقر وموثوق للاستخدام اليومي',
          'تصميم عملي وجودة تصنيع عالية',
        ],
        _ProductArchetype.electricalOrAccessory => [
          'آمن ومطابق لمعايير الجودة',
          'عمر تشغيلي طويل وسهل التركيب',
        ],
        _ProductArchetype.apparel => [
          'خامة مريحة وجودة خياطة متينة',
          'مناسب للاستخدام اليومي',
        ],
        _ProductArchetype.general => [
          'جودة موثوقة وسعر منافس',
          'مناسب للاستخدام اليومي والتجاري',
        ],
      });
      if (usageStatus == ItemUsageStatus.renew) {
        list.add('مفحوص ومجدد بجودة مضمونة');
      }
    } else {
      list.addAll(switch (archetype) {
        _ProductArchetype.cableOrLength => [
          'Complies with standard safety specifications',
          'Durable insulation and long service life',
          'Flexible sale by meter or full roll',
        ],
        _ProductArchetype.bulkLiquidOrPaint => [
          'High coverage and lasting finish',
          'Easy application and storage',
        ],
        _ProductArchetype.beverage => [
          'Sealed packaging preserves freshness',
          'Ready for single or carton sale',
        ],
        _ProductArchetype.buildingBagged => [
          'Meets construction quality standards',
          'Moisture-resistant heavy-duty bag',
        ],
        _ProductArchetype.weightGrocery => [
          'Carefully selected quality product',
          'Flexible pricing by weight or pack',
        ],
        _ProductArchetype.householdLiquidOrDetergent => [
          'High cleaning performance',
          'Economical and practical packaging',
        ],
        _ProductArchetype.packagedGrocery => [
          'Airtight packaging preserves flavor',
          'Shelf-ready retail presentation',
        ],
        _ProductArchetype.stationery => [
          'Practical for daily office and school use',
          'Dependable build quality',
        ],
        _ProductArchetype.highValueDevice => [
          'Reliable everyday performance',
          'Practical design and solid build quality',
        ],
        _ProductArchetype.electricalOrAccessory => [
          'Safe and compliant with quality standards',
          'Long operating life and easy setup',
        ],
        _ProductArchetype.apparel => [
          'Comfortable fabric and durable stitching',
          'Suitable for everyday wear',
        ],
        _ProductArchetype.general => [
          'Reliable quality at competitive value',
          'Suitable for daily retail and business use',
        ],
      });
      if (usageStatus == ItemUsageStatus.renew) {
        list.add('Inspected and refurbished for dependable use');
      }
    }
    return list;
  }
}

enum _ProductArchetype {
  cableOrLength,
  bulkLiquidOrPaint,
  beverage,
  buildingBagged,
  weightGrocery,
  householdLiquidOrDetergent,
  packagedGrocery,
  stationery,
  highValueDevice,
  electricalOrAccessory,
  apparel,
  general,
}

class _BrandCompanyMatch {
  final int? companyId;
  final String? companyName;
  final String? brand;

  const _BrandCompanyMatch({
    this.companyId,
    this.companyName,
    this.brand,
  });
}

class _UnitPlan {
  final String baseUnit;
  final List<SuggestedUnit> extraUnits;

  const _UnitPlan({
    required this.baseUnit,
    required this.extraUnits,
  });
}
