import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_statistics.dart';
import 'package:bokrah_retailer/app/features/warehouses/presentation/pages/warehouse_details_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeItemsService implements ItemsService {
  final List<ItemEntity> _items;

  _FakeItemsService(List<ItemEntity> items) : _items = List.of(items);

  @override
  Future<List<ItemEntity>> getAllItems() async => List.unmodifiable(_items);

  @override
  Future<bool> updateItem(ItemEntity item) async {
    final idx = _items.indexWhere((e) => e.id == item.id);
    if (idx == -1) return false;
    _items[idx] = item;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  final defaultWarehouse = WarehouseEntity(
    id: 1,
    name: 'Main Warehouse',
    code: 'WH-001',
    type: WarehouseType.main,
    managerName: 'Ahmed',
    address: 'Riyadh',
    isDefault: true,
    isActive: true,
    createdAt: DateTime(2026),
  );

  final branchWarehouse = WarehouseEntity(
    id: 2,
    name: 'Branch Store',
    code: 'WH-002',
    type: WarehouseType.branch,
    isDefault: false,
    isActive: true,
    createdAt: DateTime(2026),
  );

  final sampleItems = [
    ItemEntity(
      id: 10,
      name: 'USB-C Charger',
      brand: 'Anker',
      sellPrice: 100.0,
      purchasePrice: 60.0,
      quantity: 10,
      warehouseId: 1,
    ),
    ItemEntity(
      id: 11,
      name: 'Screen Protector',
      brand: 'Spigen',
      sellPrice: 30.0,
      purchasePrice: 10.0,
      quantity: 3, // low stock (<= 5)
      warehouseId: null, // unassigned -> belongs to default warehouse
    ),
    ItemEntity(
      id: 12,
      name: 'Power Bank',
      brand: 'Anker',
      sellPrice: 200.0,
      purchasePrice: 120.0,
      quantity: 0, // out of stock
      warehouseId: 1,
    ),
    ItemEntity(
      id: 13,
      name: 'Bluetooth Headset',
      brand: 'Sony',
      sellPrice: 350.0,
      purchasePrice: 250.0,
      quantity: 8,
      warehouseId: 2, // belongs to branch warehouse only
    ),
  ];

  group('WarehouseStatistics', () {
    test(
      'computes items, quantities, values, profit, and stock health for default warehouse',
      () {
        final stats = WarehouseStatistics.fromItems(
          warehouse: defaultWarehouse,
          allItems: sampleItems,
        );

        expect(stats.totalItemsCount, 3);
        expect(stats.totalQuantity, 13);
        expect(stats.totalRetailValue, 1090.0); // 10*100 + 3*30 + 0*200
        expect(stats.totalCostValue, 630.0); // 10*60 + 3*10 + 0*120
        expect(stats.estimatedProfit, 460.0);
        expect(stats.inStockCount, 1);
        expect(stats.lowStockCount, 1);
        expect(stats.outOfStockCount, 1);
      },
    );

    test(
      'attributes only explicitly assigned items to non-default warehouse',
      () {
        final stats = WarehouseStatistics.fromItems(
          warehouse: branchWarehouse,
          allItems: sampleItems,
        );

        expect(stats.totalItemsCount, 1);
        expect(stats.items.single.id, 13);
        expect(stats.totalQuantity, 8);
        expect(stats.totalRetailValue, 2800.0);
        expect(stats.inStockCount, 1);
        expect(stats.lowStockCount, 0);
        expect(stats.outOfStockCount, 0);
      },
    );

    test('filters items by stock status and query', () {
      final stats = WarehouseStatistics.fromItems(
        warehouse: defaultWarehouse,
        allItems: sampleItems,
      );

      expect(
        stats.filterItems(stockFilter: WarehouseStockFilter.lowStock).single.id,
        11,
      );
      expect(
        stats
            .filterItems(stockFilter: WarehouseStockFilter.outOfStock)
            .single
            .id,
        12,
      );
      expect(stats.filterItems(query: 'anker'), hasLength(2));
    });
  });

  group('WarehouseDetailsPage', () {
    testWidgets(
      'renders warehouse statistics, stock health, and filters items cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final fakeItemsService = _FakeItemsService(sampleItems);

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: BkTheme.light(
              arabic: false,
            ).copyWith(splashFactory: InkRipple.splashFactory),
            home: WarehouseDetailsPage(
              warehouse: defaultWarehouse,
              itemsService: fakeItemsService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Header & statistics
        expect(find.text('Main Warehouse'), findsOneWidget);
        expect(find.text('WH-001'), findsOneWidget);
        expect(find.text('Inventory Statistics'), findsOneWidget);
        expect(find.text('1090.00'), findsOneWidget);
        expect(find.text('630.00'), findsOneWidget);
        expect(find.text('Stock Health'), findsOneWidget);

        // Items in default warehouse (items 10, 11, 12 — NOT 13 from branch)
        expect(find.text('USB-C Charger'), findsOneWidget);
        expect(find.text('Screen Protector'), findsOneWidget);
        expect(find.text('Power Bank'), findsOneWidget);
        expect(find.text('Bluetooth Headset'), findsNothing);

        // Filter by Out of Stock
        await tester.tap(find.text('Out of Stock (1)'));
        await tester.pumpAndSettle();
        expect(find.text('Power Bank'), findsOneWidget);
        expect(find.text('USB-C Charger'), findsNothing);
      },
    );
  });
}
