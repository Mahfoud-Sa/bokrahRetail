import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/cart_item_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/pos_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ItemEntity makeItem(int id, double price, int stock) =>
      ItemEntity(id: id, name: 'Item $id', sellPrice: price, quantity: stock);

  group('PosCalculator', () {
    test('calculates subtotal, discount, tax, and grand total accurately', () {
      final cart = [
        CartItemEntity(item: makeItem(1, 10.0, 5), quantity: 2), // 20.00
        CartItemEntity(item: makeItem(2, 5.5, 3), quantity: 1), // 5.50
      ];

      final totals = PosCalculator.calculate(
        items: cart,
        discount: 5.50,
        isTaxEnabled: true,
        taxRate: 15.0,
      );

      expect(totals.subtotal, 25.50);
      expect(totals.discount, 5.50);
      expect(totals.taxableAmount, 20.00);
      expect(totals.taxRate, 15.0);
      expect(totals.taxAmount, 3.00);
      expect(totals.total, 23.00);
      expect(totals.totalQuantity, 3);
    });

    test('clamps discount to subtotal and ignores tax when disabled', () {
      final cart = [CartItemEntity(item: makeItem(1, 12.0, 5), quantity: 1)];

      final totals = PosCalculator.calculate(
        items: cart,
        discount: 50.0,
        isTaxEnabled: false,
        taxRate: 15.0,
      );

      expect(totals.subtotal, 12.0);
      expect(totals.discount, 12.0);
      expect(totals.taxAmount, 0.0);
      expect(totals.total, 0.0);
    });

    test('computes cash change due and detects shortfall', () {
      expect(
        PosCalculator.calculateChange(total: 23.00, amountReceived: 25.00),
        2.00,
      );
      expect(
        PosCalculator.calculateChange(total: 23.00, amountReceived: 23.00),
        0.0,
      );
      expect(
        PosCalculator.calculateChange(total: 23.00, amountReceived: 20.00),
        -3.00,
      );
    });

    test('suggests exact total first followed by rounded cash amounts', () {
      final suggestions = PosCalculator.suggestCashAmounts(13.45);
      expect(suggestions, isNotEmpty);
      expect(suggestions.first, 13.45);
      expect(suggestions.contains(14.0), isTrue);
      expect(suggestions.contains(15.0), isTrue);
    });
  });
}
