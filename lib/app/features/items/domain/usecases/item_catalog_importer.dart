import 'dart:convert';
import 'dart:typed_data';

import 'package:bokrah_retailer/app/core/utils/tabular_import_utils.dart';
import 'package:bokrah_retailer/app/features/categories/domain/entities/category_entity.dart';
import 'package:bokrah_retailer/app/features/companies/domain/entities/company_entity.dart';
import 'package:bokrah_retailer/app/features/departments/domain/entities/department_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_ai_suggestion.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:equatable/equatable.dart';
import 'package:excel/excel.dart';

/// Supported input formats for importing new items.
enum ItemImportFormat { excel, csv, json, pastedTable }

/// Top-level file/input errors encountered while parsing an import payload.
enum ItemImportError { invalidFile, emptyFile, missingColumns }

/// Validation status for a single parsed item row.
enum ItemImportRowStatus { ready, invalid }

/// Reason why a parsed row cannot be imported.
enum ItemImportRowIssue { missingName, invalidYear, invalidPrice }

/// Parsed and catalog-resolved representation of one imported item record.
class ItemImportRow extends Equatable {
  final int rowNumber;
  final ItemImportRowStatus status;
  final ItemImportRowIssue? issue;
  final String rawName;
  final ItemEntity? item;
  final int? companyId;
  final List<SuggestedUnit> extraUnits;
  final List<String> barcodes;

  const ItemImportRow({
    required this.rowNumber,
    required this.status,
    this.issue,
    this.rawName = '',
    this.item,
    this.companyId,
    this.extraUnits = const [],
    this.barcodes = const [],
  });

  bool get isReady => status == ItemImportRowStatus.ready && item != null;

  @override
  List<Object?> get props => [
    rowNumber,
    status,
    issue,
    rawName,
    item?.name,
    item?.subname,
    item?.baseUnitName,
    item?.sellPrice,
    item?.purchasePrice,
    item?.quantity,
    companyId,
    extraUnits,
    barcodes,
  ];
}

/// Aggregate result returned by [ItemCatalogImporter].
class ItemImportResult extends Equatable {
  final ItemImportError? error;
  final ItemImportFormat? format;
  final String? sheetName;
  final List<ItemImportRow> rows;

  const ItemImportResult({
    this.error,
    this.format,
    this.sheetName,
    this.rows = const [],
  });

  const ItemImportResult.failure(
    ItemImportError error, {
    ItemImportFormat? format,
  }) : this(error: error, format: format);

  bool get hasError => error != null;

  List<ItemImportRow> get readyRows => rows
      .where((r) => r.status == ItemImportRowStatus.ready)
      .toList(growable: false);

  List<ItemImportRow> get invalidRows => rows
      .where((r) => r.status == ItemImportRowStatus.invalid)
      .toList(growable: false);

  @override
  List<Object?> get props => [error, format, sheetName, rows];
}

enum _ItemColumnKind {
  name,
  subname,
  popularNames,
  usageStatus,
  department,
  category,
  company,
  brand,
  manufactureYear,
  shortDescription,
  fullDescription,
  baseUnitName,
  extraUnits,
  colors,
  advantages,
  barcodes,
  sellPrice,
  purchasePrice,
  quantity,
}

class _DetectedTableHeader {
  final int rowIndex;
  final Map<_ItemColumnKind, int> columns;

  const _DetectedTableHeader({required this.rowIndex, required this.columns});
}

/// Parses `.xlsx`, `.csv`, `.tsv`, and `.json` item payloads with forgiving
/// Arabic/English header detection, and generates ready-to-fill templates.
class ItemCatalogImporter {
  const ItemCatalogImporter();

  static const int _maxHeaderScanRows = 10;

  static const Map<_ItemColumnKind, Set<String>> _columnAliases = {
    _ItemColumnKind.name: {
      'name',
      'item',
      'item name',
      'product',
      'product name',
      'title',
      'الاسم',
      'اسم العنصر',
      'اسم الصنف',
      'الصنف',
      'اسم المنتج',
      'المنتج',
      'اسم الماده',
      'الماده',
    },
    _ItemColumnKind.subname: {
      'subname',
      'sub name',
      'subtitle',
      'variant',
      'model',
      'الاسم الفرعي',
      'الاسم الاضافي',
      'النوع الفرعي',
      'الموديل',
    },
    _ItemColumnKind.popularNames: {
      'popular names',
      'popular name',
      'popularnames',
      'aliases',
      'alias',
      'الاسماء الشعبيه',
      'الاسماء الشائعه',
      'الاسم الشعبي',
    },
    _ItemColumnKind.usageStatus: {
      'usage status',
      'usagestatus',
      'status',
      'condition',
      'حاله الاستخدام',
      'الحاله',
      'حاله الصنف',
    },
    _ItemColumnKind.department: {
      'department',
      'department name',
      'department id',
      'departmentid',
      'dept',
      'القسم',
      'اسم القسم',
      'رقم القسم',
    },
    _ItemColumnKind.category: {
      'category',
      'category name',
      'category id',
      'categoryid',
      'cat',
      'الفئه',
      'التصنيف',
      'اسم الفئه',
      'رقم الفئه',
    },
    _ItemColumnKind.company: {
      'company',
      'company name',
      'companyname',
      'company id',
      'companyid',
      'manufacturer',
      'الشركه',
      'الشركه المصنعه',
      'اسم الشركه',
    },
    _ItemColumnKind.brand: {
      'brand',
      'trademark',
      'العلامه التجاريه',
      'الماركه',
      'العلامه',
    },
    _ItemColumnKind.manufactureYear: {
      'year',
      'manufacture year',
      'manufactureyear',
      'model year',
      'سنه الصنع',
      'السنه',
      'سنه الانتاج',
    },
    _ItemColumnKind.shortDescription: {
      'short description',
      'shortdescription',
      'summary',
      'الوصف المختصر',
      'ملخص',
    },
    _ItemColumnKind.fullDescription: {
      'full description',
      'fulldescription',
      'description',
      'details',
      'الوصف الكامل',
      'الوصف',
      'التفاصيل',
    },
    _ItemColumnKind.baseUnitName: {
      'base unit',
      'baseunit',
      'baseunitname',
      'unit',
      'unit name',
      'uom',
      'الوحده الاساسيه',
      'الوحده',
      'وحده القياس',
    },
    _ItemColumnKind.extraUnits: {
      'extra units',
      'extraunits',
      'units',
      'packaging',
      'packages',
      'الوحدات الاضافيه',
      'التعبئه',
      'وحدات التعبئه',
    },
    _ItemColumnKind.colors: {
      'color',
      'colors',
      'colour',
      'colours',
      'اللون',
      'الالوان',
    },
    _ItemColumnKind.advantages: {
      'advantages',
      'features',
      'highlights',
      'المميزات',
      'المزايا',
    },
    _ItemColumnKind.barcodes: {
      'barcode',
      'barcodes',
      'bar code',
      'sku',
      'ean',
      'upc',
      'الباركود',
      'الباركودات',
      'باركود',
      'الكود',
    },
    _ItemColumnKind.sellPrice: {
      'sell price',
      'sellprice',
      'sale price',
      'selling price',
      'price',
      'سعر البيع',
      'السعر',
    },
    _ItemColumnKind.purchasePrice: {
      'purchase price',
      'purchaseprice',
      'cost',
      'cost price',
      'buy price',
      'سعر الشراء',
      'التكلفه',
      'سعر التكلفه',
    },
    _ItemColumnKind.quantity: {
      'quantity',
      'qty',
      'stock',
      'count',
      'الكميه',
      'المخزون',
      'العدد',
    },
  };

  /// Parses an imported file automatically based on [fileName]'s extension.
  ItemImportResult parseBytesByExtension({
    required String fileName,
    required Uint8List bytes,
    List<DepartmentEntity> departments = const [],
    List<CategoryEntity> categories = const [],
    List<CompanyEntity> companies = const [],
    String defaultBaseUnit = 'حبة',
  }) {
    if (bytes.isEmpty) {
      return const ItemImportResult.failure(ItemImportError.emptyFile);
    }

    final lower = fileName.trim().toLowerCase();
    if (lower.endsWith('.xlsx')) {
      return parseExcelBytes(
        bytes: bytes,
        departments: departments,
        categories: categories,
        companies: companies,
        defaultBaseUnit: defaultBaseUnit,
      );
    }
    if (lower.endsWith('.json')) {
      return parseJsonBytes(
        bytes: bytes,
        departments: departments,
        categories: categories,
        companies: companies,
        defaultBaseUnit: defaultBaseUnit,
      );
    }
    if (lower.endsWith('.csv') ||
        lower.endsWith('.tsv') ||
        lower.endsWith('.txt')) {
      return parseCsvBytes(
        bytes: bytes,
        departments: departments,
        categories: categories,
        companies: companies,
        defaultBaseUnit: defaultBaseUnit,
      );
    }

    return const ItemImportResult.failure(ItemImportError.invalidFile);
  }

  /// Decodes an `.xlsx` workbook and maps rows into [ItemImportRow] records.
  ItemImportResult parseExcelBytes({
    required Uint8List bytes,
    List<DepartmentEntity> departments = const [],
    List<CategoryEntity> categories = const [],
    List<CompanyEntity> companies = const [],
    String defaultBaseUnit = 'حبة',
  }) {
    if (bytes.isEmpty) {
      return const ItemImportResult.failure(
        ItemImportError.emptyFile,
        format: ItemImportFormat.excel,
      );
    }

    final Excel excel;
    try {
      excel = Excel.decodeBytes(bytes);
    } catch (_) {
      return const ItemImportResult.failure(
        ItemImportError.invalidFile,
        format: ItemImportFormat.excel,
      );
    }

    String? chosenSheetName;
    Sheet? chosenSheet;
    for (final entry in excel.tables.entries) {
      final hasData = entry.value.rows.any(
        (row) => row.any((cell) => _cellToString(cell).isNotEmpty),
      );
      if (hasData) {
        chosenSheetName = entry.key;
        chosenSheet = entry.value;
        break;
      }
    }

    if (chosenSheet == null || chosenSheetName == null) {
      return const ItemImportResult.failure(
        ItemImportError.emptyFile,
        format: ItemImportFormat.excel,
      );
    }

    final table = chosenSheet.rows
        .map((row) => row.map(_cellToString).toList(growable: false))
        .toList(growable: false);

    return _parseTabularRows(
      rows: table,
      format: ItemImportFormat.excel,
      sheetName: chosenSheetName,
      departments: departments,
      categories: categories,
      companies: companies,
      defaultBaseUnit: defaultBaseUnit,
    );
  }

  /// Decodes UTF-8 CSV/TSV bytes into [ItemImportRow] records.
  ItemImportResult parseCsvBytes({
    required Uint8List bytes,
    List<DepartmentEntity> departments = const [],
    List<CategoryEntity> categories = const [],
    List<CompanyEntity> companies = const [],
    String defaultBaseUnit = 'حبة',
  }) {
    if (bytes.isEmpty) {
      return const ItemImportResult.failure(
        ItemImportError.emptyFile,
        format: ItemImportFormat.csv,
      );
    }
    final content = TabularImportUtils.decodeBytesToString(bytes);
    return parseCsvString(
      content: content,
      departments: departments,
      categories: categories,
      companies: companies,
      defaultBaseUnit: defaultBaseUnit,
    );
  }

  /// Parses CSV/TSV text into [ItemImportRow] records.
  ItemImportResult parseCsvString({
    required String content,
    ItemImportFormat format = ItemImportFormat.csv,
    List<DepartmentEntity> departments = const [],
    List<CategoryEntity> categories = const [],
    List<CompanyEntity> companies = const [],
    String defaultBaseUnit = 'حبة',
  }) {
    final rows = TabularImportUtils.parseDelimitedRows(content);
    if (rows.isEmpty) {
      return ItemImportResult.failure(
        ItemImportError.emptyFile,
        format: format,
      );
    }
    return _parseTabularRows(
      rows: rows,
      format: format,
      departments: departments,
      categories: categories,
      companies: companies,
      defaultBaseUnit: defaultBaseUnit,
    );
  }

  /// Decodes UTF-8 JSON bytes into [ItemImportRow] records.
  ItemImportResult parseJsonBytes({
    required Uint8List bytes,
    List<DepartmentEntity> departments = const [],
    List<CategoryEntity> categories = const [],
    List<CompanyEntity> companies = const [],
    String defaultBaseUnit = 'حبة',
  }) {
    if (bytes.isEmpty) {
      return const ItemImportResult.failure(
        ItemImportError.emptyFile,
        format: ItemImportFormat.json,
      );
    }
    final content = TabularImportUtils.decodeBytesToString(bytes);
    return parseJsonString(
      content: content,
      departments: departments,
      categories: categories,
      companies: companies,
      defaultBaseUnit: defaultBaseUnit,
    );
  }

  /// Parses JSON text (a single object, an array of objects, or `{"items": [...]}`).
  ItemImportResult parseJsonString({
    required String content,
    List<DepartmentEntity> departments = const [],
    List<CategoryEntity> categories = const [],
    List<CompanyEntity> companies = const [],
    String defaultBaseUnit = 'حبة',
  }) {
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      return const ItemImportResult.failure(
        ItemImportError.emptyFile,
        format: ItemImportFormat.json,
      );
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } catch (_) {
      return const ItemImportResult.failure(
        ItemImportError.invalidFile,
        format: ItemImportFormat.json,
      );
    }

    final List<dynamic> rawList;
    if (decoded is List) {
      rawList = decoded;
    } else if (decoded is Map) {
      final nested = decoded['items'] ?? decoded['data'] ?? decoded['products'];
      if (nested is List) {
        rawList = nested;
      } else {
        rawList = [decoded];
      }
    } else {
      return const ItemImportResult.failure(
        ItemImportError.invalidFile,
        format: ItemImportFormat.json,
      );
    }

    if (rawList.isEmpty) {
      return const ItemImportResult.failure(
        ItemImportError.emptyFile,
        format: ItemImportFormat.json,
      );
    }

    final results = <ItemImportRow>[];
    for (var i = 0; i < rawList.length; i++) {
      final entry = rawList[i];
      if (entry is! Map) {
        results.add(
          ItemImportRow(
            rowNumber: i + 1,
            status: ItemImportRowStatus.invalid,
            issue: ItemImportRowIssue.missingName,
          ),
        );
        continue;
      }
      results.add(
        _buildRowFromMap(
          rowNumber: i + 1,
          rawMap: entry.map((k, v) => MapEntry(k.toString(), v)),
          departments: departments,
          categories: categories,
          companies: companies,
          defaultBaseUnit: defaultBaseUnit,
        ),
      );
    }

    return ItemImportResult(
      format: ItemImportFormat.json,
      rows: List.unmodifiable(results),
    );
  }

  /// Auto-detects JSON vs TSV/CSV pasted text and parses it into [ItemImportResult].
  ItemImportResult parsePastedText({
    required String text,
    List<DepartmentEntity> departments = const [],
    List<CategoryEntity> categories = const [],
    List<CompanyEntity> companies = const [],
    String defaultBaseUnit = 'حبة',
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return const ItemImportResult.failure(
        ItemImportError.emptyFile,
        format: ItemImportFormat.pastedTable,
      );
    }

    if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
      return parseJsonString(
        content: trimmed,
        departments: departments,
        categories: categories,
        companies: companies,
        defaultBaseUnit: defaultBaseUnit,
      );
    }

    return parseCsvString(
      content: trimmed,
      format: ItemImportFormat.pastedTable,
      departments: departments,
      categories: categories,
      companies: companies,
      defaultBaseUnit: defaultBaseUnit,
    );
  }

  /// Generates a ready-to-fill `.xlsx` template with localized column headers.
  Uint8List generateExcelTemplateBytes({
    required bool isArabic,
    List<ItemEntity> sampleItems = const [],
  }) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    final sheetName = isArabic ? 'الأصناف' : 'Items';
    if (defaultSheet != sheetName) {
      excel.rename(defaultSheet, sheetName);
    }
    final sheet = excel[sheetName];

    final headers = _templateHeaders(isArabic);
    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());

    final headerStyle = CellStyle(bold: true);
    for (var col = 0; col < headers.length; col++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0),
      );
      cell.cellStyle = headerStyle;
      sheet.setColumnWidth(col, col == 0 ? 26 : 18);
    }

    for (final row in _templateSampleRows(
      isArabic: isArabic,
      sampleItems: sampleItems,
    )) {
      sheet.appendRow(row.map((v) => TextCellValue(v)).toList());
    }

    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? const <int>[]);
  }

  /// Generates a UTF-8 BOM `.csv` template with localized headers.
  Uint8List generateCsvTemplateBytes({
    required bool isArabic,
    List<ItemEntity> sampleItems = const [],
  }) {
    final rows = <List<String>>[
      _templateHeaders(isArabic),
      ..._templateSampleRows(isArabic: isArabic, sampleItems: sampleItems),
    ];
    return TabularImportUtils.encodeCsvBytesWithBom(rows);
  }

  /// Generates a formatted `.json` template array with localized sample data.
  String generateJsonTemplateString({
    required bool isArabic,
    List<ItemEntity> sampleItems = const [],
  }) {
    if (sampleItems.isNotEmpty) {
      final list = sampleItems.take(2).map((item) {
        return {
          'name': item.name,
          'subname': item.effectiveSubname,
          'popularNames': item.popularNames,
          'usageStatus': item.usageStatus.value,
          'company': item.effectiveCompany,
          'brand': item.brand,
          'manufactureYear': item.manufactureYear,
          'shortDescription': item.shortDescription,
          'fullDescription': item.effectiveFullDescription,
          'baseUnitName': item.baseUnitName,
          'extraUnits': const <Map<String, dynamic>>[],
          'colors': item.effectiveColors,
          'advantages': item.advantages,
          'barcodes': item.barcodes,
          'sellPrice': item.sellPrice,
          'purchasePrice': item.purchasePrice,
          'quantity': item.quantity,
        };
      }).toList();
      return const JsonEncoder.withIndent('  ').convert(list);
    }

    final sample = isArabic
        ? [
            {
              'name': 'سلك شبكة CAT6 أزرق',
              'subname': 'نحاس صافي 305م',
              'popularNames': ['كيبل شبكة', 'سلك انترنت'],
              'usageStatus': 'new',
              'company': 'شركة الفنار',
              'brand': 'الفنار',
              'manufactureYear': 2025,
              'shortDescription': 'سلك شبكة عالي السرعة CAT6.',
              'fullDescription': 'كابل شبكة نحاس صافي مناسب للتمديدات.',
              'baseUnitName': 'متر',
              'extraUnits': [
                {'name': 'لفة', 'quantityInParent': 305},
              ],
              'colors': ['أزرق'],
              'advantages': ['عزل ممتاز', 'نقل بيانات سريع'],
              'barcodes': ['628100000101'],
              'sellPrice': 3.5,
              'purchasePrice': 2.2,
              'quantity': 305,
            },
          ]
        : [
            {
              'name': 'CAT6 Network Cable Blue',
              'subname': 'Pure Copper 305m',
              'popularNames': ['LAN Cable', 'Ethernet Wire'],
              'usageStatus': 'new',
              'company': 'Alfanar',
              'brand': 'Alfanar',
              'manufactureYear': 2025,
              'shortDescription': 'High-speed CAT6 network cable.',
              'fullDescription':
                  'Pure copper Ethernet cable for commercial networks.',
              'baseUnitName': 'Meter',
              'extraUnits': [
                {'name': 'Roll', 'quantityInParent': 305},
              ],
              'colors': ['Blue'],
              'advantages': ['High shielding', 'Gigabit ready'],
              'barcodes': ['628100000101'],
              'sellPrice': 3.5,
              'purchasePrice': 2.2,
              'quantity': 305,
            },
          ];

    return const JsonEncoder.withIndent('  ').convert(sample);
  }

  List<String> _templateHeaders(bool isArabic) {
    return isArabic
        ? const [
            'اسم الصنف',
            'الاسم الفرعي',
            'الأسماء الشعبية',
            'حالة الاستخدام',
            'القسم',
            'الفئة',
            'الشركة المصنعة',
            'العلامة التجارية',
            'سنة الصنع',
            'الوصف المختصر',
            'الوصف الكامل',
            'الوحدة الأساسية',
            'الوحدات الإضافية',
            'الألوان',
            'المميزات',
            'الباركود',
            'سعر البيع',
            'سعر الشراء',
            'الكمية',
          ]
        : const [
            'Item Name',
            'Subname',
            'Popular Names',
            'Usage Status',
            'Department',
            'Category',
            'Company',
            'Brand',
            'Manufacture Year',
            'Short Description',
            'Full Description',
            'Base Unit',
            'Extra Units',
            'Colors',
            'Advantages',
            'Barcode',
            'Sell Price',
            'Purchase Price',
            'Quantity',
          ];
  }

  List<List<String>> _templateSampleRows({
    required bool isArabic,
    required List<ItemEntity> sampleItems,
  }) {
    if (sampleItems.isNotEmpty) {
      return sampleItems.take(2).map((item) {
        return [
          item.name,
          item.effectiveSubname ?? '',
          item.popularNames.join(', '),
          item.usageStatus.value,
          item.departmentId?.toString() ?? '',
          item.categoryId?.toString() ?? '',
          item.effectiveCompany ?? '',
          item.brand ?? '',
          item.manufactureYear?.toString() ?? '',
          item.shortDescription ?? '',
          item.effectiveFullDescription ?? '',
          item.baseUnitName,
          '',
          item.effectiveColors.join(', '),
          item.advantages.join(', '),
          item.barcodes.join(', '),
          item.sellPrice.toString(),
          item.purchasePrice.toString(),
          item.quantity.toString(),
        ];
      }).toList();
    }

    return [
      isArabic
          ? const [
              'سلك شبكة CAT6 أزرق',
              'نحاس صافي',
              'كيبل شبكة, سلك نت',
              'جديد',
              '',
              '',
              'شركة الفنار',
              'الفنار',
              '2025',
              'سلك شبكة عالي الجودة',
              'كابل شبكة نحاس صافي للتمديدات الاحترافية',
              'متر',
              'لفة=305',
              'أزرق',
              'عزل ممتاز, سرعة عالية',
              '628100000101',
              '3.5',
              '2.2',
              '305',
            ]
          : const [
              'CAT6 Network Cable Blue',
              'Pure Copper',
              'LAN Cable, Ethernet Wire',
              'new',
              '',
              '',
              'Alfanar',
              'Alfanar',
              '2025',
              'High-speed CAT6 network cable',
              'Pure copper Ethernet cable for commercial installations',
              'Meter',
              'Roll=305',
              'Blue',
              'High shielding, Gigabit ready',
              '628100000101',
              '3.5',
              '2.2',
              '305',
            ],
    ];
  }

  ItemImportResult _parseTabularRows({
    required List<List<String>> rows,
    required ItemImportFormat format,
    String? sheetName,
    required List<DepartmentEntity> departments,
    required List<CategoryEntity> categories,
    required List<CompanyEntity> companies,
    required String defaultBaseUnit,
  }) {
    final header = _detectHeader(rows);
    if (header == null) {
      return ItemImportResult.failure(
        ItemImportError.missingColumns,
        format: format,
      );
    }

    final results = <ItemImportRow>[];
    for (var i = header.rowIndex + 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.every((cell) => cell.trim().isEmpty)) continue;

      final rawMap = <String, dynamic>{};
      for (final entry in header.columns.entries) {
        final col = entry.value;
        if (col >= 0 && col < row.length) {
          rawMap[entry.key.name] = row[col];
        }
      }

      results.add(
        _buildRowFromMap(
          rowNumber: i + 1,
          rawMap: rawMap,
          departments: departments,
          categories: categories,
          companies: companies,
          defaultBaseUnit: defaultBaseUnit,
        ),
      );
    }

    if (results.isEmpty) {
      return ItemImportResult.failure(
        ItemImportError.emptyFile,
        format: format,
      );
    }

    return ItemImportResult(
      format: format,
      sheetName: sheetName,
      rows: List.unmodifiable(results),
    );
  }

  _DetectedTableHeader? _detectHeader(List<List<String>> rows) {
    final limit = rows.length < _maxHeaderScanRows
        ? rows.length
        : _maxHeaderScanRows;

    for (var r = 0; r < limit; r++) {
      final row = rows[r];
      final detected = <_ItemColumnKind, int>{};

      for (var c = 0; c < row.length; c++) {
        final normalized = TabularImportUtils.normalizeText(row[c]);
        if (normalized.isEmpty) continue;

        for (final entry in _columnAliases.entries) {
          if (detected.containsKey(entry.key)) continue;
          if (entry.value.contains(normalized)) {
            detected[entry.key] = c;
            break;
          }
        }
      }

      if (detected.containsKey(_ItemColumnKind.name)) {
        return _DetectedTableHeader(rowIndex: r, columns: detected);
      }
    }

    return null;
  }

  ItemImportRow _buildRowFromMap({
    required int rowNumber,
    required Map<String, dynamic> rawMap,
    required List<DepartmentEntity> departments,
    required List<CategoryEntity> categories,
    required List<CompanyEntity> companies,
    required String defaultBaseUnit,
  }) {
    final normalizedMap = <String, dynamic>{};
    for (final entry in rawMap.entries) {
      normalizedMap[TabularImportUtils.normalizeText(entry.key)] = entry.value;
    }

    dynamic readKind(_ItemColumnKind kind) {
      if (rawMap.containsKey(kind.name)) return rawMap[kind.name];
      for (final alias in _columnAliases[kind]!) {
        if (normalizedMap.containsKey(alias)) return normalizedMap[alias];
      }
      return null;
    }

    final rawName = _asTrimmedString(readKind(_ItemColumnKind.name));
    if (rawName.isEmpty) {
      return ItemImportRow(
        rowNumber: rowNumber,
        status: ItemImportRowStatus.invalid,
        issue: ItemImportRowIssue.missingName,
      );
    }

    // Validate manufacture year if supplied.
    final rawYearVal = readKind(_ItemColumnKind.manufactureYear);
    int? parsedYear;
    if (rawYearVal != null && rawYearVal.toString().trim().isNotEmpty) {
      parsedYear = TabularImportUtils.parseManufactureYear(
        rawYearVal.toString(),
      );
      if (parsedYear == null) {
        return ItemImportRow(
          rowNumber: rowNumber,
          status: ItemImportRowStatus.invalid,
          issue: ItemImportRowIssue.invalidYear,
          rawName: rawName,
        );
      }
    }

    // Validate sell price, purchase price, quantity if supplied.
    final rawSellPrice = readKind(_ItemColumnKind.sellPrice);
    var sellPrice = 0.0;
    if (rawSellPrice != null && rawSellPrice.toString().trim().isNotEmpty) {
      final parsed = TabularImportUtils.parseNonNegativeDouble(
        rawSellPrice.toString(),
      );
      if (parsed == null) {
        return ItemImportRow(
          rowNumber: rowNumber,
          status: ItemImportRowStatus.invalid,
          issue: ItemImportRowIssue.invalidPrice,
          rawName: rawName,
        );
      }
      sellPrice = parsed;
    }

    final rawPurchasePrice = readKind(_ItemColumnKind.purchasePrice);
    var purchasePrice = 0.0;
    if (rawPurchasePrice != null &&
        rawPurchasePrice.toString().trim().isNotEmpty) {
      final parsed = TabularImportUtils.parseNonNegativeDouble(
        rawPurchasePrice.toString(),
      );
      if (parsed == null) {
        return ItemImportRow(
          rowNumber: rowNumber,
          status: ItemImportRowStatus.invalid,
          issue: ItemImportRowIssue.invalidPrice,
          rawName: rawName,
        );
      }
      purchasePrice = parsed;
    }

    final rawQuantity = readKind(_ItemColumnKind.quantity);
    var quantity = 0;
    if (rawQuantity != null && rawQuantity.toString().trim().isNotEmpty) {
      final parsed = TabularImportUtils.parseNonNegativeInt(
        rawQuantity.toString(),
      );
      if (parsed == null) {
        return ItemImportRow(
          rowNumber: rowNumber,
          status: ItemImportRowStatus.invalid,
          issue: ItemImportRowIssue.invalidPrice,
          rawName: rawName,
        );
      }
      quantity = parsed;
    }

    final subname = _asNullableString(readKind(_ItemColumnKind.subname));
    final popularNames = _asStringList(readKind(_ItemColumnKind.popularNames));
    final usageRaw = _asNullableString(readKind(_ItemColumnKind.usageStatus));
    final usageStatus = ItemUsageStatus.fromString(usageRaw);

    final departmentId = _resolveDepartmentId(
      readKind(_ItemColumnKind.department),
      departments,
    );
    final categoryId = _resolveCategoryId(
      readKind(_ItemColumnKind.category),
      categories,
    );
    final companyMatch = _resolveCompany(
      readKind(_ItemColumnKind.company),
      companies,
    );

    final brand = _asNullableString(readKind(_ItemColumnKind.brand));
    final shortDescription = _asNullableString(
      readKind(_ItemColumnKind.shortDescription),
    );
    final fullDescription = _asNullableString(
      readKind(_ItemColumnKind.fullDescription),
    );
    final baseUnitName =
        _asNullableString(readKind(_ItemColumnKind.baseUnitName)) ??
        defaultBaseUnit;
    final extraUnits = _parseExtraUnits(readKind(_ItemColumnKind.extraUnits));
    final colors = _asStringList(readKind(_ItemColumnKind.colors));
    final advantages = _asStringList(readKind(_ItemColumnKind.advantages));
    final barcodes = _asStringList(readKind(_ItemColumnKind.barcodes))
        .map(TabularImportUtils.normalizeDigits)
        .map((b) => b.trim())
        .where((b) => b.isNotEmpty)
        .toList();

    final item = ItemEntity(
      name: rawName,
      subname: subname,
      popularNames: popularNames,
      usageStatus: usageStatus,
      company: companyMatch.$2,
      brand: brand,
      manufactureYear: parsedYear,
      shortDescription: shortDescription,
      fullDescription: fullDescription,
      colors: colors,
      barcodes: barcodes,
      advantages: advantages,
      sellPrice: sellPrice,
      purchasePrice: purchasePrice,
      quantity: quantity,
      baseUnitName: baseUnitName,
      departmentId: departmentId,
      categoryId: categoryId,
    );

    return ItemImportRow(
      rowNumber: rowNumber,
      status: ItemImportRowStatus.ready,
      rawName: rawName,
      item: item,
      companyId: companyMatch.$1,
      extraUnits: extraUnits,
      barcodes: barcodes,
    );
  }

  static int? _resolveDepartmentId(
    dynamic raw,
    List<DepartmentEntity> departments,
  ) {
    if (raw == null) return null;
    final str = raw.toString().trim();
    if (str.isEmpty) return null;
    final asInt = TabularImportUtils.parseNonNegativeInt(str);
    if (asInt != null) {
      final byId = departments.where((d) => d.id == asInt).firstOrNull;
      if (byId != null) return byId.id;
    }
    final norm = TabularImportUtils.normalizeText(str);
    return departments
        .where((d) => TabularImportUtils.normalizeText(d.name) == norm)
        .firstOrNull
        ?.id;
  }

  static int? _resolveCategoryId(dynamic raw, List<CategoryEntity> categories) {
    if (raw == null) return null;
    final str = raw.toString().trim();
    if (str.isEmpty) return null;
    final asInt = TabularImportUtils.parseNonNegativeInt(str);
    if (asInt != null) {
      final byId = categories.where((c) => c.id == asInt).firstOrNull;
      if (byId != null) return byId.id;
    }
    final norm = TabularImportUtils.normalizeText(str);
    return categories
        .where((c) => TabularImportUtils.normalizeText(c.name) == norm)
        .firstOrNull
        ?.id;
  }

  static (int?, String?) _resolveCompany(
    dynamic raw,
    List<CompanyEntity> companies,
  ) {
    if (raw == null) return (null, null);
    final str = raw.toString().trim();
    if (str.isEmpty) return (null, null);

    final asInt = TabularImportUtils.parseNonNegativeInt(str);
    if (asInt != null) {
      final byId = companies.where((c) => c.id == asInt).firstOrNull;
      if (byId != null) return (byId.id, byId.name);
    }

    final norm = TabularImportUtils.normalizeText(str);
    final byName = companies
        .where(
          (c) =>
              TabularImportUtils.normalizeText(c.name) == norm ||
              TabularImportUtils.normalizeText(c.arabicName) == norm ||
              TabularImportUtils.normalizeText(c.englishName) == norm,
        )
        .firstOrNull;
    if (byName != null) {
      return (byName.id, byName.name);
    }
    return (null, str);
  }

  /// Parses packaging unit strings such as `"لفة=305; كرتون=12@لفة"` or JSON
  /// arrays `[{"name": "Roll", "quantityInParent": 305}]`.
  static List<SuggestedUnit> _parseExtraUnits(dynamic raw) {
    if (raw == null) return const [];

    if (raw is List) {
      final out = <SuggestedUnit>[];
      for (final entry in raw) {
        if (entry is! Map) continue;
        final name = _asNullableString(entry['name']);
        final qtyRaw = entry['quantityInParent'] ?? entry['quantity'];
        final qty = qtyRaw is num
            ? qtyRaw.toDouble()
            : TabularImportUtils.parseNonNegativeDouble(
                qtyRaw?.toString() ?? '',
              );
        if (name != null && qty != null && qty > 0) {
          out.add(
            SuggestedUnit(
              name: name,
              quantityInParent: qty,
              parentUnitName: _asNullableString(entry['parentUnitName']),
              generalName: _asNullableString(entry['generalName']),
            ),
          );
        }
      }
      return out;
    }

    final str = raw.toString().trim();
    if (str.isEmpty) return const [];
    if (str.startsWith('[')) {
      try {
        final decoded = jsonDecode(str);
        if (decoded is List) return _parseExtraUnits(decoded);
      } catch (_) {}
    }

    final out = <SuggestedUnit>[];
    for (final token in str.split(RegExp(r'[;،|\n]+'))) {
      final segment = token.trim();
      if (segment.isEmpty) continue;
      final match = RegExp(
        r'^(.+?)\s*[=:]\s*([0-9٠-٩۰-۹.,٫]+)(?:\s*[@/]\s*(.+))?$',
      ).firstMatch(segment);
      if (match == null) continue;
      final unitName = match.group(1)!.trim();
      final qty = TabularImportUtils.parseNonNegativeDouble(match.group(2)!);
      final parentName = match.group(3)?.trim();
      if (unitName.isNotEmpty && qty != null && qty > 0) {
        out.add(
          SuggestedUnit(
            name: unitName,
            quantityInParent: qty,
            parentUnitName: (parentName != null && parentName.isNotEmpty)
                ? parentName
                : null,
          ),
        );
      }
    }
    return out;
  }

  static String _asTrimmedString(dynamic value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  static String? _asNullableString(dynamic value) {
    final s = _asTrimmedString(value);
    return s.isEmpty ? null : s;
  }

  static List<String> _asStringList(dynamic value) {
    if (value == null) return const [];
    if (value is List) {
      final out = <String>[];
      for (final item in value) {
        final s = item.toString().trim();
        if (s.isNotEmpty &&
            !out.any((e) => e.toLowerCase() == s.toLowerCase())) {
          out.add(s);
        }
      }
      return out;
    }
    return TabularImportUtils.splitMultiValue(value.toString());
  }

  static String _cellToString(Data? cell) {
    final value = cell?.value;
    if (value == null) return '';
    return switch (value) {
      TextCellValue(:final value) => (value.text ?? value.toString()).trim(),
      IntCellValue(:final value) => value.toString(),
      DoubleCellValue(:final value) =>
        value == value.truncateToDouble()
            ? value.toInt().toString()
            : value.toString(),
      BoolCellValue(:final value) => value.toString(),
      FormulaCellValue(:final formula) => formula.trim(),
      DateCellValue() => value.asDateTimeLocal().toIso8601String(),
      DateTimeCellValue() => value.asDateTimeLocal().toIso8601String(),
      TimeCellValue() => value.toString(),
    };
  }
}
