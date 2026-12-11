import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/repositories/items_repository.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/repositories/purchase_invoices_repository.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/cubits/purchase_invoices_cubit.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/pages/create_purchase_invoice_page.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/pages/purchase_invoices_page.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/repositories/suppliers_repository.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/measurement_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/repositories/unit_repository.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/repositories/warehouse_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestItemsRepo implements ItemsRepository {
  final Map<int, ItemEntity> _items;
  _TestItemsRepo(List<ItemEntity> initial)
    : _items = {for (final i in initial) i.id!: i};

  @override
  Future<List<ItemEntity>> getAllItems() async => _items.values.toList();

  @override
  Future<ItemEntity?> getItemById(int id) async => _items[id];

  @override
  Future<ItemEntity?> saveItem(ItemEntity item) async => item;

  @override
  Future<bool> updateItem(ItemEntity item) async {
    _items[item.id!] = item;
    return true;
  }

  @override
  Future<bool> deleteItem(int id) async => _items.remove(id) != null;
}

class _TestWarehouseRepo implements WarehouseRepository {
  final List<WarehouseEntity> _warehouses;
  _TestWarehouseRepo(this._warehouses);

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

class _TestPurchaseRepo implements PurchaseInvoicesRepository {
  final List<PurchaseInvoiceEntity> invoices = [];

  @override
  Future<List<PurchaseInvoiceEntity>> getAllPurchaseInvoices() async =>
      List.unmodifiable(invoices);

  @override
  Future<PurchaseInvoiceEntity?> getPurchaseInvoiceById(int id) async => null;

  @override
  Future<PurchaseInvoiceEntity?> savePurchaseInvoice(
    PurchaseInvoiceEntity invoice,
  ) async {
    final saved = invoice.copyWith(id: invoices.length + 1);
    invoices.insert(0, saved);
    return saved;
  }
}

class _TestUnitRepo implements UnitRepository {
  final List<UnitEntity> _units;
  _TestUnitRepo(this._units);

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
  Future<List<UnitEntity>> getSystemUnits() async =>
      _units.where((u) => u.isSystemUnit).toList();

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

class _TestSuppliersRepo implements SuppliersRepository {
  final List<SupplierEntity> _suppliers;
  int _nextId = 100;

  _TestSuppliersRepo([List<SupplierEntity>? initial])
    : _suppliers = List<SupplierEntity>.from(initial ?? const []);

  @override
  Future<List<SupplierEntity>> getAllSuppliers() async =>
      List.unmodifiable(_suppliers);

  @override
  Future<SupplierEntity?> getSupplierById(int id) async =>
      _suppliers.where((s) => s.id == id).firstOrNull;

  @override
  Future<SupplierEntity?> saveSupplier(SupplierEntity supplier) async {
    final saved = supplier.copyWith(id: supplier.id ?? _nextId++);
    _suppliers.insert(0, saved);
    return saved;
  }

  @override
  Future<bool> updateSupplier(SupplierEntity supplier) async => true;

  @override
  Future<bool> deleteSupplier(int id) async => true;
}

class _FakeAdminAuthCubit extends Cubit<AuthState> implements AuthCubit {
  _FakeAdminAuthCubit()
    : super(
        AuthState.initial().copyWith(
          status: AuthStatus.authenticated,
          roles: const ['Admin'],
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Widget _buildHarness({
  required ItemsService itemsService,
  required WarehouseRepository warehouseRepo,
  required CreatePurchaseInvoiceUseCase createUseCase,
  UnitRepository? unitRepo,
  SuppliersRepository? suppliersRepo,
  bool includeAdminAuth = false,
  Locale locale = const Locale('en'),
}) {
  final isArabic = locale.languageCode == 'ar';
  final app = MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: BkTheme.light(
      arabic: isArabic,
    ).copyWith(splashFactory: InkRipple.splashFactory),
    home: CreatePurchaseInvoicePage(
      itemsService: itemsService,
      warehouseRepository: warehouseRepo,
      createUseCase: createUseCase,
      unitRepository: unitRepo,
      suppliersRepository: suppliersRepo,
    ),
  );
  if (!includeAdminAuth) return app;
  return BlocProvider<AuthCubit>.value(
    value: _FakeAdminAuthCubit(),
    child: app,
  );
}

Future<void> _pickSupplier(WidgetTester tester, String supplierName) async {
  await tester.tap(find.byKey(const ValueKey('supplier_selector_field')));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(const ValueKey('supplier_picker_search_field')),
    supplierName,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, supplierName));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'keyboard-first inline flow: autocomplete -> Qty -> Enter commits & spawns next row -> Ctrl+S saves',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final itemsRepo = _TestItemsRepo([
        ItemEntity(
          id: 1,
          name: 'Gaming Headset',
          purchasePrice: 12.0,
          sellPrice: 20.0,
          quantity: 3,
        ),
      ]);
      final warehouseRepo = _TestWarehouseRepo([
        WarehouseEntity(
          id: 7,
          name: 'Main Store Warehouse',
          isDefault: true,
          isActive: true,
          createdAt: DateTime(2026, 1, 1),
        ),
      ]);
      final purchaseRepo = _TestPurchaseRepo();
      final suppliersRepo = _TestSuppliersRepo([
        SupplierEntity(
          id: 42,
          arabicName: 'شركة التقنية للجملة',
          englishName: 'Tech Wholesale Co.',
          phone: '777111222',
          code: 'SUP-01',
        ),
      ]);
      final itemsService = ItemsService(repository: itemsRepo);
      final createUseCase = CreatePurchaseInvoiceUseCase(
        repository: purchaseRepo,
        itemsService: itemsService,
      );

      await tester.pumpWidget(
        _buildHarness(
          itemsService: itemsService,
          warehouseRepo: warehouseRepo,
          createUseCase: createUseCase,
          suppliersRepo: suppliersRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Select supplier from Suppliers directory
      await _pickSupplier(tester, 'Tech Wholesale Co.');

      // Focus row 1 Item Name and type search query
      final itemField = find
          .widgetWithText(TextField, 'Search item or scan barcode...')
          .first;
      await tester.tap(itemField);
      await tester.enterText(itemField, 'Gaming');
      await tester.pumpAndSettle();

      // Inline autocomplete shows item with stock and default purchase price
      expect(find.text('Gaming Headset'), findsOneWidget);
      expect(find.textContaining('Stock: 3'), findsOneWidget);

      // Press Enter to select item -> auto-fills Qty=1 & price=12.00, moves focus to Qty
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      // Verify Qty is 1 and focused, then enter 5
      final qtyFields = find.byWidgetPredicate(
        (w) => w is TextField && w.key.toString().contains('qty_'),
      );
      expect(qtyFields, findsOneWidget);
      await tester.enterText(qtyFields.first, '5');
      await tester.pump();

      // Press Enter on Qty -> commits row 1 and spawns empty row 2
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      // Now 2 rows exist (row 1 filled, row 2 empty trailing row)
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      // Save with Ctrl+S (trailing empty row 2 must be ignored)
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();

      expect(purchaseRepo.invoices.length, 1);
      expect(purchaseRepo.invoices.first.supplierId, 42);
      expect(purchaseRepo.invoices.first.supplierName, 'Tech Wholesale Co.');
      expect(purchaseRepo.invoices.first.supplierPhone, '777111222');
      expect(purchaseRepo.invoices.first.items.length, 1);
      final updated = (await itemsRepo.getItemById(1))!;
      expect(updated.quantity, 8); // 3 existing + 5 purchased
      expect(updated.purchasePrice, 12.0);
      expect(updated.warehouseId, 7);
    },
  );

  testWidgets(
    'unit cell shows only attached item units with conversion factor, updates price proportionally via arrow keys, and stores snapshot',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final itemsRepo = _TestItemsRepo([
        ItemEntity(
          id: 1,
          name: 'Rice Bag',
          purchasePrice: 2.0,
          sellPrice: 3.0,
          quantity: 10,
        ),
      ]);
      final warehouseRepo = _TestWarehouseRepo([
        WarehouseEntity(
          id: 7,
          name: 'Main Store Warehouse',
          isDefault: true,
          isActive: true,
          createdAt: DateTime(2026, 1, 1),
        ),
      ]);
      final unitRepo = _TestUnitRepo(const [
        // Unrelated system unit that must NOT appear for this item
        UnitEntity(
          id: 99,
          name: 'Liter',
          symbol: 'L',
          measurementId: 3,
          factor: 1.0,
          itemId: 0,
        ),
        // Item 1 attached units
        UnitEntity(
          id: 10,
          name: 'Kilogram',
          symbol: 'kg',
          measurementId: 2,
          factor: 1.0,
          itemId: 1,
          isItemBaseUnit: true,
        ),
        UnitEntity(
          id: 11,
          name: 'Sack',
          symbol: 'sack',
          measurementId: 1,
          factor: 25.0,
          itemId: 1,
          isItemBaseUnit: false,
        ),
      ]);
      final purchaseRepo = _TestPurchaseRepo();
      final suppliersRepo = _TestSuppliersRepo([
        SupplierEntity(
          id: 55,
          arabicName: 'مورد الحبوب',
          englishName: 'Grain Supplier',
        ),
      ]);
      final itemsService = ItemsService(repository: itemsRepo);
      final createUseCase = CreatePurchaseInvoiceUseCase(
        repository: purchaseRepo,
        itemsService: itemsService,
      );

      await tester.pumpWidget(
        _buildHarness(
          itemsService: itemsService,
          warehouseRepo: warehouseRepo,
          createUseCase: createUseCase,
          unitRepo: unitRepo,
          suppliersRepo: suppliersRepo,
        ),
      );
      await tester.pumpAndSettle();

      await _pickSupplier(tester, 'Grain Supplier');

      // Select Rice Bag via autocomplete + Enter
      final itemField = find
          .widgetWithText(TextField, 'Search item or scan barcode...')
          .first;
      await tester.tap(itemField);
      await tester.enterText(itemField, 'Rice');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      // Default attached unit displays name + factor: Kilogram (1)
      expect(find.text('Kilogram (1)'), findsOneWidget);
      expect(find.text('Liter (1)'), findsNothing);

      // Enter Qty = 2, then Tab to Unit field
      final qtyField = find.byWidgetPredicate(
        (w) => w is TextField && w.key.toString().contains('qty_'),
      );
      await tester.enterText(qtyField.first, '2');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();

      // ArrowDown switches unit to Sack (25) and scales price from 2.00 -> 50.00
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();

      expect(find.text('Sack (25)'), findsOneWidget);
      expect(find.text('= 50 Kilogram (kg)'), findsOneWidget);
      expect(find.text('100.00'), findsOneWidget);

      // Save via button
      await tester.tap(find.text('Save Purchase Invoice'));
      await tester.pumpAndSettle();

      expect(purchaseRepo.invoices.length, 1);
      final line = purchaseRepo.invoices.first.items.first;
      expect(line.unitSnapshot?.unitId, 11);
      expect(line.unitSnapshot?.enteredQuantity, 2.0);
      expect(line.unitSnapshot?.appliedConversionFactor, 25.0);
      expect(line.unitSnapshot?.baseQuantity, 50.0);
      expect(line.unitCost, 50.0);

      final updated = (await itemsRepo.getItemById(1))!;
      expect(updated.quantity, 60); // 10 existing + 50 kg
      expect(updated.purchasePrice, 2.0); // 50.0 / 25
    },
  );

  testWidgets(
    'supports Arabic RTL layout, Ctrl+Backspace row deletion, and prevents saving with zero valid rows',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final itemsRepo = _TestItemsRepo([
        ItemEntity(
          id: 1,
          name: 'شاي أحمر',
          barcodes: const ['628100001'],
          purchasePrice: 10.0,
          sellPrice: 15.0,
          quantity: 5,
        ),
      ]);
      final warehouseRepo = _TestWarehouseRepo([
        WarehouseEntity(
          id: 1,
          name: 'المستودع الرئيسي',
          isDefault: true,
          isActive: true,
          createdAt: DateTime(2026, 1, 1),
        ),
      ]);
      final purchaseRepo = _TestPurchaseRepo();
      final suppliersRepo = _TestSuppliersRepo([
        SupplierEntity(
          id: 77,
          arabicName: 'مؤسسة النور',
          englishName: 'Al-Noor Trading',
        ),
      ]);
      final itemsService = ItemsService(repository: itemsRepo);
      final createUseCase = CreatePurchaseInvoiceUseCase(
        repository: purchaseRepo,
        itemsService: itemsService,
      );

      await tester.pumpWidget(
        _buildHarness(
          itemsService: itemsService,
          warehouseRepo: warehouseRepo,
          createUseCase: createUseCase,
          suppliersRepo: suppliersRepo,
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Arabic column headers & sticky footer
      expect(find.text('اسم الصنف'), findsOneWidget);
      expect(find.text('الكمية'), findsOneWidget);
      expect(find.text('الوحدة'), findsOneWidget);
      expect(find.text('سعر الشراء'), findsOneWidget);
      expect(find.text('الإجمالي'), findsWidgets);

      // Select supplier and attempt saving with zero valid rows -> blocked
      await _pickSupplier(tester, 'مؤسسة النور');
      await tester.tap(find.text('حفظ فاتورة الشراء'));
      await tester.pumpAndSettle();
      expect(purchaseRepo.invoices, isEmpty);

      // Scan exact barcode in row 1 -> auto-selects item
      final itemField = find
          .widgetWithText(TextField, 'ابحث باسم الصنف أو امسح الباركود...')
          .first;
      await tester.tap(itemField);
      await tester.enterText(itemField, '628100001');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('شاي أحمر'), findsOneWidget);

      // Ctrl+Backspace deletes the active row and leaves a clean empty row
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.text('شاي أحمر'), findsNothing);
    },
  );

  testWidgets(
    'scanner button uses desktop USB/keyboard fallback dialog on Windows without MissingPluginException',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final itemsRepo = _TestItemsRepo([
        ItemEntity(
          id: 1,
          name: 'USB Scanner Item',
          barcodes: const ['999888777'],
          purchasePrice: 15.0,
          sellPrice: 25.0,
          quantity: 4,
        ),
      ]);
      final warehouseRepo = _TestWarehouseRepo([
        WarehouseEntity(
          id: 1,
          name: 'Main Warehouse',
          isDefault: true,
          isActive: true,
          createdAt: DateTime(2026, 1, 1),
        ),
      ]);
      final purchaseRepo = _TestPurchaseRepo();
      final itemsService = ItemsService(repository: itemsRepo);
      final createUseCase = CreatePurchaseInvoiceUseCase(
        repository: purchaseRepo,
        itemsService: itemsService,
      );

      await tester.pumpWidget(
        _buildHarness(
          itemsService: itemsService,
          warehouseRepo: warehouseRepo,
          createUseCase: createUseCase,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.qr_code_scanner_rounded).first);
      await tester.pumpAndSettle();

      expect(find.text('Scan Barcode'), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        '999888777',
      );
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(find.text('USB Scanner Item'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  test('InvoiceGridRow formats factors and scales prices proportionally', () {
    const baseUnit = UnitEntity(
      id: 1,
      name: 'قطعة',
      symbol: 'pcs',
      factor: 1.0,
      itemId: 5,
      isItemBaseUnit: true,
    );
    const cartonUnit = UnitEntity(
      id: 2,
      name: 'كرتون',
      symbol: 'ctn',
      factor: 24.0,
      itemId: 5,
      isItemBaseUnit: false,
    );

    expect(InvoiceGridRow.formatUnitWithFactor(baseUnit), 'قطعة (1)');
    expect(InvoiceGridRow.formatUnitWithFactor(cartonUnit), 'كرتون (24)');

    final row = InvoiceGridRow();
    addTearDown(row.dispose);

    row.selectItem(ItemEntity(id: 5, name: 'Water', purchasePrice: 2.5), const [
      baseUnit,
      cartonUnit,
    ]);
    expect(row.selectedUnit, baseUnit);
    expect(row.quantity, 1);
    expect(row.unitPrice, 2.5);

    row.selectUnit(cartonUnit);
    expect(row.selectedUnit, cartonUnit);
    expect(row.unitPrice, 60.0);

    final snapshot = row.createUnitSnapshot()!;
    expect(snapshot.unitId, 2);
    expect(snapshot.appliedConversionFactor, 24.0);
    expect(snapshot.baseQuantity, 24.0);
  });

  testWidgets(
    'requires selecting a supplier and supports quick-adding a new supplier from picker',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final itemsRepo = _TestItemsRepo([
        ItemEntity(
          id: 1,
          name: 'Coffee Beans',
          purchasePrice: 10.0,
          sellPrice: 15.0,
          quantity: 2,
        ),
      ]);
      final warehouseRepo = _TestWarehouseRepo([
        WarehouseEntity(
          id: 1,
          name: 'Main Warehouse',
          isDefault: true,
          isActive: true,
          createdAt: DateTime(2026, 1, 1),
        ),
      ]);
      final suppliersRepo = _TestSuppliersRepo();
      final purchaseRepo = _TestPurchaseRepo();
      final itemsService = ItemsService(repository: itemsRepo);
      final createUseCase = CreatePurchaseInvoiceUseCase(
        repository: purchaseRepo,
        itemsService: itemsService,
      );

      await tester.pumpWidget(
        _buildHarness(
          itemsService: itemsService,
          warehouseRepo: warehouseRepo,
          createUseCase: createUseCase,
          suppliersRepo: suppliersRepo,
          includeAdminAuth: true,
        ),
      );
      await tester.pumpAndSettle();

      // Attempt save without supplier -> blocked with validation error
      await tester.tap(find.text('Save Purchase Invoice'));
      await tester.pumpAndSettle();
      expect(find.text('Please select a supplier'), findsOneWidget);
      expect(purchaseRepo.invoices, isEmpty);

      // Open picker -> shows empty message + Add Supplier button
      await tester.tap(find.byKey(const ValueKey('supplier_selector_field')));
      await tester.pumpAndSettle();
      expect(find.text('No active suppliers in directory'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('picker_add_supplier_btn')));
      await tester.pumpAndSettle();

      // Fill AddEditSupplierDialog and save
      await tester.enterText(
        find.widgetWithText(TextFormField, 'English Name'),
        'Fresh Roasters Ltd',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      // Newly created supplier is automatically selected on the invoice
      expect(find.text('Fresh Roasters Ltd'), findsOneWidget);
      expect((await suppliersRepo.getAllSuppliers()).length, 1);
    },
  );

  testWidgets(
    'PurchaseInvoicesPage filters invoices by selected supplier from directory',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final suppliersRepo = _TestSuppliersRepo([
        SupplierEntity(
          id: 10,
          arabicName: 'مورد ألف',
          englishName: 'Alpha Supply',
        ),
        SupplierEntity(
          id: 20,
          arabicName: 'مورد باء',
          englishName: 'Beta Supply',
        ),
      ]);
      final purchaseRepo = _TestPurchaseRepo();
      await purchaseRepo.savePurchaseInvoice(
        PurchaseInvoiceEntity(
          invoiceNumber: 'PUR-001',
          supplierId: 10,
          supplierName: 'Alpha Supply',
          warehouseId: 1,
          warehouseName: 'Main',
          items: const [
            PurchaseInvoiceLineEntity(
              itemId: 1,
              itemName: 'Item A',
              quantity: 2,
              unitCost: 10,
            ),
          ],
          subtotal: 20,
          discount: 0,
          taxRate: 0,
          taxAmount: 0,
          total: 20,
          paymentStatus: PurchasePaymentStatus.paid,
          currencyCode: 'YER',
          createdAt: DateTime(2026, 1, 1),
        ),
      );
      await purchaseRepo.savePurchaseInvoice(
        PurchaseInvoiceEntity(
          invoiceNumber: 'PUR-002',
          supplierId: 20,
          supplierName: 'Beta Supply',
          warehouseId: 1,
          warehouseName: 'Main',
          items: const [
            PurchaseInvoiceLineEntity(
              itemId: 2,
              itemName: 'Item B',
              quantity: 1,
              unitCost: 30,
            ),
          ],
          subtotal: 30,
          discount: 0,
          taxRate: 0,
          taxAmount: 0,
          total: 30,
          paymentStatus: PurchasePaymentStatus.unpaid,
          currencyCode: 'YER',
          createdAt: DateTime(2026, 1, 2),
        ),
      );

      final itemsService = ItemsService(repository: _TestItemsRepo(const []));
      final cubit = PurchaseInvoicesCubit(
        getAllPurchaseInvoices: GetAllPurchaseInvoicesUseCase(purchaseRepo),
        createPurchaseInvoice: CreatePurchaseInvoiceUseCase(
          repository: purchaseRepo,
          itemsService: itemsService,
        ),
      )..loadInvoices();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: BkTheme.light(arabic: false),
          home: PurchaseInvoicesPage(
            cubit: cubit,
            suppliersRepository: suppliersRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Both invoices visible initially
      expect(find.text('PUR-001'), findsOneWidget);
      expect(find.text('PUR-002'), findsOneWidget);

      // Filter by Alpha Supply
      await tester.tap(
        find.byKey(const ValueKey('purchase_supplier_filter_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alpha Supply').last);
      await tester.pumpAndSettle();

      expect(find.text('PUR-001'), findsOneWidget);
      expect(find.text('PUR-002'), findsNothing);

      // Reset to All Suppliers
      await tester.tap(
        find.byKey(const ValueKey('purchase_supplier_filter_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('All Suppliers').last);
      await tester.pumpAndSettle();

      expect(find.text('PUR-001'), findsOneWidget);
      expect(find.text('PUR-002'), findsOneWidget);
    },
  );
}
