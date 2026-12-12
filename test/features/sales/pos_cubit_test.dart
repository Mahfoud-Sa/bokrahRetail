import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/repositories/items_repository.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/repositories/sales_repository.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/sale_usecases.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/cubits/pos_cubit.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/cubits/pos_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryItemsRepo implements ItemsRepository {
  final Map<int, ItemEntity> _items;
  _InMemoryItemsRepo(List<ItemEntity> initial)
    : _items = {for (final i in initial) i.id!: i};

  @override
  Future<List<ItemEntity>> getAllItems() async => _items.values.toList();

  @override
  Future<ItemEntity?> getItemById(int id) async => _items[id];

  @override
  Future<ItemEntity?> saveItem(ItemEntity item) async {
    final saved = item.copyWith(id: item.id ?? _items.length + 1);
    _items[saved.id!] = saved;
    return saved;
  }

  @override
  Future<bool> updateItem(ItemEntity item) async {
    if (item.id == null || !_items.containsKey(item.id)) return false;
    _items[item.id!] = item;
    return true;
  }

  @override
  Future<bool> deleteItem(int id) async => _items.remove(id) != null;
}

class _InMemorySalesRepo implements SalesRepository {
  final List<SaleEntity> _sales = [];

  @override
  Future<List<SaleEntity>> getAllSales() async => List.unmodifiable(_sales);

  @override
  Future<SaleEntity?> getSaleById(int id) async => null;

  @override
  Future<SaleEntity?> saveSale(SaleEntity sale) async {
    final saved = sale.copyWith(id: _sales.length + 1);
    _sales.insert(0, saved);
    return saved;
  }
}

void main() {
  group('PosCubit', () {
    late PosCubit cubit;
    late _InMemoryItemsRepo itemsRepo;
    late _InMemorySalesRepo salesRepo;

    setUp(() {
      itemsRepo = _InMemoryItemsRepo([
        ItemEntity(
          id: 1,
          name: 'Wireless Mouse',
          sellPrice: 15.0,
          quantity: 2,
          barcodes: const ['MOUSE-001'],
        ),
        ItemEntity(
          id: 2,
          name: 'Empty Stock Item',
          sellPrice: 8.0,
          quantity: 0,
        ),
      ]);
      salesRepo = _InMemorySalesRepo();
      final itemsService = ItemsService(repository: itemsRepo);
      cubit = PosCubit(
        itemsService: itemsService,
        completeSaleUseCase: CompleteSaleUseCase(
          salesRepository: salesRepo,
          itemsService: itemsService,
        ),
      );
    });

    tearDown(() => cubit.close());

    test('enforces stock limits and supports barcode lookup', () async {
      await cubit.loadCatalog();
      final loaded = cubit.state as PosLoaded;
      final mouse = loaded.catalogItems.firstWhere((i) => i.id == 1);
      final emptyItem = loaded.catalogItems.firstWhere((i) => i.id == 2);

      expect(cubit.addItemToCart(emptyItem), PosCartFeedback.outOfStock);
      expect(cubit.addItemToCart(mouse), PosCartFeedback.added);
      expect(cubit.addByBarcode('MOUSE-001'), PosCartFeedback.added);
      expect(cubit.addItemToCart(mouse), PosCartFeedback.stockLimitReached);
      expect(cubit.addByBarcode('UNKNOWN'), PosCartFeedback.barcodeNotFound);

      final updated = cubit.state as PosLoaded;
      expect(updated.quantityInCart(1), 2);
      expect(updated.totals.taxRate, 0.0);
      expect(updated.totals.taxAmount, 0.0);
      expect(updated.totals.total, 30.0);
    });

    test(
      'clears cart and refreshes stock after completing cash sale without tax',
      () async {
        await cubit.loadCatalog();
        expect(cubit.addByBarcode('MOUSE-001'), PosCartFeedback.added);

        final result = await cubit.completeCashSale(amountReceived: 20.0);
        expect(result.isSuccess, isTrue);
        expect(result.sale!.taxRate, 0.0);
        expect(result.sale!.taxAmount, 0.0);
        expect(result.sale!.total, 15.0);

        final postSale = cubit.state as PosLoaded;
        expect(postSale.cartItems, isEmpty);
        expect(postSale.catalogItems.firstWhere((i) => i.id == 1).quantity, 1);
      },
    );
  });
}
