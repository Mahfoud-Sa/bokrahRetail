import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/cubits/sales_history_cubit.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/cubits/sales_history_state.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/widgets/sale_receipt_dialog.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class SalesHistoryPage extends StatelessWidget {
  final bool showAppBar;
  final SalesHistoryCubit? cubit;
  final VoidCallback? onOpenPos;

  const SalesHistoryPage({
    super.key,
    this.showAppBar = true,
    this.cubit,
    this.onOpenPos,
  });

  @override
  Widget build(BuildContext context) {
    if (cubit != null) {
      return BlocProvider<SalesHistoryCubit>.value(
        value: cubit!,
        child: _SalesHistoryView(showAppBar: showAppBar, onOpenPos: onOpenPos),
      );
    }

    return BlocProvider<SalesHistoryCubit>(
      create: (_) => singelton<SalesHistoryCubit>()..loadSales(),
      child: _SalesHistoryView(showAppBar: showAppBar, onOpenPos: onOpenPos),
    );
  }
}

class _SalesHistoryView extends StatefulWidget {
  final bool showAppBar;
  final VoidCallback? onOpenPos;

  const _SalesHistoryView({required this.showAppBar, this.onOpenPos});

  @override
  State<_SalesHistoryView> createState() => _SalesHistoryViewState();
}

class _SalesHistoryViewState extends State<_SalesHistoryView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  StoreEntity? _readActiveStore() {
    try {
      final storeState = context.read<StoreCubit>().state;
      if (storeState is StoreLoaded && storeState.hasStore) {
        return storeState.activeStore;
      }
    } catch (_) {}
    return null;
  }

  void _openPos() {
    if (widget.onOpenPos != null) {
      widget.onOpenPos!();
      return;
    }
    try {
      context.push('/pos');
    } catch (_) {}
  }

  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  Future<void> _showReceipt(SaleEntity sale) async {
    await showDialog<void>(
      context: context,
      builder: (_) => SaleReceiptDialog(sale: sale, store: _readActiveStore()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;

    final content = BlocBuilder<SalesHistoryCubit, SalesHistoryState>(
      builder: (context, state) {
        if (state is SalesHistoryInitial || state is SalesHistoryLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is SalesHistoryError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(state.message),
                const SizedBox(height: BkSpace.sm),
                FilledButton(
                  onPressed: () =>
                      context.read<SalesHistoryCubit>().loadSales(),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          );
        }

        final loaded = state as SalesHistoryLoaded;
        final filtered = loaded.filteredSales;

        return Padding(
          padding: const EdgeInsets.all(BkSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.salesHistoryTitle,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.salesHistorySubtitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: l10n.retry,
                    onPressed: () =>
                        context.read<SalesHistoryCubit>().loadSales(),
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  const SizedBox(width: BkSpace.sm),
                  FilledButton.icon(
                    onPressed: _openPos,
                    icon: const Icon(Icons.point_of_sale_outlined),
                    label: Text(l10n.salesHistoryOpenPos),
                  ),
                ],
              ),
              const SizedBox(height: BkSpace.md),

              // Summary KPI Cards
              LayoutBuilder(
                builder: (context, constraints) {
                  final cards = [
                    StatMetricCard(
                      title: l10n.salesHistoryTotalSales,
                      value: '${loaded.sales.length}',
                      icon: Icons.receipt_long_outlined,
                      style: StatMetricStyle(color: theme.colorScheme.primary),
                    ),
                    StatMetricCard(
                      title: l10n.salesHistoryTotalRevenue,
                      value:
                          '${loaded.totalRevenue.toStringAsFixed(2)} ${loaded.displayCurrency}',
                      icon: Icons.payments_outlined,
                      style: StatMetricStyle(color: tokens['success']!),
                    ),
                    StatMetricCard(
                      title: l10n.salesHistoryItemsSold,
                      value: '${loaded.totalUnitsSold}',
                      icon: Icons.shopping_bag_outlined,
                      style: StatMetricStyle(color: tokens['info']!),
                    ),
                  ];

                  if (constraints.maxWidth >= 700) {
                    return Row(
                      children: [
                        for (var i = 0; i < cards.length; i++) ...[
                          Expanded(child: cards[i]),
                          if (i != cards.length - 1)
                            const SizedBox(width: BkSpace.sm),
                        ],
                      ],
                    );
                  }

                  return Column(
                    children: [
                      for (var i = 0; i < cards.length; i++) ...[
                        cards[i],
                        if (i != cards.length - 1)
                          const SizedBox(height: BkSpace.sm),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: BkSpace.md),

              // Search Field
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: l10n.salesHistorySearchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: loaded.searchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            context.read<SalesHistoryCubit>().setSearchQuery(
                              '',
                            );
                          },
                          icon: const Icon(Icons.clear),
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(BkRadius.md),
                  ),
                  isDense: true,
                ),
                onChanged: (v) =>
                    context.read<SalesHistoryCubit>().setSearchQuery(v),
              ),
              const SizedBox(height: BkSpace.md),

              // Sales List
              Expanded(
                child: loaded.sales.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 56,
                              color: theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: BkSpace.sm),
                            Text(
                              l10n.salesHistoryEmptyTitle,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: BkSpace.xs),
                            Text(
                              l10n.salesHistoryEmptySubtitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: BkSpace.md),
                            FilledButton.icon(
                              onPressed: _openPos,
                              icon: const Icon(Icons.point_of_sale_outlined),
                              label: Text(l10n.salesHistoryOpenPos),
                            ),
                          ],
                        ),
                      )
                    : filtered.isEmpty
                    ? Center(
                        child: Text(
                          l10n.salesHistoryNoMatches,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: BkSpace.sm),
                        itemBuilder: (context, index) {
                          final sale = filtered[index];
                          return Card(
                            margin: EdgeInsets.zero,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(BkRadius.md),
                              side: BorderSide(color: theme.dividerColor),
                            ),
                            child: ListTile(
                              onTap: () => _showReceipt(sale),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: BkSpace.md,
                                vertical: BkSpace.xs,
                              ),
                              leading: CircleAvatar(
                                backgroundColor: theme.colorScheme.primary
                                    .withValues(alpha: 0.1),
                                child: Icon(
                                  Icons.receipt_outlined,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              title: Row(
                                children: [
                                  Text(
                                    sale.receiptNumber,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: BkSpace.sm),
                                  Chip(
                                    label: Text(l10n.posPaymentCash),
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                  ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  [
                                    _formatDate(sale.createdAt),
                                    '${sale.totalItemsCount} ${l10n.posItemsCountLabel}',
                                    if ((sale.customerName ?? '').isNotEmpty)
                                      sale.customerName!,
                                  ].join(' · '),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${sale.total.toStringAsFixed(2)} ${sale.currencyCode}',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  const SizedBox(width: BkSpace.sm),
                                  TextButton(
                                    onPressed: () => _showReceipt(sale),
                                    child: Text(l10n.salesHistoryViewReceipt),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );

    if (!widget.showAppBar) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.salesHistoryTitle)),
      body: content,
    );
  }
}
