import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/tools/domain/calculators/accountant_calculators.dart';
import 'package:bokrah_retailer/app/features/tools/domain/entities/accountant_tool_type.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/accountant_tool_dialog_shell.dart';
import 'package:flutter/material.dart';

/// Modal VAT / Tax Calculator dialog supporting exclusive (add VAT) and
/// inclusive (extract VAT) calculations with quick rate presets (15%, 5%, 10%, 0%).
class VatCalculatorDialog extends StatefulWidget {
  const VatCalculatorDialog({super.key});

  @override
  State<VatCalculatorDialog> createState() => _VatCalculatorDialogState();
}

class _VatCalculatorDialogState extends State<VatCalculatorDialog> {
  static const List<double> _ratePresets = [15, 5, 10, 0];

  VatCalculationMode _mode = VatCalculationMode.exclusive;
  final TextEditingController _amountController = TextEditingController(
    text: '1000',
  );
  final TextEditingController _rateController = TextEditingController(
    text: '15',
  );

  @override
  void dispose() {
    _amountController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _mode = VatCalculationMode.exclusive;
      _amountController.text = '1000';
      _rateController.text = '15';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final amount = parseToolDouble(_amountController.text);
    final rate = parseToolDouble(_rateController.text, fallback: 15);
    final result = AccountantCalculators.calculateVat(
      amount: amount,
      vatRatePercent: rate,
      mode: _mode,
    );

    return AccountantToolDialogShell(
      dialogKey: const ValueKey('tool_dialog_vat'),
      icon: Icons.percent_rounded,
      title: l10n.toolVatCalculator,
      subtitle: l10n.toolVatSubtitle,
      onReset: _reset,
      onCopyResult: () => copyToolResult(
        context,
        '${l10n.toolVatNetAmount}: ${formatToolAmount(result.netAmount)}\n'
        '${l10n.toolVatTaxAmount} (${result.vatRatePercent}%): ${formatToolAmount(result.vatAmount)}\n'
        '${l10n.toolVatGrossAmount}: ${formatToolAmount(result.grossAmount)}',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<VatCalculationMode>(
            segments: [
              ButtonSegment<VatCalculationMode>(
                value: VatCalculationMode.exclusive,
                label: Text(l10n.toolVatModeExclusive),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
              ),
              ButtonSegment<VatCalculationMode>(
                value: VatCalculationMode.inclusive,
                label: Text(l10n.toolVatModeInclusive),
                icon: const Icon(Icons.remove_circle_outline_rounded, size: 16),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) {
              setState(() => _mode = selection.first);
            },
          ),
          const SizedBox(height: BkSpace.lg),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: ToolNumberField(
                  fieldKey: const ValueKey('vat_amount_field'),
                  controller: _amountController,
                  label: l10n.toolVatAmountLabel,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: BkSpace.md),
              Expanded(
                flex: 2,
                child: ToolNumberField(
                  fieldKey: const ValueKey('vat_rate_field'),
                  controller: _rateController,
                  label: l10n.toolVatRateLabel,
                  suffixText: '%',
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: BkSpace.sm),
          Wrap(
            spacing: BkSpace.xs,
            runSpacing: BkSpace.xs,
            children: _ratePresets.map((preset) {
              final selected = (rate - preset).abs() < 0.001;
              return ChoiceChip(
                label: Text('${preset.toInt()}%'),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _rateController.text = preset.toInt().toString();
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: BkSpace.lg),
          ToolSummaryCard(
            child: Column(
              children: [
                ToolResultRow(
                  label: l10n.toolVatNetAmount,
                  value: formatToolAmount(result.netAmount),
                ),
                ToolResultRow(
                  label: '${l10n.toolVatTaxAmount} (${result.vatRatePercent}%)',
                  value: formatToolAmount(result.vatAmount),
                ),
                const Divider(height: BkSpace.md),
                ToolResultRow(
                  label: l10n.toolVatGrossAmount,
                  value: formatToolAmount(result.grossAmount),
                  emphasized: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
