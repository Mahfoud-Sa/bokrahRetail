import 'package:bokrah_retailer/app/features/home/dashboard_cubit.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calculates operational dashboard totals without implying profit', () {
    final dashboard = DashboardLoaded(
      period: DashboardPeriod.allTime,
      sales: [
        SaleEntity(
          receiptNumber: 'R-1',
          createdAt: DateTime(2026, 1, 1),
          items: const [
            SaleLineItemEntity(
              itemId: 1,
              itemName: 'Cable',
              unitPrice: 10,
              quantity: 2,
            ),
          ],
          subtotal: 20,
          total: 20,
          amountReceived: 20,
          changeDue: 0,
        ),
      ],
      purchases: [
        PurchaseInvoiceEntity(
          invoiceNumber: 'P-1',
          supplierName: 'Supplier',
          warehouseId: 1,
          warehouseName: 'Main',
          createdAt: DateTime(2026, 1, 2),
          items: const [],
          subtotal: 30,
          total: 30,
          currencyCode: 'USD',
        ),
      ],
      items: [
        ItemEntity(name: 'Cable', quantity: 3, purchasePrice: 4),
        ItemEntity(name: 'Adapter', quantity: 5, purchasePrice: 2),
        ItemEntity(name: 'Out of stock', quantity: 0, purchasePrice: 6),
      ],
    );

    expect(dashboard.salesTotalsByCurrency, {'YER': 20});
    expect(dashboard.purchasesTotalsByCurrency, {'USD': 30});
    expect(dashboard.unitsSold, 2);
    expect(dashboard.estimatedInventoryCost, 22);
    expect(dashboard.lowStockItemsCount, 2);
    expect(dashboard.outOfStockItemsCount, 1);
  });
}
