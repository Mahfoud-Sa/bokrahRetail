import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/repositories/items_repository.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/repositories/purchase_invoices_repository.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/pages/create_purchase_invoice_page.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/repositories/warehouse_repository.dart';
import 'package:flutter/material.dart';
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

void main() {
  testWidgets(
    'creates purchase invoice and increments item stock & prices in target warehouse',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final itemsRepo = _TestItemsRepo([
        ItemEntity(
          id: 1,
          name: 'Gaming Headset',
          purchasePrice: 0.0,
          sellPrice: 0.0,
          quantity: 0,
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
      final itemsService = ItemsService(repository: itemsRepo);
      final createUseCase = CreatePurchaseInvoiceUseCase(
        repository: purchaseRepo,
        itemsService: itemsService,
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: BkTheme.light(
            arabic: false,
          ).copyWith(splashFactory: InkRipple.splashFactory),
          home: CreatePurchaseInvoicePage(
            itemsService: itemsService,
            warehouseRepository: warehouseRepo,
            createUseCase: createUseCase,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Fill supplier name
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Supplier Name'),
        'Tech Wholesale Co.',
      );

      // Add catalog item
      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gaming Headset'));
      await tester.pumpAndSettle();

      // Fill Qty, Unit Cost, Sell Price
      await tester.enterText(find.widgetWithText(TextField, 'Qty'), '5');
      await tester.enterText(
        find.widgetWithText(TextField, 'Unit Cost'),
        '12.00',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Sell Price (Optional)'),
        '20.00',
      );
      await tester.pump();

      // Save purchase invoice
      final saveBtn = find.text('Save Purchase Invoice');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(purchaseRepo.invoices.length, 1);
      final updated = (await itemsRepo.getItemById(1))!;
      expect(updated.quantity, 5);
      expect(updated.purchasePrice, 12.0);
      expect(updated.sellPrice, 20.0);
      expect(updated.warehouseId, 7);
    },
  );
}
