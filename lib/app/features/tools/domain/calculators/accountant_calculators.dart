import 'dart:math' as math;

import 'package:bokrah_retailer/app/features/tools/domain/entities/accountant_tool_type.dart';

/// Pure financial calculators used by the accountant utility tools.
///
/// All functions are deterministic and free of Flutter/UI dependencies so they
/// can be unit-tested directly.
class AccountantCalculators {
  const AccountantCalculators._();

  /// Rounds [value] to [decimals] decimal places.
  static double round2(double value, {int decimals = 2}) {
    if (!value.isFinite) return 0;
    final factor = math.pow(10, decimals).toDouble();
    return (value * factor).roundToDouble() / factor;
  }

  // ---------------------------------------------------------------------------
  // 1. VAT / Tax Calculator
  // ---------------------------------------------------------------------------

  static VatCalculationResult calculateVat({
    required double amount,
    required double vatRatePercent,
    required VatCalculationMode mode,
  }) {
    final safeAmount = amount < 0 ? 0.0 : amount;
    final safeRate = vatRatePercent < 0 ? 0.0 : vatRatePercent;
    final rateFraction = safeRate / 100.0;

    if (mode == VatCalculationMode.exclusive) {
      final vat = round2(safeAmount * rateFraction);
      final gross = round2(safeAmount + vat);
      return VatCalculationResult(
        netAmount: round2(safeAmount),
        vatAmount: vat,
        grossAmount: gross,
        vatRatePercent: safeRate,
      );
    }

    // Inclusive: gross = net * (1 + r) => net = gross / (1 + r)
    final net = rateFraction == 0
        ? round2(safeAmount)
        : round2(safeAmount / (1.0 + rateFraction));
    final vat = round2(safeAmount - net);
    return VatCalculationResult(
      netAmount: net,
      vatAmount: vat,
      grossAmount: round2(safeAmount),
      vatRatePercent: safeRate,
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Profit Margin & Markup Calculator
  // ---------------------------------------------------------------------------

  static ProfitMarginResult calculateProfitMargin({
    required ProfitMarginMode mode,
    required double costPrice,
    double sellingPrice = 0,
    double targetPercent = 0,
    double quantity = 1,
  }) {
    final safeCost = costPrice < 0 ? 0.0 : costPrice;
    final safeQty = quantity <= 0 ? 1.0 : quantity;

    double resolvedSelling;
    bool valid = true;

    switch (mode) {
      case ProfitMarginMode.fromCostAndPrice:
        resolvedSelling = sellingPrice < 0 ? 0.0 : sellingPrice;
      case ProfitMarginMode.fromTargetMargin:
        if (targetPercent >= 100) {
          valid = false;
          resolvedSelling = 0;
        } else {
          final marginFraction = targetPercent / 100.0;
          resolvedSelling = safeCost / (1.0 - marginFraction);
        }
      case ProfitMarginMode.fromTargetMarkup:
        final markupFraction = targetPercent / 100.0;
        resolvedSelling = safeCost * (1.0 + markupFraction);
    }

    if (!valid) {
      return ProfitMarginResult(
        costPrice: round2(safeCost),
        sellingPrice: 0,
        unitProfit: 0,
        marginPercent: 0,
        markupPercent: 0,
        quantity: safeQty,
        totalCost: round2(safeCost * safeQty),
        totalRevenue: 0,
        totalProfit: 0,
        isValid: false,
      );
    }

    final unitProfit = resolvedSelling - safeCost;
    final marginPct = resolvedSelling > 0
        ? (unitProfit / resolvedSelling) * 100.0
        : 0.0;
    final markupPct = safeCost > 0 ? (unitProfit / safeCost) * 100.0 : 0.0;

    return ProfitMarginResult(
      costPrice: round2(safeCost),
      sellingPrice: round2(resolvedSelling),
      unitProfit: round2(unitProfit),
      marginPercent: round2(marginPct),
      markupPercent: round2(markupPct),
      quantity: safeQty,
      totalCost: round2(safeCost * safeQty),
      totalRevenue: round2(resolvedSelling * safeQty),
      totalProfit: round2(unitProfit * safeQty),
      isValid: true,
    );
  }

  // ---------------------------------------------------------------------------
  // 3. Discount & Net Price Calculator
  // ---------------------------------------------------------------------------

  static DiscountCalculationResult calculateDiscount({
    required double unitPrice,
    double quantity = 1,
    required List<DiscountStep> discounts,
    double vatRatePercent = 0,
  }) {
    final safePrice = unitPrice < 0 ? 0.0 : unitPrice;
    final safeQty = quantity <= 0 ? 1.0 : quantity;
    final safeVat = vatRatePercent < 0 ? 0.0 : vatRatePercent;

    final gross = safePrice * safeQty;
    var running = gross;

    for (final step in discounts) {
      final val = step.value < 0 ? 0.0 : step.value;
      if (step.type == DiscountStepType.percentage) {
        final clampedPct = val.clamp(0.0, 100.0);
        running = running * (1.0 - clampedPct / 100.0);
      } else {
        running = math.max(0.0, running - val);
      }
    }

    final netBeforeVat = round2(running);
    final totalDiscount = round2(math.max(0.0, gross - netBeforeVat));
    final effectivePct = gross > 0
        ? round2((totalDiscount / gross) * 100.0)
        : 0.0;
    final vatAmount = round2(netBeforeVat * (safeVat / 100.0));
    final finalTotal = round2(netBeforeVat + vatAmount);

    return DiscountCalculationResult(
      grossSubtotal: round2(gross),
      totalDiscount: totalDiscount,
      effectiveDiscountPercent: effectivePct,
      netBeforeVat: netBeforeVat,
      vatAmount: vatAmount,
      finalTotal: finalTotal,
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Cash Drawer / Shift Reconciliation Counter
  // ---------------------------------------------------------------------------

  static const Map<String, List<double>> denominationPresets = {
    'YER': [1000, 500, 250, 200, 100, 50, 20, 10],
    'SAR': [500, 200, 100, 50, 20, 10, 5, 2, 1, 0.5, 0.25],
    'USD': [100, 50, 20, 10, 5, 2, 1, 0.25, 0.1, 0.05],
  };

  static CashDrawerResult calculateCashDrawer({
    required List<CashDenominationLine> lines,
    required double expectedTotal,
  }) {
    var counted = 0.0;
    var pieces = 0;

    for (final line in lines) {
      final safeCount = line.count < 0 ? 0 : line.count;
      counted += line.denomination * safeCount;
      pieces += safeCount;
    }

    final roundedCounted = round2(counted);
    final roundedExpected = round2(expectedTotal < 0 ? 0.0 : expectedTotal);
    final variance = round2(roundedCounted - roundedExpected);

    final CashVarianceStatus status;
    if (variance.abs() < 0.005) {
      status = CashVarianceStatus.balanced;
    } else if (variance > 0) {
      status = CashVarianceStatus.surplus;
    } else {
      status = CashVarianceStatus.shortage;
    }

    return CashDrawerResult(
      countedTotal: roundedCounted,
      expectedTotal: roundedExpected,
      variance: variance,
      totalPieces: pieces,
      status: status,
    );
  }

  // ---------------------------------------------------------------------------
  // 5. Depreciation Calculator
  // ---------------------------------------------------------------------------

  static DepreciationResult calculateDepreciation({
    required double assetCost,
    required double salvageValue,
    required int usefulLifeYears,
    required DepreciationMethod method,
    double decliningFactor = 2.0,
  }) {
    if (assetCost <= 0 ||
        usefulLifeYears <= 0 ||
        salvageValue < 0 ||
        salvageValue > assetCost) {
      return const DepreciationResult(
        depreciableBase: 0,
        firstYearDepreciation: 0,
        monthlyAverageDepreciation: 0,
        schedule: [],
        isValid: false,
      );
    }

    final depreciableBase = round2(assetCost - salvageValue);
    final schedule = <DepreciationYearRow>[];
    var bookValue = assetCost;
    var accumulated = 0.0;

    if (method == DepreciationMethod.straightLine) {
      final annual = depreciableBase / usefulLifeYears;
      for (var year = 1; year <= usefulLifeYears; year++) {
        final isLast = year == usefulLifeYears;
        final expense = isLast
            ? round2(bookValue - salvageValue)
            : round2(annual);
        accumulated = round2(accumulated + expense);
        final closing = round2(math.max(salvageValue, bookValue - expense));
        schedule.add(
          DepreciationYearRow(
            year: year,
            openingBookValue: round2(bookValue),
            depreciationExpense: expense,
            accumulatedDepreciation: accumulated,
            closingBookValue: closing,
          ),
        );
        bookValue = closing;
      }
    } else {
      final rate = (decliningFactor / usefulLifeYears).clamp(0.0, 1.0);
      for (var year = 1; year <= usefulLifeYears; year++) {
        final isLast = year == usefulLifeYears;
        double expense;
        if (isLast) {
          expense = round2(math.max(0.0, bookValue - salvageValue));
        } else {
          final raw = bookValue * rate;
          final maxAllowed = math.max(0.0, bookValue - salvageValue);
          expense = round2(math.min(raw, maxAllowed));
        }
        accumulated = round2(accumulated + expense);
        final closing = round2(math.max(salvageValue, bookValue - expense));
        schedule.add(
          DepreciationYearRow(
            year: year,
            openingBookValue: round2(bookValue),
            depreciationExpense: expense,
            accumulatedDepreciation: accumulated,
            closingBookValue: closing,
          ),
        );
        bookValue = closing;
      }
    }

    final firstYear = schedule.isNotEmpty
        ? schedule.first.depreciationExpense
        : 0.0;

    /// Averages the schedule's total depreciation over the useful life so the
    /// figure reflects the selected method (straight-line or declining balance).
    final totalDepreciation = schedule.fold<double>(
      0.0,
      (sum, row) => sum + row.depreciationExpense,
    );
    final monthlyAvg = round2((totalDepreciation / usefulLifeYears) / 12.0);

    return DepreciationResult(
      depreciableBase: depreciableBase,
      firstYearDepreciation: firstYear,
      monthlyAverageDepreciation: monthlyAvg,
      schedule: schedule,
      isValid: true,
    );
  }

  // ---------------------------------------------------------------------------
  // 6. Break-Even Calculator
  // ---------------------------------------------------------------------------

  static BreakEvenResult calculateBreakEven({
    required double fixedCosts,
    required double sellingPricePerUnit,
    required double variableCostPerUnit,
    double targetProfit = 0,
  }) {
    final safeFixed = fixedCosts < 0 ? 0.0 : fixedCosts;
    final safeSelling = sellingPricePerUnit < 0 ? 0.0 : sellingPricePerUnit;
    final safeVariable = variableCostPerUnit < 0 ? 0.0 : variableCostPerUnit;
    final safeTarget = targetProfit < 0 ? 0.0 : targetProfit;

    final cmPerUnit = safeSelling - safeVariable;
    if (cmPerUnit <= 0 || safeSelling <= 0) {
      return BreakEvenResult(
        contributionMarginPerUnit: round2(cmPerUnit),
        contributionMarginRatioPercent: 0,
        breakEvenUnits: 0,
        breakEvenRevenue: 0,
        targetProfitUnits: 0,
        targetProfitRevenue: 0,
        isViable: false,
      );
    }

    final cmRatio = (cmPerUnit / safeSelling) * 100.0;
    final beUnits = safeFixed / cmPerUnit;
    final beRevenue = beUnits * safeSelling;
    final targetUnits = (safeFixed + safeTarget) / cmPerUnit;
    final targetRevenue = targetUnits * safeSelling;

    return BreakEvenResult(
      contributionMarginPerUnit: round2(cmPerUnit),
      contributionMarginRatioPercent: round2(cmRatio),
      breakEvenUnits: round2(beUnits),
      breakEvenRevenue: round2(beRevenue),
      targetProfitUnits: round2(targetUnits),
      targetProfitRevenue: round2(targetRevenue),
      isViable: true,
    );
  }
}

/// Stateful pure-Dart engine for the Quick Accounting Calculator with Tape History.
class TapeCalculatorEngine {
  String _display = '0';
  double? _accumulator;
  String? _pendingOperator;
  bool _shouldResetDisplay = false;
  final List<TapeEntry> _tape = [];

  static const String errorDisplay = 'Error';

  String get display => _display;
  String? get pendingOperator => _pendingOperator;
  double? get accumulator => _accumulator;
  List<TapeEntry> get tape => List.unmodifiable(_tape);

  double get currentValue => double.tryParse(_display) ?? 0.0;

  void inputDigit(String digit) {
    if (digit == '.') {
      if (_shouldResetDisplay) {
        _display = '0.';
        _shouldResetDisplay = false;
        return;
      }
      if (!_display.contains('.')) {
        _display = '$_display.';
      }
      return;
    }

    if (_shouldResetDisplay || _display == '0') {
      _display = digit;
      _shouldResetDisplay = false;
    } else if (_display.length < 16) {
      _display = '$_display$digit';
    }
  }

  void toggleSign() {
    if (_display == errorDisplay || _display == '0') return;
    if (_display.startsWith('-')) {
      _display = _display.substring(1);
    } else {
      _display = '-$_display';
    }
  }

  void backspace() {
    if (_shouldResetDisplay || _display == errorDisplay) return;
    if (_display.length <= 1 ||
        (_display.length == 2 && _display.startsWith('-'))) {
      _display = '0';
    } else {
      _display = _display.substring(0, _display.length - 1);
    }
  }

  void clearEntry() {
    _display = '0';
    _shouldResetDisplay = false;
  }

  void clearAll() {
    _display = '0';
    _accumulator = null;
    _pendingOperator = null;
    _shouldResetDisplay = false;
  }

  void clearTape() {
    _tape.clear();
  }

  void applyPercent() {
    final current = currentValue;
    // Percentage applies to the accumulator only for additive operators
    // (`200 + 10 %` => 20). For `×` and `÷` it scales the operand itself
    // (`200 × 10 %` => 200 × 0.1 = 20).
    final useAccumulator =
        _accumulator != null &&
        (_pendingOperator == '+' || _pendingOperator == '-');
    final result = useAccumulator
        ? (_accumulator! * current) / 100.0
        : current / 100.0;
    _display = _formatNumber(result);
    _shouldResetDisplay = false;
  }

  void setOperator(String op) {
    final current = currentValue;
    if (_accumulator != null &&
        _pendingOperator != null &&
        !_shouldResetDisplay) {
      _evaluatePending(current);
      if (_display == errorDisplay) {
        _accumulator = null;
        _pendingOperator = null;
        return;
      }
    } else {
      _accumulator = current;
    }
    _pendingOperator = op;
    _shouldResetDisplay = true;
  }

  void equals() {
    if (_accumulator == null || _pendingOperator == null) return;
    _evaluatePending(currentValue);
    _pendingOperator = null;
    _accumulator = null;
    _shouldResetDisplay = true;
  }

  void _evaluatePending(double rhs) {
    final lhs = _accumulator ?? 0.0;
    final op = _pendingOperator!;
    if (op == '÷' && rhs == 0) {
      // Division by zero is surfaced on the display and never written to the
      // tape so a bogus `= 0` line cannot be copied into records.
      _display = errorDisplay;
      _accumulator = null;
      _pendingOperator = null;
      _shouldResetDisplay = true;
      return;
    }
    double result;
    switch (op) {
      case '+':
        result = lhs + rhs;
      case '-':
        result = lhs - rhs;
      case '×':
        result = lhs * rhs;
      case '÷':
        result = lhs / rhs;
      default:
        result = rhs;
    }

    final rounded = AccountantCalculators.round2(result, decimals: 6);
    _tape.insert(
      0,
      TapeEntry(
        expression: '${_formatNumber(lhs)} $op ${_formatNumber(rhs)}',
        result: rounded,
      ),
    );
    _accumulator = rounded;
    _display = _formatNumber(rounded);
  }

  static String _formatNumber(double value) {
    if (!value.isFinite) return '0';
    if (value == value.truncateToDouble()) {
      return value.toInt().toString();
    }
    final fixed = value.toStringAsFixed(6);
    return fixed
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}
