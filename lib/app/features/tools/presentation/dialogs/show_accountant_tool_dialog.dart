import 'package:bokrah_retailer/app/features/tools/domain/entities/accountant_tool_type.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/cash_drawer_counter_dialog.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/calendar_tool_dialog.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/currency_converter_dialog.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/depreciation_breakeven_dialog.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/discount_calculator_dialog.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/profit_margin_calculator_dialog.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/tape_calculator_dialog.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/vat_calculator_dialog.dart';
import 'package:flutter/material.dart';

/// Opens the modal dialog for [tool] over the active screen while preserving
/// the ambient [Directionality] (RTL for Arabic, LTR for English).
Future<void> showAccountantToolDialog(
  BuildContext context,
  AccountantToolType tool,
) {
  final direction = Directionality.of(context);
  final Widget dialog = switch (tool) {
    AccountantToolType.vatCalculator => const VatCalculatorDialog(),
    AccountantToolType.profitMargin => const ProfitMarginCalculatorDialog(),
    AccountantToolType.discountCalculator => const DiscountCalculatorDialog(),
    AccountantToolType.cashDrawerCounter => const CashDrawerCounterDialog(),
    AccountantToolType.currencyConverter => const CurrencyConverterDialog(),
    AccountantToolType.tapeCalculator => const TapeCalculatorDialog(),
    AccountantToolType.depreciationBreakEven =>
      const DepreciationBreakEvenDialog(),
    AccountantToolType.calendar => const CalendarToolDialog(),
  };

  return showDialog<void>(
    context: context,
    builder: (_) => Directionality(textDirection: direction, child: dialog),
  );
}
