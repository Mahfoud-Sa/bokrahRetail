import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/repositories/items_repository.dart';
import 'package:bokrah_retailer/app/features/purchases/data/models/purchase_invoice_model.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/repositories/purchase_invoices_repository.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_conversion_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeItemsRepo implements ItemsRepository {
  final Map<int, ItemEntity> _items;
  _FakeItemsRepo(List<ItemEntity> initial)
    : _items = {for (final i in initial) i.id!: i};

  @override
  Future<List<ItemEntity>> getAllItems() async => _items.values.toList();

  @override
  Future<ItemEntity?> getItemById(int id) async => _items[id];

  @override
  Future<ItemEntity?> saveItem(ItemEntity item) async => item;

  @override
  Future<bool> updateItem(ItemEntity item) async {
    if (item.id == null || !_items.containsKey(item.id)) return false;
    _items[item.id!] = item;
    return true;
  }

  @override
  Future<bool> deleteItem(int id) async => _items.remove(id) != null;
}

class _FakePurchaseRepo implements PurchaseInvoicesRepository {
  final List<PurchaseInvoiceEntity> invoices = [];
  bool shouldFailSave = false;

  @override
  Future<List<PurchaseInvoiceEntity>> getAllPurchaseInvoices() async =>
      List.unmodifiable(invoices);

  @override
  Future<PurchaseInvoiceEntity?> getPurchaseInvoiceById(int id) async => null;

  @override
  Future<PurchaseInvoiceEntity?> savePurchaseInvoice(
    PurchaseInvoiceEntity invoice,
  ) async {
    if (shouldFailSave) return null;
    final saved = invoice.copyWith(id: invoices.length + 1);
    invoices.insert(0, saved);
    return saved;
  }
}

void main() {
  group('CreatePurchaseInvoiceUseCase', () {
    late _FakeItemsRepo itemsRepo;
    late _FakePurchaseRepo purchaseRepo;
    late CreatePurchaseInvoiceUseCase useCase;

    setUp(() {
      itemsRepo = _FakeItemsRepo([
        ItemEntity(
          id: 1,
          name: 'USB Hub',
          purchasePrice: 5.0,
          sellPrice: 10.0,
          quantity: 2,
        ),
        ItemEntity(
          id: 2,
          name: 'HDMI Cable',
          purchasePrice: 0.0,
          sellPrice: 0.0,
          quantity: 0,
        ),
      ]);
      purchaseRepo = _FakePurchaseRepo();
      useCase = CreatePurchaseInvoiceUseCase(
        repository: purchaseRepo,
        itemsService: ItemsService(repository: itemsRepo),
      );
    });

    test(
      'increments stock, updates purchase & optional sell prices, assigns warehouse, and numbers sequentially',
      () async {
        final fixedTime = DateTime(2026, 12, 4, 15, 0);

        final result = await useCase(
          CreatePurchaseInvoiceParams(
            supplierName: 'Al-Noor Electronics',
            warehouseId: 10,
            warehouseName: 'Main Warehouse',
            lines: const [
              PurchaseInvoiceLineEntity(
                itemId: 1,
                itemName: 'USB Hub',
                quantity: 5,
                unitCost: 6.5,
                // Keep existing sellPrice when null
              ),
              PurchaseInvoiceLineEntity(
                itemId: 2,
                itemName: 'HDMI Cable',
                quantity: 10,
                unitCost: 2.0,
                updatedSellPrice: 4.5,
              ),
            ],
            isTaxEnabled: true,
            taxRate: 15.0,
            timestamp: fixedTime,
          ),
        );

        expect(result.isSuccess, isTrue);
        expect(result.invoice!.invoiceNumber, 'PUR-20261204-0001');
        expect(result.invoice!.subtotal, 52.5);
        expect(result.invoice!.taxAmount, 7.88);
        expect(result.invoice!.total, 60.38);

        final updated1 = (await itemsRepo.getItemById(1))!;
        expect(updated1.quantity, 7);
        expect(updated1.purchasePrice, 6.5);
        expect(updated1.sellPrice, 10.0);
        expect(updated1.warehouseId, 10);

        final updated2 = (await itemsRepo.getItemById(2))!;
        expect(updated2.quantity, 10);
        expect(updated2.purchasePrice, 2.0);
        expect(updated2.sellPrice, 4.5);
        expect(updated2.warehouseId, 10);
      },
    );

    test('validates missing supplier and missing warehouse', () async {
      final noSupplier = await useCase(
        const CreatePurchaseInvoiceParams(
          supplierName: '  ',
          warehouseId: 10,
          warehouseName: 'Main',
          lines: [
            PurchaseInvoiceLineEntity(
              itemId: 1,
              itemName: 'USB Hub',
              quantity: 2,
              unitCost: 5.0,
            ),
          ],
        ),
      );
      expect(
        noSupplier.failureCode,
        PurchaseInvoiceFailureCode.missingSupplier,
      );

      final noWarehouse = await useCase(
        const CreatePurchaseInvoiceParams(
          supplierName: 'Supplier',
          warehouseId: null,
          warehouseName: '',
          lines: [
            PurchaseInvoiceLineEntity(
              itemId: 1,
              itemName: 'USB Hub',
              quantity: 2,
              unitCost: 5.0,
            ),
          ],
        ),
      );
      expect(
        noWarehouse.failureCode,
        PurchaseInvoiceFailureCode.missingWarehouse,
      );
    });

    test(
      'rolls back item stock and price updates if saving invoice fails',
      () async {
        purchaseRepo.shouldFailSave = true;

        final result = await useCase(
          const CreatePurchaseInvoiceParams(
            supplierName: 'Supplier',
            warehouseId: 10,
            warehouseName: 'Main',
            lines: [
              PurchaseInvoiceLineEntity(
                itemId: 1,
                itemName: 'USB Hub',
                quantity: 5,
                unitCost: 8.0,
                updatedSellPrice: 15.0,
              ),
            ],
          ),
        );

        expect(result.isSuccess, isFalse);
        expect(result.failureCode, PurchaseInvoiceFailureCode.saveFailed);

        final item1 = (await itemsRepo.getItemById(1))!;
        expect(item1.quantity, 2);
        expect(item1.purchasePrice, 5.0);
        expect(item1.sellPrice, 10.0);
        expect(item1.warehouseId, isNull);
      },
    );

    test(
      'converts purchased packaging units to base stock quantity, normalizes base unit cost, and persists snapshot',
      () async {
        const cartonSnapshot = UnitConversionSnapshot(
          unitId: 99,
          unitName: 'Carton',
          unitSymbol: 'ctn',
          enteredQuantity: 2.0,
          appliedConversionFactor: 12.0,
          baseQuantity: 24.0,
        );

        final result = await useCase(
          const CreatePurchaseInvoiceParams(
            supplierName: 'Al-Noor Wholesale',
            warehouseId: 10,
            warehouseName: 'Main Warehouse',
            lines: [
              PurchaseInvoiceLineEntity(
                itemId: 1,
                itemName: 'USB Hub',
                quantity: 2,
                unitCost: 120.0,
                unitSnapshot: cartonSnapshot,
              ),
            ],
            isTaxEnabled: false,
          ),
        );

        expect(result.isSuccess, isTrue);
        // Existing quantity (2) + 2 cartons * 12 = 26
        final updated1 = (await itemsRepo.getItemById(1))!;
        expect(updated1.quantity, 26);
        // 120.0 per carton / 12 = 10.0 per base unit
        expect(updated1.purchasePrice, 10.0);

        // Snapshot is locked and survives serialization round-trip
        final savedInvoice = result.invoice!;
        expect(savedInvoice.totalUnitsCount, 24);
        final roundTripped = PurchaseInvoiceModel.fromMap(
          PurchaseInvoiceModel.fromEntity(savedInvoice).toMap(),
        );
        expect(roundTripped.items.first.unitSnapshot, cartonSnapshot);
      },
    );
  });
}
