import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:equatable/equatable.dart';

class PurchaseTotals extends Equatable {
  final double subtotal;
  final double discount;
  final double taxableAmount;
  final double taxRate;
  final double taxAmount;
  final double total;
  final int totalQuantity;

  const PurchaseTotals({
    required this.subtotal,
    required this.discount,
    required this.taxableAmount,
    required this.taxRate,
    required this.taxAmount,
    required this.total,
    required this.totalQuantity,
  });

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

abstract final class PurchaseCalculator {
  static double roundMoney(double value) {
    return (value * 100).roundToDouble() / 100;
  }

  static PurchaseTotals calculate({
    required List<PurchaseInvoiceLineEntity> lines,
    double discount = 0.0,
    bool isTaxEnabled = true,
    double taxRate = 0.0,
  }) {
    if (lines.isEmpty) {
      return PurchaseTotals(
        subtotal: 0.0,
        discount: 0.0,
        taxableAmount: 0.0,
        taxRate: isTaxEnabled ? taxRate : 0.0,
        taxAmount: 0.0,
        total: 0.0,
        totalQuantity: 0,
      );
    }

    final subtotal = roundMoney(
      lines.fold<double>(0.0, (sum, line) => sum + line.lineTotal),
    );
    final totalQuantity = lines.fold<int>(
      0,
      (sum, line) => sum + line.quantity,
    );
    final clampedDiscount = roundMoney(discount.clamp(0.0, subtotal));
    final taxableAmount = roundMoney(subtotal - clampedDiscount);
    final effectiveTaxRate = isTaxEnabled && taxRate > 0 ? taxRate : 0.0;
    final taxAmount = effectiveTaxRate > 0
        ? roundMoney(taxableAmount * (effectiveTaxRate / 100.0))
        : 0.0;
    final total = roundMoney(taxableAmount + taxAmount);

    return PurchaseTotals(
      subtotal: subtotal,
      discount: clampedDiscount,
      taxableAmount: taxableAmount,
      taxRate: effectiveTaxRate,
      taxAmount: taxAmount,
      total: total,
      totalQuantity: totalQuantity,
    );
  }
}
