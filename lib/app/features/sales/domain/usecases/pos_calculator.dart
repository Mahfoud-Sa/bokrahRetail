import 'package:bokrah_retailer/app/features/sales/domain/entities/cart_item_entity.dart';
import 'package:equatable/equatable.dart';

/// Immutable computed totals for an active POS cart.
class PosTotals extends Equatable {
  final double subtotal;
  final double discount;
  final double taxableAmount;
  final double taxRate;
  final double taxAmount;
  final double total;
  final int totalQuantity;

  const PosTotals({
    required this.subtotal,
    required this.discount,
    required this.taxableAmount,
    required this.taxRate,
    required this.taxAmount,
    required this.total,
    required this.totalQuantity,
  });

  static const PosTotals zero = PosTotals(
    subtotal: 0.0,
    discount: 0.0,
    taxableAmount: 0.0,
    taxRate: 0.0,
    taxAmount: 0.0,
    total: 0.0,
    totalQuantity: 0,
  );

  @override
  List<Object?> get props => [
    subtotal,
    discount,
    taxableAmount,
    taxRate,
    taxAmount,
    total,
    totalQuantity,
  ];
}

/// Pure financial calculations for Point of Sale checkout.
abstract final class PosCalculator {
  static double roundMoney(double value) {
    return (value * 100).roundToDouble() / 100;
  }

  static PosTotals calculate({
    required List<CartItemEntity> items,
    double discount = 0.0,
    bool isTaxEnabled = false,
    double taxRate = 0.0,
  }) {
    if (items.isEmpty) {
      return PosTotals(
        subtotal: 0.0,
        discount: 0.0,
        taxableAmount: 0.0,
        taxRate: isTaxEnabled ? taxRate : 0.0,
        taxAmount: 0.0,
        total: 0.0,
        totalQuantity: 0,
      );
    }

    final rawSubtotal = items.fold<double>(
      0.0,
      (sum, entry) => sum + entry.lineTotal,
    );
    final subtotal = roundMoney(rawSubtotal);
    final totalQuantity = items.fold<int>(
      0,
      (sum, entry) => sum + entry.quantity,
    );

    final clampedDiscount = roundMoney(discount.clamp(0.0, subtotal));
    final taxableAmount = roundMoney(subtotal - clampedDiscount);
    final effectiveTaxRate = isTaxEnabled && taxRate > 0 ? taxRate : 0.0;
    final taxAmount = effectiveTaxRate > 0
        ? roundMoney(taxableAmount * (effectiveTaxRate / 100.0))
        : 0.0;
    final total = roundMoney(taxableAmount + taxAmount);

    return PosTotals(
      subtotal: subtotal,
      discount: clampedDiscount,
      taxableAmount: taxableAmount,
      taxRate: effectiveTaxRate,
      taxAmount: taxAmount,
      total: total,
      totalQuantity: totalQuantity,
    );
  }

  static double calculateChange({
    required double total,
    required double amountReceived,
  }) {
    return roundMoney(amountReceived - total);
  }

  /// Generates convenient quick-tender cash amounts starting with the exact total.
  static List<double> suggestCashAmounts(double total) {
    final roundedTotal = roundMoney(total);
    if (roundedTotal <= 0) return const [];

    final suggestions = <double>{roundedTotal};
    const steps = <double>[1, 5, 10, 20, 50, 100];
    for (final step in steps) {
      final candidate = (roundedTotal / step).ceil() * step;
      if (candidate > roundedTotal) {
        suggestions.add(roundMoney(candidate));
      }
      if (suggestions.length >= 4) break;
    }

    final sorted = suggestions.toList()..sort();
    return sorted;
  }
}
