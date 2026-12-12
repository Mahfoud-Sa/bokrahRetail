import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/repositories/items_repository.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/repositories/sales_repository.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/sale_usecases.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/cubits/pos_cubit.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/pages/pos_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _WidgetTestItemsRepo implements ItemsRepository {
  final Map<int, ItemEntity> _items;
  _WidgetTestItemsRepo(List<ItemEntity> initial)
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

class _WidgetTestSalesRepo implements SalesRepository {
  final List<SaleEntity> sales = [];

  @override
  Future<List<SaleEntity>> getAllSales() async => List.unmodifiable(sales);

  @override
  Future<SaleEntity?> getSaleById(int id) async => null;

  @override
  Future<SaleEntity?> saveSale(SaleEntity sale) async {
    final saved = sale.copyWith(id: sales.length + 1);
    sales.insert(0, saved);
    return saved;
  }
}

void main() {
  testWidgets(
    'adds item to cart, completes cash checkout, and shows retail tax receipt',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final itemsRepo = _WidgetTestItemsRepo([
        ItemEntity(
          id: 1,
          name: 'Mechanical Keyboard',
          sellPrice: 40.0,
          quantity: 3,
        ),
      ]);
      final salesRepo = _WidgetTestSalesRepo();
      final itemsService = ItemsService(repository: itemsRepo);
      final cubit = PosCubit(
        itemsService: itemsService,
        completeSaleUseCase: CompleteSaleUseCase(
          salesRepository: salesRepo,
          itemsService: itemsService,
        ),
      );
      addTearDown(cubit.close);

      await cubit.loadCatalog(currencyCode: 'JOD');

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: BkTheme.light(
            arabic: false,
          ).copyWith(splashFactory: InkRipple.splashFactory),
          home: PosPage(cubit: cubit),
        ),
      );
      await tester.pump();

      expect(find.text('Mechanical Keyboard'), findsOneWidget);

      // Tap catalog tile to add 1 unit to cart
      await tester.tap(find.text('Mechanical Keyboard'));
      await tester.pump();

      expect(find.text('×1'), findsOneWidget);
      expect(find.textContaining('VAT'), findsNothing);

      // Open Cash Checkout dialog
      await tester.tap(find.text('Checkout'));
      await tester.pumpAndSettle();

      expect(find.text('Cash Checkout'), findsOneWidget);

      // Confirm sale
      await tester.tap(find.text('Complete Sale'));
      await tester.pumpAndSettle();

      // Retail Tax Receipt should be shown and stock decremented
      expect(find.text('Retail Tax Receipt'), findsOneWidget);
      expect(salesRepo.sales.length, 1);
      expect(salesRepo.sales.first.taxAmount, 0.0);
      expect(salesRepo.sales.first.taxRate, 0.0);
      expect(salesRepo.sales.first.total, 40.0);
      expect((await itemsRepo.getItemById(1))!.quantity, 2);
    },
  );
}
