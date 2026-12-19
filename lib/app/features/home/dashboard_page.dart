import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/home/dashboard_cubit.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/currency_context_extension.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/sale_usecases.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DashboardCubit(
        getSales: singelton<GetAllSalesUseCase>(),
        getPurchases: singelton<GetAllPurchaseInvoicesUseCase>(),
        itemsService: singelton<ItemsService>(),
      )..load(),
      child: const _DashboardView(),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  String _money(num amount, String currency) =>
      '${NumberFormat('#,##0.##').format(amount)} $currency';

  String _moneyTotals(Map<String, double> totals, String emptyCurrency) {
    if (totals.isEmpty) return _money(0, emptyCurrency);
    final entries = totals.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return entries.map((entry) => _money(entry.value, entry.key)).join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        if (state is DashboardLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is DashboardError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.dashboardLoadFailed),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => context.read<DashboardCubit>().load(),
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.retry),
                ),
              ],
            ),
          );
        }
        if (state is! DashboardLoaded) return const SizedBox.shrink();

        return LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1120
                ? 4
                : constraints.maxWidth >= 720
                ? 2
                : 1;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 8,
                    children: [
                      Text(
                        l10n.dashboardTitle,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DropdownButton<DashboardPeriod>(
                            value: state.period,
                            onChanged: (period) {
                              if (period != null) {
                                context.read<DashboardCubit>().selectPeriod(
                                  period,
                                );
                              }
                            },
                            items: [
                              DropdownMenuItem(
                                value: DashboardPeriod.today,
                                child: Text(l10n.dashboardPeriodToday),
                              ),
                              DropdownMenuItem(
                                value: DashboardPeriod.last7Days,
                                child: Text(l10n.dashboardPeriod7Days),
                              ),
                              DropdownMenuItem(
                                value: DashboardPeriod.thisMonth,
                                child: Text(l10n.dashboardPeriodThisMonth),
                              ),
                              DropdownMenuItem(
                                value: DashboardPeriod.allTime,
                                child: Text(l10n.dashboardPeriodAllTime),
                              ),
                            ],
                          ),
                          IconButton(
                            tooltip: l10n.dashboardRefresh,
                            onPressed: () =>
                                context.read<DashboardCubit>().load(),
                            icon: const Icon(Icons.refresh),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  GridView.count(
                    crossAxisCount: columns,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: columns == 1 ? 3.3 : 2.1,
                    children: [
                      _MetricCard(
                        title: l10n.dashboardSalesTotal,
                        value: _moneyTotals(
                          state.salesTotalsByCurrency,
                          state.currencyCode,
                        ),
                        note: l10n.dashboardRecordedSalesNote,
                        icon: Icons.point_of_sale_outlined,
                        color: colors.primary,
                      ),
                      _MetricCard(
                        title: l10n.dashboardPurchaseTotal,
                        value: _moneyTotals(
                          state.purchasesTotalsByCurrency,
                          state.currencyCode,
                        ),
                        note: l10n.dashboardRecordedPurchasesNote,
                        icon: Icons.shopping_bag_outlined,
                        color: colors.tertiary,
                      ),
                      _MetricCard(
                        title: l10n.dashboardUnitsSold,
                        value: NumberFormat('#,##0').format(state.unitsSold),
                        note: l10n.dashboardUnitsSoldNote,
                        icon: Icons.inventory_2_outlined,
                        color: colors.secondary,
                      ),
                      _MetricCard(
                        title: l10n.dashboardInventoryCostEstimate,
                        value: _money(
                          state.estimatedInventoryCost,
                          context.primaryCurrencyCode,
                        ),
                        note: l10n.dashboardInventoryEstimateNote,
                        icon: Icons.warehouse_outlined,
                        color: colors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.dashboardAccountingDisclaimer,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String note;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.note,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    note,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
