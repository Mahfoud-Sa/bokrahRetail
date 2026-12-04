import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PurchaseCalculator', () {
    test('calculates subtotal, discount, tax, and grand total', () {
      const lines = [
        PurchaseInvoiceLineEntity(
          itemId: 1,
          itemName: 'SSD 1TB',
          quantity: 4,
          unitCost: 30.0,
        ),
        PurchaseInvoiceLineEntity(
          itemId: 2,
          itemName: 'RAM 16GB',
          quantity: 2,
          unitCost: 20.0,
        ),
      ];

      final totals = PurchaseCalculator.calculate(
        lines: lines,
        discount: 10.0,
        isTaxEnabled: true,
        taxRate: 16.0,
      );

      expect(totals.subtotal, 160.0);
      expect(totals.discount, 10.0);
      expect(totals.taxableAmount, 150.0);
      expect(totals.taxAmount, 24.0);
      expect(totals.total, 174.0);
      expect(totals.totalQuantity, 6);
    });

    test('clamps discount and disables tax when off', () {
      const lines = [
        PurchaseInvoiceLineEntity(
          itemId: 1,
          itemName: 'Mouse',
          quantity: 1,
          unitCost: 10.0,
        ),
      ];

      final totals = PurchaseCalculator.calculate(
        lines: lines,
        discount: 25.0,
        isTaxEnabled: false,
        taxRate: 16.0,
      );

      expect(totals.discount, 10.0);
      expect(totals.taxAmount, 0.0);
      expect(totals.total, 0.0);
    });
  });
}
