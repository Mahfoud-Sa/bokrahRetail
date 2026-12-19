import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/tools/domain/calculators/accountant_calculators.dart';
import 'package:bokrah_retailer/app/features/tools/domain/entities/accountant_tool_type.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/accountant_tool_dialog_shell.dart';
import 'package:flutter/material.dart';

class _EditableDiscountStep {
  DiscountStepType type;
  final TextEditingController controller;

  _EditableDiscountStep({required this.type, String initialValue = '10'})
    : controller = TextEditingController(text: initialValue);

  void dispose() => controller.dispose();
}

/// Modal Discount & Net Price Calculator supporting stacked percentage and
/// fixed-amount discounts plus optional VAT.
class DiscountCalculatorDialog extends StatefulWidget {
  const DiscountCalculatorDialog({super.key});

  @override
  State<DiscountCalculatorDialog> createState() =>
      _DiscountCalculatorDialogState();
}

class _DiscountCalculatorDialogState extends State<DiscountCalculatorDialog> {
  final TextEditingController _priceController = TextEditingController(
    text: '500',
  );
  final TextEditingController _quantityController = TextEditingController(
    text: '1',
  );
  final TextEditingController _vatRateController = TextEditingController(
    text: '15',
  );
  final List<_EditableDiscountStep> _steps = [
    _EditableDiscountStep(
      type: DiscountStepType.percentage,
      initialValue: '10',
    ),
  ];

  @override
  void dispose() {
    _priceController.dispose();
    _quantityController.dispose();
    _vatRateController.dispose();
    for (final step in _steps) {
      step.dispose();
    }
    super.dispose();
  }

  void _addStep() {
    setState(() {
      _steps.add(
        _EditableDiscountStep(
          type: DiscountStepType.percentage,
          initialValue: '5',
        ),
      );
    });
  }

  void _removeStep(int index) {
    if (_steps.length <= 1) return;
    setState(() {
      final removed = _steps.removeAt(index);
      removed.dispose();
    });
  }

  void _reset() {
    for (final step in _steps) {
      step.dispose();
    }
    setState(() {
      _priceController.text = '500';
      _quantityController.text = '1';
      _vatRateController.text = '15';
      _steps
        ..clear()
        ..add(
          _EditableDiscountStep(
            type: DiscountStepType.percentage,
            initialValue: '10',
          ),
        );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final discountSteps = _steps
        .map(
          (s) => DiscountStep(
            type: s.type,
            value: parseToolDouble(s.controller.text),
          ),
        )
        .toList();

    final result = AccountantCalculators.calculateDiscount(
      unitPrice: parseToolDouble(_priceController.text),
      quantity: parseToolDouble(_quantityController.text, fallback: 1),
      discounts: discountSteps,
      vatRatePercent: parseToolDouble(_vatRateController.text),
    );

    return AccountantToolDialogShell(
      dialogKey: const ValueKey('tool_dialog_discount'),
      icon: Icons.local_offer_outlined,
      title: l10n.toolDiscountCalculator,
      subtitle: l10n.toolDiscountSubtitle,
      onReset: _reset,
      onCopyResult: () => copyToolResult(
        context,
        '${l10n.toolDiscountGrossSubtotal}: ${formatToolAmount(result.grossSubtotal)}\n'
        '${l10n.toolDiscountTotalSaved}: ${formatToolAmount(result.totalDiscount)} (${formatToolAmount(result.effectiveDiscountPercent)}%)\n'
        '${l10n.toolDiscountNetBeforeVat}: ${formatToolAmount(result.netBeforeVat)}\n'
        '${l10n.toolVatTaxAmount}: ${formatToolAmount(result.vatAmount)}\n'
        '${l10n.toolDiscountFinalTotal}: ${formatToolAmount(result.finalTotal)}',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: ToolNumberField(
                  fieldKey: const ValueKey('discount_price_field'),
                  controller: _priceController,
                  label: l10n.toolDiscountUnitPrice,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: BkSpace.md),
              Expanded(
                flex: 2,
                child: ToolNumberField(
                  fieldKey: const ValueKey('discount_qty_field'),
                  controller: _quantityController,
                  label: l10n.toolMarginQuantity,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: BkSpace.md),
              Expanded(
                flex: 2,
                child: ToolNumberField(
                  fieldKey: const ValueKey('discount_vat_field'),
                  controller: _vatRateController,
                  label: l10n.toolVatRateLabel,
                  suffixText: '%',
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: BkSpace.md),
          for (var i = 0; i < _steps.length; i++) ...[
            if (i > 0) const SizedBox(height: BkSpace.sm),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<DiscountStepType>(
                    key: ValueKey('discount_type_${i}_${_steps[i].type}'),
                    initialValue: _steps[i].type,
                    isExpanded: true,
                    isDense: true,
                    decoration: InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(BkRadius.md),
                      ),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: DiscountStepType.percentage,
                        child: Text(l10n.toolDiscountPercentType),
                      ),
                      DropdownMenuItem(
                        value: DiscountStepType.fixedAmount,
                        child: Text(l10n.toolDiscountFixedType),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _steps[i].type = value);
                      }
                    },
                  ),
                ),
                const SizedBox(width: BkSpace.sm),
                Expanded(
                  flex: 2,
                  child: ToolNumberField(
                    controller: _steps[i].controller,
                    label: '${l10n.toolDiscountAddStep} #${i + 1}',
                    suffixText: _steps[i].type == DiscountStepType.percentage
                        ? '%'
                        : null,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                if (_steps.length > 1)
                  IconButton(
                    onPressed: () => _removeStep(i),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  ),
              ],
            ),
          ],
          const SizedBox(height: BkSpace.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: _addStep,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.toolDiscountAddStep),
            ),
          ),
          const SizedBox(height: BkSpace.md),
          ToolSummaryCard(
            child: Column(
              children: [
                ToolResultRow(
                  label: l10n.toolDiscountGrossSubtotal,
                  value: formatToolAmount(result.grossSubtotal),
                ),
                ToolResultRow(
                  label:
                      '${l10n.toolDiscountTotalSaved} (${formatToolAmount(result.effectiveDiscountPercent)}%)',
                  value: '-${formatToolAmount(result.totalDiscount)}',
                ),
                ToolResultRow(
                  label: l10n.toolDiscountNetBeforeVat,
                  value: formatToolAmount(result.netBeforeVat),
                ),
                ToolResultRow(
                  label: l10n.toolVatTaxAmount,
                  value: formatToolAmount(result.vatAmount),
                ),
                const Divider(height: BkSpace.md),
                ToolResultRow(
                  label: l10n.toolDiscountFinalTotal,
                  value: formatToolAmount(result.finalTotal),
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
