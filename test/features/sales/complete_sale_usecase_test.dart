import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/repositories/items_repository.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/cart_item_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/repositories/sales_repository.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/sale_usecases.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeItemsRepository implements ItemsRepository {
  final Map<int, ItemEntity> _store;

  _FakeItemsRepository(List<ItemEntity> initial)
    : _store = {
        for (final item in initial)
          if (item.id != null) item.id!: item,
      };

  @override
  Future<List<ItemEntity>> getAllItems() async => _store.values.toList();

  @override
  Future<ItemEntity?> getItemById(int id) async => _store[id];

  @override
  Future<ItemEntity?> saveItem(ItemEntity item) async {
    final id = item.id ?? (_store.length + 1);
    final saved = item.copyWith(id: id);
    _store[id] = saved;
    return saved;
  }

  @override
  Future<bool> updateItem(ItemEntity item) async {
    if (item.id == null || !_store.containsKey(item.id)) return false;
    _store[item.id!] = item;
    return true;
  }

  @override
  Future<bool> deleteItem(int id) async => _store.remove(id) != null;
}

class _FakeSalesRepository implements SalesRepository {
  final List<SaleEntity> sales = [];
  bool shouldFailSave = false;

  @override
  Future<List<SaleEntity>> getAllSales() async => List.unmodifiable(sales);

  @override
  Future<SaleEntity?> getSaleById(int id) async {
    for (final s in sales) {
      if (s.id == id) return s;
    }
    return null;
  }

  @override
  Future<SaleEntity?> saveSale(SaleEntity sale) async {
    if (shouldFailSave) return null;
    final saved = sale.copyWith(id: sales.length + 1);
    sales.insert(0, saved);
    return saved;
  }
}

void main() {
  group('CompleteSaleUseCase', () {
    late _FakeItemsRepository itemsRepo;
    late _FakeSalesRepository salesRepo;
    late CompleteSaleUseCase useCase;

    setUp(() {
      itemsRepo = _FakeItemsRepository([
        ItemEntity(
          id: 1,
          name: 'USB-C Cable',
          sellPrice: 10.0,
          quantity: 5,
          barcodes: const ['123456'],
        ),
        ItemEntity(id: 2, name: 'Power Bank', sellPrice: 25.0, quantity: 2),
      ]);
      salesRepo = _FakeSalesRepository();
      useCase = CompleteSaleUseCase(
        salesRepository: salesRepo,
        itemsService: ItemsService(repository: itemsRepo),
      );
    });

    test(
      'deducts stock, persists sale, and generates sequential receipt numbers',
      () async {
        final item1 = (await itemsRepo.getItemById(1))!;
        final fixedTime = DateTime(2026, 12, 4, 14, 30);

        final firstResult = await useCase(
          CompleteSaleParams(
            cartItems: [CartItemEntity(item: item1, quantity: 2)],
            isTaxEnabled: true,
            taxRate: 15.0,
            amountReceived: 25.0,
            currencyCode: 'JOD',
            cashierName: 'Ahmad',
            customerName: 'Layla',
            timestamp: fixedTime,
          ),
        );

        expect(firstResult.isSuccess, isTrue);
        expect(firstResult.sale!.receiptNumber, 'INV-20261204-0001');
        expect(firstResult.sale!.subtotal, 20.0);
        expect(firstResult.sale!.taxAmount, 3.0);
        expect(firstResult.sale!.total, 23.0);
        expect(firstResult.sale!.changeDue, 2.0);
        expect((await itemsRepo.getItemById(1))!.quantity, 3);

        final refreshedItem1 = (await itemsRepo.getItemById(1))!;
        final secondResult = await useCase(
          CompleteSaleParams(
            cartItems: [CartItemEntity(item: refreshedItem1, quantity: 1)],
            isTaxEnabled: false,
            amountReceived: 10.0,
            timestamp: fixedTime,
          ),
        );

        expect(secondResult.isSuccess, isTrue);
        expect(secondResult.sale!.receiptNumber, 'INV-20261204-0002');
        expect((await itemsRepo.getItemById(1))!.quantity, 2);
        expect(salesRepo.sales.length, 2);
      },
    );

    test(
      'blocks sale when requested quantity exceeds available stock',
      () async {
        final item2 = (await itemsRepo.getItemById(2))!;
        final result = await useCase(
          CompleteSaleParams(
            cartItems: [CartItemEntity(item: item2, quantity: 3)],
            isTaxEnabled: false,
            amountReceived: 100.0,
          ),
        );

        expect(result.isSuccess, isFalse);
        expect(result.failureCode, SaleFailureCode.insufficientStock);
        expect(result.availableStock, 2);
        expect((await itemsRepo.getItemById(2))!.quantity, 2);
        expect(salesRepo.sales, isEmpty);
      },
    );

    test('blocks sale when cash received is less than total', () async {
      final item1 = (await itemsRepo.getItemById(1))!;
      final result = await useCase(
        CompleteSaleParams(
          cartItems: [CartItemEntity(item: item1, quantity: 2)],
          isTaxEnabled: false,
          amountReceived: 15.0,
        ),
      );

      expect(result.isSuccess, isFalse);
      expect(result.failureCode, SaleFailureCode.insufficientPayment);
      expect((await itemsRepo.getItemById(1))!.quantity, 5);
    });

    test('rolls back stock deduction if persisting sale fails', () async {
      salesRepo.shouldFailSave = true;
      final item1 = (await itemsRepo.getItemById(1))!;

      final result = await useCase(
        CompleteSaleParams(
          cartItems: [CartItemEntity(item: item1, quantity: 2)],
          isTaxEnabled: false,
          amountReceived: 20.0,
        ),
      );

      expect(result.isSuccess, isFalse);
      expect(result.failureCode, SaleFailureCode.saveFailed);
      expect((await itemsRepo.getItemById(1))!.quantity, 5);
    });
  });
}
