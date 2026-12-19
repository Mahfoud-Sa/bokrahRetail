import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/tools/domain/calculators/accountant_calculators.dart';
import 'package:bokrah_retailer/app/features/tools/domain/entities/accountant_tool_type.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/accountant_tool_dialog_shell.dart';
import 'package:flutter/material.dart';

/// Modal Depreciation & Break-Even Calculator dialog with two focused tabs:
/// 1. Fixed-asset depreciation schedule (Straight-Line & Double Declining).
/// 2. Break-even analysis (units, revenue, and target profit volume).
class DepreciationBreakEvenDialog extends StatefulWidget {
  const DepreciationBreakEvenDialog({super.key});

  @override
  State<DepreciationBreakEvenDialog> createState() =>
      _DepreciationBreakEvenDialogState();
}

class _DepreciationBreakEvenDialogState
    extends State<DepreciationBreakEvenDialog> {
  int _activeTab = 0;

  // Depreciation controllers
  DepreciationMethod _depMethod = DepreciationMethod.straightLine;
  final TextEditingController _assetCostController = TextEditingController(
    text: '12000',
  );
  final TextEditingController _salvageController = TextEditingController(
    text: '2000',
  );
  final TextEditingController _lifeYearsController = TextEditingController(
    text: '5',
  );

  // Break-even controllers
  final TextEditingController _fixedCostsController = TextEditingController(
    text: '10000',
  );
  final TextEditingController _sellingPriceController = TextEditingController(
    text: '50',
  );
  final TextEditingController _variableCostController = TextEditingController(
    text: '30',
  );
  final TextEditingController _targetProfitController = TextEditingController(
    text: '4000',
  );

  @override
  void dispose() {
    _assetCostController.dispose();
    _salvageController.dispose();
    _lifeYearsController.dispose();
    _fixedCostsController.dispose();
    _sellingPriceController.dispose();
    _variableCostController.dispose();
    _targetProfitController.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      if (_activeTab == 0) {
        _depMethod = DepreciationMethod.straightLine;
        _assetCostController.text = '12000';
        _salvageController.text = '2000';
        _lifeYearsController.text = '5';
      } else {
        _fixedCostsController.text = '10000';
        _sellingPriceController.text = '50';
        _variableCostController.text = '30';
        _targetProfitController.text = '4000';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final depResult = AccountantCalculators.calculateDepreciation(
      assetCost: parseToolDouble(_assetCostController.text),
      salvageValue: parseToolDouble(_salvageController.text),
      usefulLifeYears: int.tryParse(_lifeYearsController.text.trim()) ?? 0,
      method: _depMethod,
    );
    final beResult = AccountantCalculators.calculateBreakEven(
      fixedCosts: parseToolDouble(_fixedCostsController.text),
      sellingPricePerUnit: parseToolDouble(_sellingPriceController.text),
      variableCostPerUnit: parseToolDouble(_variableCostController.text),
      targetProfit: parseToolDouble(_targetProfitController.text),
    );

    return AccountantToolDialogShell(
      dialogKey: const ValueKey('tool_dialog_depreciation_breakeven'),
      icon: Icons.bar_chart_rounded,
      title: l10n.toolDepreciationBreakEven,
      subtitle: l10n.toolDepBeSubtitle,
      maxWidth: 680,
      maxHeight: 720,
      onReset: _reset,
      onCopyResult: _activeTab == 0
          ? (depResult.isValid
                ? () => copyToolResult(
                    context,
                    '${l10n.toolDepBase}: ${formatToolAmount(depResult.depreciableBase)}\n'
                    '${l10n.toolDepFirstYear}: ${formatToolAmount(depResult.firstYearDepreciation)}\n'
                    '${l10n.toolDepMonthlyAvg}: ${formatToolAmount(depResult.monthlyAverageDepreciation)}',
                  )
                : null)
          : (beResult.isViable
                ? () => copyToolResult(
                    context,
                    '${l10n.toolBeUnits}: ${formatToolAmount(beResult.breakEvenUnits)}\n'
                    '${l10n.toolBeRevenue}: ${formatToolAmount(beResult.breakEvenRevenue)}\n'
                    '${l10n.toolBeTargetUnits}: ${formatToolAmount(beResult.targetProfitUnits)}',
                  )
                : null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<int>(
            segments: [
              ButtonSegment<int>(
                value: 0,
                label: Text(l10n.toolTabDepreciation),
                icon: const Icon(Icons.trending_down_rounded, size: 16),
              ),
              ButtonSegment<int>(
                value: 1,
                label: Text(l10n.toolTabBreakEven),
                icon: const Icon(Icons.balance_rounded, size: 16),
              ),
            ],
            selected: {_activeTab},
            onSelectionChanged: (sel) => setState(() => _activeTab = sel.first),
          ),
          const SizedBox(height: BkSpace.lg),
          if (_activeTab == 0)
            _buildDepreciationTab(context, l10n, depResult)
          else
            _buildBreakEvenTab(context, l10n, beResult),
        ],
      ),
    );
  }

  Widget _buildDepreciationTab(
    BuildContext context,
    AppLocalizations l10n,
    DepreciationResult result,
  ) {
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<DepreciationMethod>(
          segments: [
            ButtonSegment(
              value: DepreciationMethod.straightLine,
              label: Text(l10n.toolDepMethodStraightLine),
            ),
            ButtonSegment(
              value: DepreciationMethod.decliningBalance,
              label: Text(l10n.toolDepMethodDeclining),
            ),
          ],
          selected: {_depMethod},
          onSelectionChanged: (sel) => setState(() => _depMethod = sel.first),
        ),
        const SizedBox(height: BkSpace.md),
        Row(
          children: [
            Expanded(
              child: ToolNumberField(
                fieldKey: const ValueKey('dep_cost_field'),
                controller: _assetCostController,
                label: l10n.toolDepAssetCost,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: BkSpace.md),
            Expanded(
              child: ToolNumberField(
                fieldKey: const ValueKey('dep_salvage_field'),
                controller: _salvageController,
                label: l10n.toolDepSalvageValue,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: BkSpace.md),
            Expanded(
              child: ToolNumberField(
                fieldKey: const ValueKey('dep_life_field'),
                controller: _lifeYearsController,
                label: l10n.toolDepUsefulLife,
                integerOnly: true,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: BkSpace.lg),
        if (!result.isValid)
          Text(
            l10n.toolDepInvalidInput,
            style: TextStyle(
              color: colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          )
        else ...[
          ToolSummaryCard(
            child: Column(
              children: [
                ToolResultRow(
                  label: l10n.toolDepBase,
                  value: formatToolAmount(result.depreciableBase),
                ),
                ToolResultRow(
                  label: l10n.toolDepFirstYear,
                  value: formatToolAmount(result.firstYearDepreciation),
                  emphasized: true,
                ),
                ToolResultRow(
                  label: l10n.toolDepMonthlyAvg,
                  value: formatToolAmount(result.monthlyAverageDepreciation),
                ),
              ],
            ),
          ),
          const SizedBox(height: BkSpace.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 36,
              dataRowMinHeight: 34,
              dataRowMaxHeight: 38,
              columnSpacing: 20,
              headingTextStyle: TextStyle(
                fontSize: BkFontSize.caption,
                fontWeight: FontWeight.w700,
                color: tokens['muted']!,
              ),
              columns: [
                DataColumn(label: Text(l10n.toolDepYear)),
                DataColumn(label: Text(l10n.toolDepOpening), numeric: true),
                DataColumn(label: Text(l10n.toolDepExpense), numeric: true),
                DataColumn(label: Text(l10n.toolDepAccumulated), numeric: true),
                DataColumn(label: Text(l10n.toolDepClosing), numeric: true),
              ],
              rows: result.schedule.take(30).map((row) {
                return DataRow(
                  cells: [
                    DataCell(Text('${row.year}')),
                    DataCell(Text(formatToolAmount(row.openingBookValue))),
                    DataCell(Text(formatToolAmount(row.depreciationExpense))),
                    DataCell(
                      Text(formatToolAmount(row.accumulatedDepreciation)),
                    ),
                    DataCell(Text(formatToolAmount(row.closingBookValue))),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBreakEvenTab(
    BuildContext context,
    AppLocalizations l10n,
    BreakEvenResult result,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ToolNumberField(
                fieldKey: const ValueKey('be_fixed_field'),
                controller: _fixedCostsController,
                label: l10n.toolBeFixedCosts,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: BkSpace.md),
            Expanded(
              child: ToolNumberField(
                fieldKey: const ValueKey('be_target_profit_field'),
                controller: _targetProfitController,
                label: l10n.toolBeTargetProfit,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: BkSpace.md),
        Row(
          children: [
            Expanded(
              child: ToolNumberField(
                fieldKey: const ValueKey('be_selling_field'),
                controller: _sellingPriceController,
                label: l10n.toolBeSellingPrice,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: BkSpace.md),
            Expanded(
              child: ToolNumberField(
                fieldKey: const ValueKey('be_variable_field'),
                controller: _variableCostController,
                label: l10n.toolBeVariableCost,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: BkSpace.lg),
        if (!result.isViable)
          Text(
            l10n.toolBeNotViable,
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
                  label: l10n.toolBeContributionMargin,
                  value:
                      '${formatToolAmount(result.contributionMarginPerUnit)} (${formatToolAmount(result.contributionMarginRatioPercent)}%)',
                ),
                const Divider(height: BkSpace.md),
                ToolResultRow(
                  label: l10n.toolBeUnits,
                  value: formatToolAmount(result.breakEvenUnits),
                  emphasized: true,
                ),
                ToolResultRow(
                  label: l10n.toolBeRevenue,
                  value: formatToolAmount(result.breakEvenRevenue),
                  emphasized: true,
                ),
                const Divider(height: BkSpace.md),
                ToolResultRow(
                  label: l10n.toolBeTargetUnits,
                  value: formatToolAmount(result.targetProfitUnits),
                ),
                ToolResultRow(
                  label: l10n.toolBeTargetRevenue,
                  value: formatToolAmount(result.targetProfitRevenue),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
