import 'package:equatable/equatable.dart';

/// Identifiers for all built-in accountant utility tools launched from the
/// desktop `Tools` menu bar dropdown.
enum AccountantToolType {
  vatCalculator,
  profitMargin,
  discountCalculator,
  cashDrawerCounter,
  currencyConverter,
  tapeCalculator,
  depreciationBreakEven,
  calendar,
}

/// Calculation mode for VAT / Tax calculations.
enum VatCalculationMode {
  /// Add VAT on top of a tax-exclusive net amount.
  exclusive,

  /// Extract VAT already included inside a tax-inclusive gross amount.
  inclusive,
}

class VatCalculationResult extends Equatable {
  final double netAmount;
  final double vatAmount;
  final double grossAmount;
  final double vatRatePercent;

  const VatCalculationResult({
    required this.netAmount,
    required this.vatAmount,
    required this.grossAmount,
    required this.vatRatePercent,
  });

  @override
  List<Object?> get props => [
    netAmount,
    vatAmount,
    grossAmount,
    vatRatePercent,
  ];
}

/// Calculation mode for Profit Margin & Markup.
enum ProfitMarginMode {
  /// Derive profit, margin %, and markup % from cost and selling price.
  fromCostAndPrice,

  /// Derive selling price and markup % from cost and target margin %.
  fromTargetMargin,

  /// Derive selling price and margin % from cost and target markup %.
  fromTargetMarkup,
}

class ProfitMarginResult extends Equatable {
  final double costPrice;
  final double sellingPrice;
  final double unitProfit;
  final double marginPercent;
  final double markupPercent;
  final double quantity;
  final double totalCost;
  final double totalRevenue;
  final double totalProfit;
  final bool isValid;

  const ProfitMarginResult({
    required this.costPrice,
    required this.sellingPrice,
    required this.unitProfit,
    required this.marginPercent,
    required this.markupPercent,
    required this.quantity,
    required this.totalCost,
    required this.totalRevenue,
    required this.totalProfit,
    this.isValid = true,
  });

  @override
  List<Object?> get props => [
    costPrice,
    sellingPrice,
    unitProfit,
    marginPercent,
    markupPercent,
    quantity,
    totalCost,
    totalRevenue,
    totalProfit,
    isValid,
  ];
}

enum DiscountStepType { percentage, fixedAmount }

class DiscountStep extends Equatable {
  final DiscountStepType type;
  final double value;

  const DiscountStep({required this.type, required this.value});

  @override
  List<Object?> get props => [type, value];
}

class DiscountCalculationResult extends Equatable {
  final double grossSubtotal;
  final double totalDiscount;
  final double effectiveDiscountPercent;
  final double netBeforeVat;
  final double vatAmount;
  final double finalTotal;

  const DiscountCalculationResult({
    required this.grossSubtotal,
    required this.totalDiscount,
    required this.effectiveDiscountPercent,
    required this.netBeforeVat,
    required this.vatAmount,
    required this.finalTotal,
  });

  @override
  List<Object?> get props => [
    grossSubtotal,
    totalDiscount,
    effectiveDiscountPercent,
    netBeforeVat,
    vatAmount,
    finalTotal,
  ];
}

enum CashVarianceStatus { balanced, surplus, shortage }

class CashDenominationLine extends Equatable {
  final double denomination;
  final int count;

  const CashDenominationLine({required this.denomination, required this.count});

  double get subtotal => denomination * count;

  @override
  List<Object?> get props => [denomination, count];
}

class CashDrawerResult extends Equatable {
  final double countedTotal;
  final double expectedTotal;
  final double variance;
  final int totalPieces;
  final CashVarianceStatus status;

  const CashDrawerResult({
    required this.countedTotal,
    required this.expectedTotal,
    required this.variance,
    required this.totalPieces,
    required this.status,
  });

  @override
  List<Object?> get props => [
    countedTotal,
    expectedTotal,
    variance,
    totalPieces,
    status,
  ];
}

class TapeEntry extends Equatable {
  final String expression;
  final double result;

  const TapeEntry({required this.expression, required this.result});

  @override
  List<Object?> get props => [expression, result];
}

enum DepreciationMethod { straightLine, decliningBalance }

class DepreciationYearRow extends Equatable {
  final int year;
  final double openingBookValue;
  final double depreciationExpense;
  final double accumulatedDepreciation;
  final double closingBookValue;

  const DepreciationYearRow({
    required this.year,
    required this.openingBookValue,
    required this.depreciationExpense,
    required this.accumulatedDepreciation,
    required this.closingBookValue,
  });

  @override
  List<Object?> get props => [
    year,
    openingBookValue,
    depreciationExpense,
    accumulatedDepreciation,
    closingBookValue,
  ];
}

class DepreciationResult extends Equatable {
  final double depreciableBase;
  final double firstYearDepreciation;
  final double monthlyAverageDepreciation;
  final List<DepreciationYearRow> schedule;
  final bool isValid;

  const DepreciationResult({
    required this.depreciableBase,
    required this.firstYearDepreciation,
    required this.monthlyAverageDepreciation,
    required this.schedule,
    this.isValid = true,
  });

  @override
  List<Object?> get props => [
    depreciableBase,
    firstYearDepreciation,
    monthlyAverageDepreciation,
    schedule,
    isValid,
  ];
}

class BreakEvenResult extends Equatable {
  final double contributionMarginPerUnit;
  final double contributionMarginRatioPercent;
  final double breakEvenUnits;
  final double breakEvenRevenue;
  final double targetProfitUnits;
  final double targetProfitRevenue;
  final bool isViable;

  const BreakEvenResult({
    required this.contributionMarginPerUnit,
    required this.contributionMarginRatioPercent,
    required this.breakEvenUnits,
    required this.breakEvenRevenue,
    required this.targetProfitUnits,
    required this.targetProfitRevenue,
    this.isViable = true,
  });

  @override
  List<Object?> get props => [
    contributionMarginPerUnit,
    contributionMarginRatioPercent,
    breakEvenUnits,
    breakEvenRevenue,
    targetProfitUnits,
    targetProfitRevenue,
    isViable,
  ];
}
