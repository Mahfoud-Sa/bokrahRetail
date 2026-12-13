import 'dart:typed_data';

import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/repositories/items_repository.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/repositories/purchase_invoices_repository.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_excel_importer.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/pages/create_purchase_invoice_page.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/widgets/purchase_excel_import_dialog.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/measurement_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/repositories/unit_repository.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/repositories/warehouse_repository.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _buildWorkbook(
  List<List<CellValue?>> rows, {
  String sheetName = 'Sheet1',
}) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != sheetName) {
    excel.rename(defaultSheet, sheetName);
  }
  final sheet = excel[sheetName];
  for (final row in rows) {
    sheet.appendRow(row);
  }
  return Uint8List.fromList(excel.encode()!);
}

class _FakeItemsRepo implements ItemsRepository {
  final List<ItemEntity> _items;
  _FakeItemsRepo(this._items);

  @override
  Future<List<ItemEntity>> getAllItems() async => _items;

  @override
  Future<ItemEntity?> getItemById(int id) async =>
      _items.where((i) => i.id == id).firstOrNull;

  @override
  Future<ItemEntity?> saveItem(ItemEntity item) async => item;

  @override
  Future<bool> updateItem(ItemEntity item) async => true;

  @override
  Future<bool> deleteItem(int id) async => true;
}

class _FakeWarehouseRepo implements WarehouseRepository {
  final List<WarehouseEntity> _warehouses;
  _FakeWarehouseRepo(this._warehouses);

  @override
  Future<List<WarehouseEntity>> getAllWarehouses() async => _warehouses;

  @override
  Future<WarehouseEntity?> getWarehouseById(int id) async =>
      _warehouses.where((w) => w.id == id).firstOrNull;

  @override
  Future<WarehouseEntity?> saveWarehouse(WarehouseEntity warehouse) async =>
      warehouse;

  @override
  Future<bool> updateWarehouse(WarehouseEntity warehouse) async => true;

  @override
  Future<bool> deleteWarehouse(int id) async => true;

  @override
  Future<bool> setDefaultWarehouse(int id) async => true;
}

class _FakePurchaseRepo implements PurchaseInvoicesRepository {
  @override
  Future<List<PurchaseInvoiceEntity>> getAllPurchaseInvoices() async =>
      const [];

  @override
  Future<PurchaseInvoiceEntity?> getPurchaseInvoiceById(int id) async => null;

  @override
  Future<PurchaseInvoiceEntity?> savePurchaseInvoice(
    PurchaseInvoiceEntity invoice,
  ) async => invoice.copyWith(id: 1);
}

class _FakeUnitRepo implements UnitRepository {
  final List<UnitEntity> _units;
  _FakeUnitRepo(this._units);

  @override
  Future<List<MeasurementEntity>> getAllMeasurements() async => const [];

  @override
  Future<MeasurementEntity?> saveMeasurement(
    MeasurementEntity measurement,
  ) async => measurement;

  @override
  Future<bool> updateMeasurement(MeasurementEntity measurement) async => true;

  @override
  Future<bool> deleteMeasurement(int id) async => true;

  @override
  Future<List<UnitEntity>> getAllUnits() async => _units;

  @override
  Future<List<UnitEntity>> getSystemUnits() async => const [];

  @override
  Future<List<UnitEntity>> getUnitsByItemId(int itemId) async =>
      _units.where((u) => u.itemId == itemId).toList();

  @override
  Future<List<UnitEntity>> getUnitsByMeasurementId(int measurementId) async =>
      _units.where((u) => u.measurementId == measurementId).toList();

  @override
  Future<UnitEntity?> saveUnit(UnitEntity unit) async => unit;

  @override
  Future<bool> updateUnit(UnitEntity unit) async => true;

  @override
  Future<bool> deleteUnit(int id) async => true;

  @override
  Future<bool> saveUnits(List<UnitEntity> units) async => true;

  @override
  Future<bool> deleteUnitsByItemId(int itemId) async => true;
}

void main() {
  const importer = PurchaseExcelImporter();

  final sugarItem = ItemEntity(
    id: 1,
    name: 'سكر أبيض 1 كجم',
    barcodes: const ['628100000001'],
    purchasePrice: 12.5,
    sellPrice: 15.0,
    quantity: 20,
  );
  final riceItem = ItemEntity(
    id: 2,
    name: 'Basmati Rice 5kg',
    barcodes: const ['628100000002'],
    purchasePrice: 40.0,
    sellPrice: 50.0,
    quantity: 10,
  );

  final sugarPiece = const UnitEntity(
    id: 10,
    name: 'حبة',
    symbol: 'pcs',
    factor: 1.0,
    itemId: 1,
    isItemBaseUnit: true,
  );
  final sugarCarton = const UnitEntity(
    id: 11,
    name: 'كرتون',
    symbol: 'ctn',
    factor: 12.0,
    itemId: 1,
    barcodes: ['628100000099'],
  );

  final catalog = [sugarItem, riceItem];
  final unitsByItemId = {
    1: [sugarPiece, sugarCarton],
  };

  group('PurchaseExcelImporter', () {
    test(
      'parses English headers and matches by barcode, unit barcode, and name',
      () {
        final bytes = _buildWorkbook([
          [
            TextCellValue('Barcode'),
            TextCellValue('Item Name'),
            TextCellValue('Unit'),
            TextCellValue('Quantity'),
            TextCellValue('Unit Cost'),
          ],
          // Match by unit barcode -> selects Carton automatically
          [
            TextCellValue('628100000099'),
            TextCellValue(''),
            TextCellValue(''),
            IntCellValue(2),
            DoubleCellValue(140.0),
          ],
          // Match by item name with empty unit cost -> falls back to purchasePrice
          [
            TextCellValue(''),
            TextCellValue('basmati rice 5kg'),
            TextCellValue(''),
            IntCellValue(5),
            TextCellValue(''),
          ],
        ]);

        final result = importer.parseBytes(
          bytes: bytes,
          catalogItems: catalog,
          unitsByItemId: unitsByItemId,
        );

        expect(result.hasError, isFalse);
        expect(result.matchedRows, hasLength(2));
        expect(result.unmatchedRows, isEmpty);
        expect(result.invalidRows, isEmpty);

        final first = result.matchedRows[0];
        expect(first.matchedItem?.id, 1);
        expect(first.matchedUnit?.id, 11); // Carton via unit barcode
        expect(first.quantity, 2);
        expect(first.unitCost, 140.0);
        expect(first.lineTotal, 280.0);

        final second = result.matchedRows[1];
        expect(second.matchedItem?.id, 2);
        expect(second.quantity, 5);
        expect(second.unitCost, 40.0); // Default item purchase price
        expect(second.lineTotal, 200.0);
        expect(result.matchedSubtotal, 480.0);
      },
    );

    test(
      'parses Arabic headers, Arabic-Indic numerals, and banner rows above header',
      () {
        final bytes = _buildWorkbook([
          [TextCellValue('فاتورة مشتريات المورد - يناير')],
          [
            TextCellValue('الباركود'),
            TextCellValue('اسم الصنف'),
            TextCellValue('الوحدة'),
            TextCellValue('الكمية'),
            TextCellValue('سعر التكلفة'),
          ],
          // Normalized Arabic name (ا instead of أ) + Arabic-Indic digits + unit name
          [
            TextCellValue(''),
            TextCellValue('سكر ابيض 1 كجم'),
            TextCellValue('كرتون'),
            TextCellValue('٣'),
            TextCellValue('١٥٠٫٥'),
          ],
        ]);

        final result = importer.parseBytes(
          bytes: bytes,
          catalogItems: catalog,
          unitsByItemId: unitsByItemId,
        );

        expect(result.hasError, isFalse);
        expect(result.matchedRows, hasLength(1));
        final row = result.matchedRows.first;
        expect(row.rowNumber, 3);
        expect(row.matchedItem?.id, 1);
        expect(row.matchedUnit?.id, 11);
        expect(row.quantity, 3);
        expect(row.unitCost, 150.5);
      },
    );

    test(
      'classifies unmatched items and invalid quantities/costs separately',
      () {
        final bytes = _buildWorkbook([
          [
            TextCellValue('Barcode'),
            TextCellValue('Item Name'),
            TextCellValue('Quantity'),
            TextCellValue('Unit Cost'),
          ],
          // Valid matched
          [
            TextCellValue('628100000001'),
            TextCellValue(''),
            IntCellValue(4),
            DoubleCellValue(12.0),
          ],
          // Unmatched item
          [
            TextCellValue('999999999'),
            TextCellValue('Unknown Product'),
            IntCellValue(2),
            DoubleCellValue(10.0),
          ],
          // Invalid quantity (0)
          [
            TextCellValue('628100000002'),
            TextCellValue('Basmati Rice 5kg'),
            IntCellValue(0),
            DoubleCellValue(40.0),
          ],
          // Invalid unit cost (-5)
          [
            TextCellValue('628100000002'),
            TextCellValue('Basmati Rice 5kg'),
            IntCellValue(2),
            DoubleCellValue(-5.0),
          ],
        ]);

        final result = importer.parseBytes(
          bytes: bytes,
          catalogItems: catalog,
          unitsByItemId: unitsByItemId,
        );

        expect(result.hasError, isFalse);
        expect(result.matchedRows, hasLength(1));
        expect(result.unmatchedRows, hasLength(1));
        expect(
          result.unmatchedRows.first.issue,
          PurchaseExcelRowIssue.itemNotFound,
        );
        expect(result.invalidRows, hasLength(2));
        expect(
          result.invalidRows[0].issue,
          PurchaseExcelRowIssue.invalidQuantity,
        );
        expect(
          result.invalidRows[1].issue,
          PurchaseExcelRowIssue.invalidUnitCost,
        );
      },
    );

    test(
      'returns appropriate errors for corrupt, empty, or headerless files',
      () {
        expect(
          importer
              .parseBytes(
                bytes: Uint8List.fromList([1, 2, 3, 4]),
                catalogItems: catalog,
                unitsByItemId: unitsByItemId,
              )
              .error,
          PurchaseExcelImportError.invalidFile,
        );

        expect(
          importer
              .parseBytes(
                bytes: Uint8List(0),
                catalogItems: catalog,
                unitsByItemId: unitsByItemId,
              )
              .error,
          PurchaseExcelImportError.emptyFile,
        );

        final noHeaders = _buildWorkbook([
          [TextCellValue('Col A'), TextCellValue('Col B')],
          [TextCellValue('Foo'), TextCellValue('Bar')],
        ]);
        expect(
          importer
              .parseBytes(
                bytes: noHeaders,
                catalogItems: catalog,
                unitsByItemId: unitsByItemId,
              )
              .error,
          PurchaseExcelImportError.missingColumns,
        );
      },
    );

    test(
      'generated Arabic and English templates round-trip through parseBytes',
      () {
        for (final isArabic in [true, false]) {
          final templateBytes = importer.generateTemplateBytes(
            isArabic: isArabic,
            sampleItems: catalog,
            unitsByItemId: unitsByItemId,
          );
          expect(templateBytes, isNotEmpty);

          final parsed = importer.parseBytes(
            bytes: templateBytes,
            catalogItems: catalog,
            unitsByItemId: unitsByItemId,
          );
          expect(parsed.hasError, isFalse);
          expect(parsed.matchedRows, hasLength(2));
          expect(parsed.matchedRows[0].matchedItem?.id, 1);
          expect(parsed.matchedRows[1].matchedItem?.id, 2);
        }
      },
    );
  });

  group('CreatePurchaseInvoicePage Excel import UI', () {
    testWidgets(
      'imports matched rows via preview dialog and downloads template',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final itemsService = ItemsService(repository: _FakeItemsRepo(catalog));
        final warehouseRepo = _FakeWarehouseRepo([
          WarehouseEntity(
            id: 1,
            name: 'Main Warehouse',
            isDefault: true,
            createdAt: DateTime(2026),
          ),
        ]);
        final purchaseRepo = _FakePurchaseRepo();
        final unitRepo = _FakeUnitRepo([sugarPiece, sugarCarton]);

        final sampleExcelBytes = _buildWorkbook([
          [
            TextCellValue('Barcode'),
            TextCellValue('Item Name'),
            TextCellValue('Quantity'),
            TextCellValue('Unit Cost'),
          ],
          [
            TextCellValue('628100000001'),
            TextCellValue(''),
            IntCellValue(3),
            DoubleCellValue(15.0),
          ],
          [
            TextCellValue('000000000'),
            TextCellValue('Missing Item'),
            IntCellValue(1),
            DoubleCellValue(5.0),
          ],
        ]);

        Uint8List? savedTemplateBytes;

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: BkTheme.light(arabic: false),
            home: CreatePurchaseInvoicePage(
              itemsService: itemsService,
              warehouseRepository: warehouseRepo,
              createUseCase: CreatePurchaseInvoiceUseCase(
                repository: purchaseRepo,
                itemsService: itemsService,
              ),
              unitRepository: unitRepo,
              excelFilePicker: () async => PurchaseExcelPickedFile(
                name: 'supplier_order.xlsx',
                bytes: sampleExcelBytes,
              ),
              excelTemplateSaver: (bytes, fileName) async {
                savedTemplateBytes = bytes;
                return 'C:/temp/$fileName';
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Test template download button
        await tester.tap(
          find.byKey(const ValueKey('purchase_download_excel_template_btn')),
        );
        await tester.pumpAndSettle();
        expect(savedTemplateBytes, isNotNull);
        expect(savedTemplateBytes, isNotEmpty);

        // Test Excel import flow -> opens preview dialog
        await tester.tap(
          find.byKey(const ValueKey('purchase_import_excel_btn')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PurchaseExcelImportDialog), findsOneWidget);
        expect(find.text('supplier_order.xlsx'), findsOneWidget);
        expect(find.text('Missing Item'), findsOneWidget);

        // Confirm import of the 1 matched row
        await tester.tap(
          find.byKey(const ValueKey('confirm_excel_import_btn')),
        );
        await tester.pumpAndSettle();

        // Dialog closed and item is now in the invoice grid with subtotal 45.00
        expect(find.byType(PurchaseExcelImportDialog), findsNothing);
        expect(find.text('سكر أبيض 1 كجم'), findsOneWidget);
        expect(find.textContaining('45.00'), findsWidgets);
      },
    );
  });
}
