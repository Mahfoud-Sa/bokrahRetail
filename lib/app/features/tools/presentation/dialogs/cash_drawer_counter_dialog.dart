import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_cubit.dart';
import 'package:bokrah_retailer/app/features/tools/domain/calculators/accountant_calculators.dart';
import 'package:bokrah_retailer/app/features/tools/domain/entities/accountant_tool_type.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/accountant_tool_dialog_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Modal Cash Drawer / Shift Reconciliation Counter dialog.
///
/// Supports YER, SAR, and USD banknote/coin presets (auto-selecting the active
/// store currency when matched) and calculates counted total and variance.
class CashDrawerCounterDialog extends StatefulWidget {
  const CashDrawerCounterDialog({super.key});

  @override
  State<CashDrawerCounterDialog> createState() =>
      _CashDrawerCounterDialogState();
}

class _CashDrawerCounterDialogState extends State<CashDrawerCounterDialog> {
  String _selectedPreset = 'YER';
  final TextEditingController _expectedController = TextEditingController(
    text: '0',
  );
  final Map<double, TextEditingController> _countControllers = {};
  bool _initializedPreset = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedPreset) {
      _initializedPreset = true;
      String initialPreset = 'YER';
      try {
        final primaryCode = context
            .read<CurrencyCubit>()
            .state
            .primaryCurrency
            .code
            .toUpperCase();
        if (AccountantCalculators.denominationPresets.containsKey(
          primaryCode,
        )) {
          initialPreset = primaryCode;
        }
      } catch (_) {}
      _selectPreset(initialPreset, notify: false);
    }
  }

  void _selectPreset(String presetKey, {bool notify = true}) {
    for (final ctrl in _countControllers.values) {
      ctrl.dispose();
    }
    _countControllers.clear();
    _selectedPreset = presetKey;
    final denoms = AccountantCalculators.denominationPresets[presetKey] ?? [];
    for (final denom in denoms) {
      _countControllers[denom] = TextEditingController(text: '0');
    }
    if (notify) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _expectedController.dispose();
    for (final ctrl in _countControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _reset() {
    setState(() {
      _expectedController.text = '0';
      for (final ctrl in _countControllers.values) {
        ctrl.text = '0';
      }
    });
  }

  String _formatDenom(double d) {
    return d == d.truncateToDouble() ? d.toInt().toString() : d.toString();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    final denoms =
        AccountantCalculators.denominationPresets[_selectedPreset] ?? [];
    final lines = denoms.map((denom) {
      final count =
          int.tryParse(_countControllers[denom]?.text.trim() ?? '') ?? 0;
      return CashDenominationLine(denomination: denom, count: count);
    }).toList();

    final result = AccountantCalculators.calculateCashDrawer(
      lines: lines,
      expectedTotal: parseToolDouble(_expectedController.text),
    );

    final (statusLabel, statusColor) = switch (result.status) {
      CashVarianceStatus.balanced => (
        l10n.toolCashDrawerBalanced,
        colorScheme.primary,
      ),
      CashVarianceStatus.surplus => (
        l10n.toolCashDrawerSurplus,
        tokens['success']!,
      ),
      CashVarianceStatus.shortage => (
        l10n.toolCashDrawerShortage,
        colorScheme.error,
      ),
    };

    return AccountantToolDialogShell(
      dialogKey: const ValueKey('tool_dialog_cash_drawer'),
      icon: Icons.point_of_sale_rounded,
      title: l10n.toolCashDrawerCounter,
      subtitle: l10n.toolCashDrawerSubtitle,
      maxWidth: 640,
      maxHeight: 720,
      onReset: _reset,
      onCopyResult: () => copyToolResult(
        context,
        '$_selectedPreset — ${l10n.toolCashDrawerCounted}: ${formatToolAmount(result.countedTotal)}\n'
        '${l10n.toolCashDrawerExpected}: ${formatToolAmount(result.expectedTotal)}\n'
        '${l10n.toolCashDrawerVariance} ($statusLabel): ${formatToolAmount(result.variance)}\n'
        '${l10n.toolCashDrawerPieces}: ${result.totalPieces}',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Wrap(
                spacing: BkSpace.xs,
                children: AccountantCalculators.denominationPresets.keys.map((
                  code,
                ) {
                  return ChoiceChip(
                    label: Text(code),
                    selected: _selectedPreset == code,
                    onSelected: (_) => _selectPreset(code),
                  );
                }).toList(),
              ),
              const SizedBox(width: BkSpace.md),
              Expanded(
                child: ToolNumberField(
                  fieldKey: const ValueKey('cash_drawer_expected_field'),
                  controller: _expectedController,
                  label: l10n.toolCashDrawerExpected,
                  suffixText: _selectedPreset,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: BkSpace.md),
          ToolSummaryCard(
            child: Column(
              children: [
                ToolResultRow(
                  label: l10n.toolCashDrawerCounted,
                  value:
                      '${formatToolAmount(result.countedTotal)} $_selectedPreset',
                  emphasized: true,
                ),
                ToolResultRow(
                  label: '${l10n.toolCashDrawerVariance} ($statusLabel)',
                  value:
                      '${result.variance > 0 ? '+' : ''}${formatToolAmount(result.variance)} $_selectedPreset',
                  valueColor: statusColor,
                ),
                ToolResultRow(
                  label: l10n.toolCashDrawerPieces,
                  value: '${result.totalPieces}',
                ),
              ],
            ),
          ),
          const SizedBox(height: BkSpace.md),
          // Column headers
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: BkSpace.xs,
              vertical: BkSpace.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.toolCashDrawerDenomination,
                    style: TextStyle(
                      fontSize: BkFontSize.caption,
                      fontWeight: FontWeight.w700,
                      color: tokens['muted']!,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.toolCashDrawerCount,
                    style: TextStyle(
                      fontSize: BkFontSize.caption,
                      fontWeight: FontWeight.w700,
                      color: tokens['muted']!,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.toolCashDrawerSubtotal,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: BkFontSize.caption,
                      fontWeight: FontWeight.w700,
                      color: tokens['muted']!,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: tokens['border']!),
          const SizedBox(height: BkSpace.xs),
          for (final line in lines) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${_formatDenom(line.denomination)} $_selectedPreset',
                      style: TextStyle(
                        fontSize: BkFontSize.body,
                        fontWeight: FontWeight.w600,
                        color: tokens['text']!,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: ToolNumberField(
                      controller: _countControllers[line.denomination]!,
                      label: '×',
                      integerOnly: true,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      formatToolAmount(line.subtotal),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: BkFontSize.body,
                        fontWeight: FontWeight.w600,
                        color: tokens['text']!,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
