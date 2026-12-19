import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/tools/domain/calculators/accountant_calculators.dart';
import 'package:bokrah_retailer/app/features/tools/domain/entities/accountant_tool_type.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/accountant_tool_dialog_shell.dart';
import 'package:flutter/material.dart';

/// Modal Profit Margin & Markup Calculator dialog.
class ProfitMarginCalculatorDialog extends StatefulWidget {
  const ProfitMarginCalculatorDialog({super.key});

  @override
  State<ProfitMarginCalculatorDialog> createState() =>
      _ProfitMarginCalculatorDialogState();
}

class _ProfitMarginCalculatorDialogState
    extends State<ProfitMarginCalculatorDialog> {
  ProfitMarginMode _mode = ProfitMarginMode.fromCostAndPrice;
  final TextEditingController _costController = TextEditingController(
    text: '80',
  );
  final TextEditingController _sellingController = TextEditingController(
    text: '100',
  );
  final TextEditingController _targetPercentController = TextEditingController(
    text: '25',
  );
  final TextEditingController _quantityController = TextEditingController(
    text: '1',
  );

  @override
  void dispose() {
    _costController.dispose();
    _sellingController.dispose();
    _targetPercentController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _mode = ProfitMarginMode.fromCostAndPrice;
      _costController.text = '80';
      _sellingController.text = '100';
      _targetPercentController.text = '25';
      _quantityController.text = '1';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final result = AccountantCalculators.calculateProfitMargin(
      mode: _mode,
      costPrice: parseToolDouble(_costController.text),
      sellingPrice: parseToolDouble(_sellingController.text),
      targetPercent: parseToolDouble(_targetPercentController.text),
      quantity: parseToolDouble(_quantityController.text, fallback: 1),
    );

    return AccountantToolDialogShell(
      dialogKey: const ValueKey('tool_dialog_profit_margin'),
      icon: Icons.trending_up_rounded,
      title: l10n.toolProfitMargin,
      subtitle: l10n.toolMarginSubtitle,
      onReset: _reset,
      onCopyResult: result.isValid
          ? () => copyToolResult(
              context,
              '${l10n.toolMarginSellingPrice}: ${formatToolAmount(result.sellingPrice)}\n'
              '${l10n.toolMarginUnitProfit}: ${formatToolAmount(result.unitProfit)}\n'
              '${l10n.toolMarginPercent}: ${formatToolAmount(result.marginPercent)}%\n'
              '${l10n.toolMarkupPercent}: ${formatToolAmount(result.markupPercent)}%\n'
              '${l10n.toolMarginTotalProfit}: ${formatToolAmount(result.totalProfit)}',
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<ProfitMarginMode>(
            segments: [
              ButtonSegment<ProfitMarginMode>(
                value: ProfitMarginMode.fromCostAndPrice,
                label: Text(l10n.toolMarginModeFromPrice),
              ),
              ButtonSegment<ProfitMarginMode>(
                value: ProfitMarginMode.fromTargetMargin,
                label: Text(l10n.toolMarginModeTargetMargin),
              ),
              ButtonSegment<ProfitMarginMode>(
                value: ProfitMarginMode.fromTargetMarkup,
                label: Text(l10n.toolMarginModeTargetMarkup),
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
                child: ToolNumberField(
                  fieldKey: const ValueKey('margin_cost_field'),
                  controller: _costController,
                  label: l10n.toolMarginCostPrice,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: BkSpace.md),
              if (_mode == ProfitMarginMode.fromCostAndPrice)
                Expanded(
                  child: ToolNumberField(
                    fieldKey: const ValueKey('margin_selling_field'),
                    controller: _sellingController,
                    label: l10n.toolMarginSellingPrice,
                    onChanged: (_) => setState(() {}),
                  ),
                )
              else
                Expanded(
                  child: ToolNumberField(
                    fieldKey: const ValueKey('margin_target_field'),
                    controller: _targetPercentController,
                    label: l10n.toolMarginTargetPercent,
                    suffixText: '%',
                    onChanged: (_) => setState(() {}),
                  ),
                ),
            ],
          ),
          const SizedBox(height: BkSpace.md),
          ToolNumberField(
            fieldKey: const ValueKey('margin_qty_field'),
            controller: _quantityController,
            label: l10n.toolMarginQuantity,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: BkSpace.lg),
          if (!result.isValid)
            Text(
              l10n.toolMarginInvalidTarget,
              style: TextStyle(
                color: colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            )
          else
            ToolSummaryCard(
              child: Column(
                children: [
                  ToolResultRow(
                    label: l10n.toolMarginSellingPrice,
                    value: formatToolAmount(result.sellingPrice),
                    emphasized: _mode != ProfitMarginMode.fromCostAndPrice,
                  ),
                  ToolResultRow(
                    label: l10n.toolMarginUnitProfit,
                    value: formatToolAmount(result.unitProfit),
                    valueColor: result.unitProfit < 0
                        ? colorScheme.error
                        : null,
                  ),
                  ToolResultRow(
                    label: l10n.toolMarginPercent,
                    value: '${formatToolAmount(result.marginPercent)}%',
                  ),
                  ToolResultRow(
                    label: l10n.toolMarkupPercent,
                    value: '${formatToolAmount(result.markupPercent)}%',
                  ),
                  const Divider(height: BkSpace.md),
                  ToolResultRow(
                    label: l10n.toolMarginTotalProfit,
                    value: formatToolAmount(result.totalProfit),
                    emphasized: true,
                    valueColor: result.totalProfit < 0
                        ? colorScheme.error
                        : null,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
