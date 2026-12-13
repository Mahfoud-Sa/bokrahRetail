import 'dart:typed_data';

import 'package:bokrah_retailer/app/core/widgets/inputs/inline_invoice_grid.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_calculator.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:equatable/equatable.dart';
import 'package:excel/excel.dart';

/// Top-level file parsing errors when reading an Excel workbook.
enum PurchaseExcelImportError { invalidFile, emptyFile, missingColumns }

/// Resolution status for a single Excel data row.
enum PurchaseExcelRowStatus { matched, unmatched, invalid }

/// Reason why a row was marked [PurchaseExcelRowStatus.invalid] or
/// [PurchaseExcelRowStatus.unmatched].
enum PurchaseExcelRowIssue {
  itemNotFound,
  missingIdentifier,
  invalidQuantity,
  invalidUnitCost,
}

/// Parsed and matched representation of a single row from an Excel sheet.
class PurchaseExcelRowResult extends Equatable {
  /// 1-based Excel row number (including header row) for easy user reference.
  final int rowNumber;
  final PurchaseExcelRowStatus status;
  final PurchaseExcelRowIssue? issue;

  final String rawBarcode;
  final String rawItemName;
  final String rawUnitName;
  final String rawQuantity;
  final String rawUnitCost;

  final ItemEntity? matchedItem;
  final UnitEntity? matchedUnit;
  final int? quantity;
  final double? unitCost;

  const PurchaseExcelRowResult({
    required this.rowNumber,
    required this.status,
    this.issue,
    this.rawBarcode = '',
    this.rawItemName = '',
    this.rawUnitName = '',
    this.rawQuantity = '',
    this.rawUnitCost = '',
    this.matchedItem,
    this.matchedUnit,
    this.quantity,
    this.unitCost,
  });

  bool get isMatched =>
      status == PurchaseExcelRowStatus.matched &&
      matchedItem != null &&
      quantity != null &&
      unitCost != null;

  double get lineTotal =>
      isMatched ? PurchaseCalculator.roundMoney(quantity! * unitCost!) : 0.0;

  @override
  List<Object?> get props => [
    rowNumber,
    status,
    issue,
    rawBarcode,
    rawItemName,
    rawUnitName,
    rawQuantity,
    rawUnitCost,
    matchedItem?.id,
    matchedItem?.name,
    matchedUnit?.id,
    matchedUnit?.name,
    quantity,
    unitCost,
  ];
}

/// Aggregate result of parsing an Excel workbook for a purchase invoice.
class PurchaseExcelImportResult extends Equatable {
  final PurchaseExcelImportError? error;
  final String? sheetName;
  final List<PurchaseExcelRowResult> rows;

  const PurchaseExcelImportResult({
    this.error,
    this.sheetName,
    this.rows = const [],
  });

  const PurchaseExcelImportResult.failure(PurchaseExcelImportError error)
    : this(error: error);

  bool get hasError => error != null;

  List<PurchaseExcelRowResult> get matchedRows => rows
      .where((r) => r.status == PurchaseExcelRowStatus.matched)
      .toList(growable: false);

  List<PurchaseExcelRowResult> get unmatchedRows => rows
      .where((r) => r.status == PurchaseExcelRowStatus.unmatched)
      .toList(growable: false);

  List<PurchaseExcelRowResult> get invalidRows => rows
      .where((r) => r.status == PurchaseExcelRowStatus.invalid)
      .toList(growable: false);

  double get matchedSubtotal => PurchaseCalculator.roundMoney(
    matchedRows.fold<double>(0.0, (sum, row) => sum + row.lineTotal),
  );

  @override
  List<Object?> get props => [error, sheetName, rows];
}

enum _ExcelColumnKind { barcode, itemName, unit, quantity, unitCost }

class _DetectedHeader {
  final int rowIndex;
  final Map<_ExcelColumnKind, int> columnIndices;

  const _DetectedHeader({required this.rowIndex, required this.columnIndices});
}

/// Parses `.xlsx` purchase invoice line items with flexible Arabic/English
/// header detection and generates ready-to-fill `.xlsx` templates.
class PurchaseExcelImporter {
  const PurchaseExcelImporter();

  static const int _maxHeaderScanRows = 10;

  static const Map<_ExcelColumnKind, Set<String>> _headerAliases = {
    _ExcelColumnKind.barcode: {
      'barcode',
      'bar code',
      'sku',
      'code',
      'item code',
      'product code',
      'ean',
      'upc',
      'الباركود',
      'باركود',
      'الرمز',
      'رمز الصنف',
      'كود',
      'كود الصنف',
      'رقم الصنف',
    },
    _ExcelColumnKind.itemName: {
      'item',
      'item name',
      'product',
      'product name',
      'name',
      'description',
      'title',
      'اسم الصنف',
      'الصنف',
      'اسم المنتج',
      'المنتج',
      'الاسم',
      'اسم الماده',
      'الماده',
      'الوصف',
      'البيان',
    },
    _ExcelColumnKind.unit: {
      'unit',
      'unit name',
      'uom',
      'package',
      'packaging',
      'الوحده',
      'وحده',
      'وحده القياس',
      'العبوه',
    },
    _ExcelColumnKind.quantity: {
      'qty',
      'quantity',
      'count',
      'amount',
      'units',
      'الكميه',
      'كميه',
      'العدد',
      'عدد',
    },
    _ExcelColumnKind.unitCost: {
      'cost',
      'unit cost',
      'purchase price',
      'buy price',
      'price',
      'unit price',
      'rate',
      'سعر التكلفه',
      'التكلفه',
      'سعر الشراء',
      'السعر',
      'سعر الوحده',
      'سعر الشراء للوحده',
    },
  };

  /// Decodes `.xlsx` [bytes], detects Arabic/English headers, and matches
  /// rows against [catalogItems] and [unitsByItemId].
  PurchaseExcelImportResult parseBytes({
    required Uint8List bytes,
    required List<ItemEntity> catalogItems,
    required Map<int, List<UnitEntity>> unitsByItemId,
  }) {
    if (bytes.isEmpty) {
      return const PurchaseExcelImportResult.failure(
        PurchaseExcelImportError.emptyFile,
      );
    }

    final Excel excel;
    try {
      excel = Excel.decodeBytes(bytes);
    } catch (_) {
      return const PurchaseExcelImportResult.failure(
        PurchaseExcelImportError.invalidFile,
      );
    }

    if (excel.tables.isEmpty) {
      return const PurchaseExcelImportResult.failure(
        PurchaseExcelImportError.emptyFile,
      );
    }

    // Pick the first non-empty sheet.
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
      return const PurchaseExcelImportResult.failure(
        PurchaseExcelImportError.emptyFile,
      );
    }

    final header = _detectHeader(chosenSheet.rows);
    if (header == null) {
      return const PurchaseExcelImportResult.failure(
        PurchaseExcelImportError.missingColumns,
      );
    }

    // Build fast lookup indexes.
    final itemById = <int, ItemEntity>{
      for (final item in catalogItems)
        if (item.id != null) item.id!: item,
    };
    final itemByBarcode = <String, ItemEntity>{};
    final unitByBarcode = <String, (ItemEntity, UnitEntity)>{};
    final itemByNormalizedName = <String, ItemEntity>{};

    for (final item in catalogItems) {
      for (final code in item.barcodes) {
        final key = _normalizeBarcode(code);
        if (key.isNotEmpty) {
          itemByBarcode.putIfAbsent(key, () => item);
        }
      }
      if (item.qrCode != null) {
        final key = _normalizeBarcode(item.qrCode!);
        if (key.isNotEmpty) {
          itemByBarcode.putIfAbsent(key, () => item);
        }
      }

      final nameKey = normalizeText(item.name);
      if (nameKey.isNotEmpty) {
        itemByNormalizedName.putIfAbsent(nameKey, () => item);
      }
      if (item.subname != null) {
        final subKey = normalizeText(item.subname!);
        if (subKey.isNotEmpty) {
          itemByNormalizedName.putIfAbsent(subKey, () => item);
        }
      }
      for (final popular in item.popularNames) {
        final popKey = normalizeText(popular);
        if (popKey.isNotEmpty) {
          itemByNormalizedName.putIfAbsent(popKey, () => item);
        }
      }
    }

    for (final entry in unitsByItemId.entries) {
      final owningItem = itemById[entry.key];
      if (owningItem == null) continue;
      for (final unit in entry.value) {
        for (final code in unit.barcodes) {
          final key = _normalizeBarcode(code);
          if (key.isNotEmpty) {
            unitByBarcode.putIfAbsent(key, () => (owningItem, unit));
          }
        }
      }
    }

    final results = <PurchaseExcelRowResult>[];
    final cols = header.columnIndices;

    for (var i = header.rowIndex + 1; i < chosenSheet.rows.length; i++) {
      final row = chosenSheet.rows[i];
      if (_isRowBlank(row)) continue;

      final rowNumber = i + 1; // 1-based Excel row index.
      final rawBarcode = _readColumn(row, cols[_ExcelColumnKind.barcode]);
      final rawItemName = _readColumn(row, cols[_ExcelColumnKind.itemName]);
      final rawUnitName = _readColumn(row, cols[_ExcelColumnKind.unit]);
      final rawQuantity = _readColumn(row, cols[_ExcelColumnKind.quantity]);
      final rawUnitCost = _readColumn(row, cols[_ExcelColumnKind.unitCost]);

      if (rawBarcode.isEmpty && rawItemName.isEmpty) {
        results.add(
          PurchaseExcelRowResult(
            rowNumber: rowNumber,
            status: PurchaseExcelRowStatus.invalid,
            issue: PurchaseExcelRowIssue.missingIdentifier,
            rawBarcode: rawBarcode,
            rawItemName: rawItemName,
            rawUnitName: rawUnitName,
            rawQuantity: rawQuantity,
            rawUnitCost: rawUnitCost,
          ),
        );
        continue;
      }

      // Resolve quantity (defaults to 1 only if no quantity column exists).
      final int? parsedQty;
      if (cols[_ExcelColumnKind.quantity] == null) {
        parsedQty = 1;
      } else {
        parsedQty = parsePositiveInt(rawQuantity);
      }

      if (parsedQty == null || parsedQty <= 0) {
        results.add(
          PurchaseExcelRowResult(
            rowNumber: rowNumber,
            status: PurchaseExcelRowStatus.invalid,
            issue: PurchaseExcelRowIssue.invalidQuantity,
            rawBarcode: rawBarcode,
            rawItemName: rawItemName,
            rawUnitName: rawUnitName,
            rawQuantity: rawQuantity,
            rawUnitCost: rawUnitCost,
          ),
        );
        continue;
      }

      // Validate explicit unit cost if provided.
      double? parsedCost;
      if (rawUnitCost.isNotEmpty) {
        parsedCost = parseNonNegativeDouble(rawUnitCost);
        if (parsedCost == null) {
          results.add(
            PurchaseExcelRowResult(
              rowNumber: rowNumber,
              status: PurchaseExcelRowStatus.invalid,
              issue: PurchaseExcelRowIssue.invalidUnitCost,
              rawBarcode: rawBarcode,
              rawItemName: rawItemName,
              rawUnitName: rawUnitName,
              rawQuantity: rawQuantity,
              rawUnitCost: rawUnitCost,
              quantity: parsedQty,
            ),
          );
          continue;
        }
      }

      // Match catalog item (priority: unit barcode -> item barcode -> name).
      ItemEntity? matchedItem;
      UnitEntity? matchedUnit;

      final barcodeKey = _normalizeBarcode(rawBarcode);
      if (barcodeKey.isNotEmpty) {
        final unitHit = unitByBarcode[barcodeKey];
        if (unitHit != null) {
          matchedItem = unitHit.$1;
          matchedUnit = unitHit.$2;
        } else {
          matchedItem = itemByBarcode[barcodeKey];
        }
      }

      if (matchedItem == null && rawItemName.isNotEmpty) {
        final nameKey = normalizeText(rawItemName);
        matchedItem = itemByNormalizedName[nameKey];
      }

      if (matchedItem == null) {
        results.add(
          PurchaseExcelRowResult(
            rowNumber: rowNumber,
            status: PurchaseExcelRowStatus.unmatched,
            issue: PurchaseExcelRowIssue.itemNotFound,
            rawBarcode: rawBarcode,
            rawItemName: rawItemName,
            rawUnitName: rawUnitName,
            rawQuantity: rawQuantity,
            rawUnitCost: rawUnitCost,
            quantity: parsedQty,
            unitCost: parsedCost,
          ),
        );
        continue;
      }

      // Resolve attached unit for matched item.
      final itemUnits = matchedItem.id != null
          ? (unitsByItemId[matchedItem.id!] ?? const <UnitEntity>[])
          : const <UnitEntity>[];

      if (rawUnitName.isNotEmpty && itemUnits.isNotEmpty) {
        final unitKey = normalizeText(rawUnitName);
        final explicitUnit = itemUnits.where((u) {
          return normalizeText(u.name) == unitKey ||
              (u.symbol.trim().isNotEmpty &&
                  normalizeText(u.symbol) == unitKey);
        }).firstOrNull;
        if (explicitUnit != null) {
          matchedUnit = explicitUnit;
        }
      }
      matchedUnit ??= InvoiceGridRow.resolveDefaultUnit(itemUnits);

      final factor = matchedUnit?.factor ?? 1.0;
      final effectiveCost = parsedCost != null
          ? PurchaseCalculator.roundMoney(parsedCost)
          : PurchaseCalculator.roundMoney(matchedItem.purchasePrice * factor);

      results.add(
        PurchaseExcelRowResult(
          rowNumber: rowNumber,
          status: PurchaseExcelRowStatus.matched,
          rawBarcode: rawBarcode,
          rawItemName: rawItemName,
          rawUnitName: rawUnitName,
          rawQuantity: rawQuantity,
          rawUnitCost: rawUnitCost,
          matchedItem: matchedItem,
          matchedUnit: matchedUnit,
          quantity: parsedQty,
          unitCost: effectiveCost,
        ),
      );
    }

    if (results.isEmpty) {
      return const PurchaseExcelImportResult.failure(
        PurchaseExcelImportError.emptyFile,
      );
    }

    return PurchaseExcelImportResult(
      sheetName: chosenSheetName,
      rows: List.unmodifiable(results),
    );
  }

  /// Generates a ready-to-fill `.xlsx` template with localized headers and
  /// optional sample rows from the user's catalog.
  Uint8List generateTemplateBytes({
    required bool isArabic,
    List<ItemEntity> sampleItems = const [],
    Map<int, List<UnitEntity>> unitsByItemId = const {},
  }) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    final sheetName = isArabic ? 'فواتير الشراء' : 'Purchase Items';
    if (defaultSheet != sheetName) {
      excel.rename(defaultSheet, sheetName);
    }
    final sheet = excel[sheetName];

    final headers = isArabic
        ? const ['الباركود', 'اسم الصنف', 'الوحدة', 'الكمية', 'سعر التكلفة']
        : const ['Barcode', 'Item Name', 'Unit', 'Quantity', 'Unit Cost'];

    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());

    final headerStyle = CellStyle(bold: true);
    for (var col = 0; col < headers.length; col++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0),
      );
      cell.cellStyle = headerStyle;
      sheet.setColumnWidth(col, col == 1 ? 28 : 18);
    }

    if (sampleItems.isNotEmpty) {
      for (final item in sampleItems.take(2)) {
        final itemUnits = item.id != null
            ? (unitsByItemId[item.id!] ?? const <UnitEntity>[])
            : const <UnitEntity>[];
        final defaultUnit = InvoiceGridRow.resolveDefaultUnit(itemUnits);
        final barcode = item.barcodes.isNotEmpty
            ? item.barcodes.first
            : (item.qrCode ?? '');
        sheet.appendRow([
          TextCellValue(barcode),
          TextCellValue(item.name),
          TextCellValue(defaultUnit?.name ?? ''),
          IntCellValue(10),
          DoubleCellValue(item.purchasePrice),
        ]);
      }
    } else {
      sheet.appendRow([
        TextCellValue('628100000001'),
        TextCellValue(isArabic ? 'مثال: سكر أبيض 1 كجم' : 'Example: Sugar 1kg'),
        TextCellValue(isArabic ? 'حبة' : 'Piece'),
        IntCellValue(10),
        DoubleCellValue(25.0),
      ]);
    }

    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? const <int>[]);
  }

  _DetectedHeader? _detectHeader(List<List<Data?>> rows) {
    final limit = rows.length < _maxHeaderScanRows
        ? rows.length
        : _maxHeaderScanRows;

    for (var r = 0; r < limit; r++) {
      final row = rows[r];
      final detected = <_ExcelColumnKind, int>{};

      for (var c = 0; c < row.length; c++) {
        final normalized = normalizeText(_cellToString(row[c]));
        if (normalized.isEmpty) continue;

        for (final entry in _headerAliases.entries) {
          if (detected.containsKey(entry.key)) continue;
          if (entry.value.contains(normalized)) {
            detected[entry.key] = c;
            break;
          }
        }
      }

      final hasIdentifier =
          detected.containsKey(_ExcelColumnKind.barcode) ||
          detected.containsKey(_ExcelColumnKind.itemName);
      if (hasIdentifier && detected.length >= 2) {
        return _DetectedHeader(rowIndex: r, columnIndices: detected);
      }
      if (hasIdentifier && detected.length == 1 && row.length == 1) {
        return _DetectedHeader(rowIndex: r, columnIndices: detected);
      }
    }

    return null;
  }

  static bool _isRowBlank(List<Data?> row) {
    for (final cell in row) {
      if (_cellToString(cell).isNotEmpty) return false;
    }
    return true;
  }

  static String _readColumn(List<Data?> row, int? colIndex) {
    if (colIndex == null || colIndex < 0 || colIndex >= row.length) return '';
    return _cellToString(row[colIndex]);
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

  static String _normalizeBarcode(String raw) =>
      normalizeDigits(raw).trim().toLowerCase();

  /// Normalizes Arabic and English text for forgiving header and name matching.
  static String normalizeText(String input) {
    var s = normalizeDigits(input).trim().toLowerCase();
    if (s.isEmpty) return '';
    // Remove Arabic diacritics and tatweel.
    s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
    // Normalize Arabic letter variants.
    s = s
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('_', ' ')
        .replaceAll('-', ' ');
    // Collapse repeated whitespace.
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Converts Arabic-Indic and Eastern Arabic-Indic digits to ASCII digits.
  static String normalizeDigits(String input) {
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    const easternArabic = '۰۱۲۳۴۵۶۷۸۹';
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      final ai = arabicIndic.indexOf(ch);
      if (ai != -1) {
        buffer.write(ai);
        continue;
      }
      final ea = easternArabic.indexOf(ch);
      if (ea != -1) {
        buffer.write(ea);
        continue;
      }
      buffer.write(ch);
    }
    return buffer.toString();
  }

  static int? parsePositiveInt(String raw) {
    final cleaned = _cleanNumericString(raw);
    if (cleaned.isEmpty) return null;
    final asInt = int.tryParse(cleaned);
    if (asInt != null) return asInt > 0 ? asInt : null;
    final asDouble = double.tryParse(cleaned);
    if (asDouble == null || asDouble <= 0) return null;
    if ((asDouble - asDouble.roundToDouble()).abs() > 0.0001) return null;
    return asDouble.round();
  }

  static double? parseNonNegativeDouble(String raw) {
    final cleaned = _cleanNumericString(raw);
    if (cleaned.isEmpty) return null;
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed < 0 || parsed.isNaN || parsed.isInfinite) {
      return null;
    }
    return parsed;
  }

  static String _cleanNumericString(String raw) {
    var s = normalizeDigits(raw).trim();
    s = s.replaceAll('٫', '.').replaceAll('٬', '').replaceAll(',', '');
    return s;
  }
}
