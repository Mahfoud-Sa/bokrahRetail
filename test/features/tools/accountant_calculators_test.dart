import 'package:bokrah_retailer/app/features/tools/domain/calculators/accountant_calculators.dart';
import 'package:bokrah_retailer/app/features/tools/domain/entities/accountant_tool_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AccountantCalculators.calculateVat', () {
    test('calculates 15% exclusive VAT accurately', () {
      final res = AccountantCalculators.calculateVat(
        amount: 1000,
        vatRatePercent: 15,
        mode: VatCalculationMode.exclusive,
      );
      expect(res.netAmount, 1000.0);
      expect(res.vatAmount, 150.0);
      expect(res.grossAmount, 1150.0);
    });

    test('extracts 15% inclusive VAT accurately', () {
      final res = AccountantCalculators.calculateVat(
        amount: 1150,
        vatRatePercent: 15,
        mode: VatCalculationMode.inclusive,
      );
      expect(res.netAmount, 1000.0);
      expect(res.vatAmount, 150.0);
      expect(res.grossAmount, 1150.0);
    });

    test('handles zero VAT rate safely', () {
      final res = AccountantCalculators.calculateVat(
        amount: 250,
        vatRatePercent: 0,
        mode: VatCalculationMode.inclusive,
      );
      expect(res.netAmount, 250.0);
      expect(res.vatAmount, 0.0);
      expect(res.grossAmount, 250.0);
    });

    test('rounds inclusive VAT on non-divisible amounts', () {
      final res = AccountantCalculators.calculateVat(
        amount: 100,
        vatRatePercent: 15,
        mode: VatCalculationMode.inclusive,
      );
      expect(res.netAmount, 86.96);
      expect(res.vatAmount, 13.04);
      expect(res.grossAmount, 100.0);
    });
  });

  group('AccountantCalculators.calculateProfitMargin', () {
    test('derives profit, margin %, and markup % from cost and price', () {
      final res = AccountantCalculators.calculateProfitMargin(
        mode: ProfitMarginMode.fromCostAndPrice,
        costPrice: 80,
        sellingPrice: 100,
        quantity: 5,
      );
      expect(res.isValid, isTrue);
      expect(res.unitProfit, 20.0);
      expect(res.marginPercent, 20.0);
      expect(res.markupPercent, 25.0);
      expect(res.totalProfit, 100.0);
    });

    test('derives selling price from target margin %', () {
      final res = AccountantCalculators.calculateProfitMargin(
        mode: ProfitMarginMode.fromTargetMargin,
        costPrice: 80,
        targetPercent: 20,
      );
      expect(res.isValid, isTrue);
      expect(res.sellingPrice, 100.0);
      expect(res.markupPercent, 25.0);
    });

    test('rejects target margin >= 100%', () {
      final res = AccountantCalculators.calculateProfitMargin(
        mode: ProfitMarginMode.fromTargetMargin,
        costPrice: 80,
        targetPercent: 100,
      );
      expect(res.isValid, isFalse);
    });

    test('derives selling price from target markup %', () {
      final res = AccountantCalculators.calculateProfitMargin(
        mode: ProfitMarginMode.fromTargetMarkup,
        costPrice: 80,
        targetPercent: 25,
      );
      expect(res.isValid, isTrue);
      expect(res.sellingPrice, 100.0);
      expect(res.marginPercent, 20.0);
    });
  });

  group('AccountantCalculators.calculateDiscount', () {
    test('applies stacked percentage and fixed discounts plus VAT', () {
      final res = AccountantCalculators.calculateDiscount(
        unitPrice: 100,
        quantity: 2,
        discounts: const [
          DiscountStep(type: DiscountStepType.percentage, value: 10),
          DiscountStep(type: DiscountStepType.fixedAmount, value: 20),
        ],
        vatRatePercent: 15,
      );
      // Gross = 200; -10% => 180; -20 => 160; VAT 15% of 160 = 24; final = 184
      expect(res.grossSubtotal, 200.0);
      expect(res.totalDiscount, 40.0);
      expect(res.effectiveDiscountPercent, 20.0);
      expect(res.netBeforeVat, 160.0);
      expect(res.vatAmount, 24.0);
      expect(res.finalTotal, 184.0);
    });
  });

  group('AccountantCalculators.calculateCashDrawer', () {
    test('detects balanced, surplus, and shortage cash counts', () {
      final balanced = AccountantCalculators.calculateCashDrawer(
        lines: const [
          CashDenominationLine(denomination: 500, count: 2),
          CashDenominationLine(denomination: 100, count: 3),
        ],
        expectedTotal: 1300,
      );
      expect(balanced.countedTotal, 1300.0);
      expect(balanced.variance, 0.0);
      expect(balanced.totalPieces, 5);
      expect(balanced.status, CashVarianceStatus.balanced);

      final surplus = AccountantCalculators.calculateCashDrawer(
        lines: const [CashDenominationLine(denomination: 100, count: 5)],
        expectedTotal: 450,
      );
      expect(surplus.variance, 50.0);
      expect(surplus.status, CashVarianceStatus.surplus);

      final shortage = AccountantCalculators.calculateCashDrawer(
        lines: const [CashDenominationLine(denomination: 100, count: 4)],
        expectedTotal: 450,
      );
      expect(shortage.variance, -50.0);
      expect(shortage.status, CashVarianceStatus.shortage);
    });
  });

  group('AccountantCalculators.calculateDepreciation', () {
    test('builds straight-line depreciation schedule to salvage value', () {
      final res = AccountantCalculators.calculateDepreciation(
        assetCost: 12000,
        salvageValue: 2000,
        usefulLifeYears: 5,
        method: DepreciationMethod.straightLine,
      );
      expect(res.isValid, isTrue);
      expect(res.depreciableBase, 10000.0);
      expect(res.firstYearDepreciation, 2000.0);
      expect(res.schedule.length, 5);
      expect(res.schedule.last.closingBookValue, 2000.0);
      expect(res.schedule.last.accumulatedDepreciation, 10000.0);
    });

    test(
      'builds declining-balance schedule without dropping below salvage',
      () {
        final res = AccountantCalculators.calculateDepreciation(
          assetCost: 10000,
          salvageValue: 1000,
          usefulLifeYears: 4,
          method: DepreciationMethod.decliningBalance,
        );
        expect(res.isValid, isTrue);
        expect(res.schedule.length, 4);
        expect(res.schedule.first.depreciationExpense, 5000.0);
        expect(res.schedule.last.closingBookValue, 1000.0);
        // Average monthly depreciation comes from the schedule total
        // (9000 / 4 / 12 = 187.5), not a straight-line shortcut.
        expect(res.monthlyAverageDepreciation, 187.5);
      },
    );

    test('declining-balance schedule clamps early at salvage value', () {
      final res = AccountantCalculators.calculateDepreciation(
        assetCost: 10000,
        salvageValue: 6000,
        usefulLifeYears: 4,
        method: DepreciationMethod.decliningBalance,
      );
      expect(res.isValid, isTrue);
      expect(res.schedule.first.depreciationExpense, 4000.0);
      expect(res.schedule.first.closingBookValue, 6000.0);
      expect(res.schedule.last.closingBookValue, 6000.0);
      expect(res.monthlyAverageDepreciation, 83.33);
    });
  });

  group('AccountantCalculators.calculateBreakEven', () {
    test('computes break-even units, revenue, and target profit units', () {
      final res = AccountantCalculators.calculateBreakEven(
        fixedCosts: 10000,
        sellingPricePerUnit: 50,
        variableCostPerUnit: 30,
        targetProfit: 4000,
      );
      expect(res.isViable, isTrue);
      expect(res.contributionMarginPerUnit, 20.0);
      expect(res.contributionMarginRatioPercent, 40.0);
      expect(res.breakEvenUnits, 500.0);
      expect(res.breakEvenRevenue, 25000.0);
      expect(res.targetProfitUnits, 700.0);
      expect(res.targetProfitRevenue, 35000.0);
    });

    test('marks non-viable when variable cost >= selling price', () {
      final res = AccountantCalculators.calculateBreakEven(
        fixedCosts: 5000,
        sellingPricePerUnit: 20,
        variableCostPerUnit: 25,
      );
      expect(res.isViable, isFalse);
    });
  });

  group('TapeCalculatorEngine', () {
    test('evaluates chained operations and records tape entries', () {
      final calc = TapeCalculatorEngine();
      calc.inputDigit('1');
      calc.inputDigit('2');
      calc.inputDigit('0');
      calc.setOperator('+');
      calc.inputDigit('3');
      calc.inputDigit('0');
      calc.equals();

      expect(calc.display, '150');
      expect(calc.tape.length, 1);
      expect(calc.tape.first.expression, '120 + 30');
      expect(calc.tape.first.result, 150.0);

      calc.setOperator('×');
      calc.inputDigit('2');
      calc.equals();
      expect(calc.display, '300');
      expect(calc.tape.length, 2);
      expect(calc.tape.first.expression, '150 × 2');
    });

    test('percent scales the operand for × and the accumulator for +', () {
      final mult = TapeCalculatorEngine();
      mult.inputDigit('2');
      mult.inputDigit('0');
      mult.inputDigit('0');
      mult.setOperator('×');
      mult.inputDigit('1');
      mult.inputDigit('0');
      mult.applyPercent();
      expect(mult.display, '0.1');
      mult.equals();
      expect(mult.display, '20');

      final add = TapeCalculatorEngine();
      add.inputDigit('2');
      add.inputDigit('0');
      add.inputDigit('0');
      add.setOperator('+');
      add.inputDigit('1');
      add.inputDigit('0');
      add.applyPercent();
      expect(add.display, '20');
      add.equals();
      expect(add.display, '220');
    });

    test('division by zero shows Error, skips the tape, and recovers', () {
      final calc = TapeCalculatorEngine();
      calc.inputDigit('8');
      calc.setOperator('÷');
      calc.inputDigit('0');
      calc.equals();
      expect(calc.display, TapeCalculatorEngine.errorDisplay);
      expect(calc.tape, isEmpty);

      calc.inputDigit('6');
      expect(calc.display, '6');
      calc.setOperator('×');
      calc.inputDigit('3');
      calc.equals();
      expect(calc.display, '18');
      expect(calc.tape.single.expression, '6 × 3');
    });
  });
}
