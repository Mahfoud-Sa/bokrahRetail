import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/cubits/purchase_invoices_cubit.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/cubits/purchase_invoices_state.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/pages/create_purchase_invoice_page.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/widgets/purchase_invoice_details_dialog.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/repositories/suppliers_repository.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PurchaseInvoicesPage extends StatelessWidget {
  final bool showAppBar;
  final PurchaseInvoicesCubit? cubit;
  final SuppliersRepository? suppliersRepository;

  const PurchaseInvoicesPage({
    super.key,
    this.showAppBar = true,
    this.cubit,
    this.suppliersRepository,
  });

  @override
  Widget build(BuildContext context) {
    if (cubit != null) {
      return BlocProvider<PurchaseInvoicesCubit>.value(
        value: cubit!,
        child: _PurchaseInvoicesView(
          showAppBar: showAppBar,
          suppliersRepository: suppliersRepository,
        ),
      );
    }

    return BlocProvider<PurchaseInvoicesCubit>(
      create: (_) => singelton<PurchaseInvoicesCubit>()..loadInvoices(),
      child: _PurchaseInvoicesView(
        showAppBar: showAppBar,
        suppliersRepository: suppliersRepository,
      ),
    );
  }
}

class _PurchaseInvoicesView extends StatefulWidget {
  final bool showAppBar;
  final SuppliersRepository? suppliersRepository;

  const _PurchaseInvoicesView({
    required this.showAppBar,
    this.suppliersRepository,
  });

  @override
  State<_PurchaseInvoicesView> createState() => _PurchaseInvoicesViewState();
}

class _PurchaseInvoicesViewState extends State<_PurchaseInvoicesView> {
  final TextEditingController _searchController = TextEditingController();
  List<SupplierEntity> _suppliers = const [];

  SuppliersRepository? get _suppliersRepo =>
      widget.suppliersRepository ??
      (singelton.isRegistered<SuppliersRepository>()
          ? singelton<SuppliersRepository>()
          : null);

  @override
  void initState() {
    super.initState();
    _loadSuppliers();
  }

  Future<void> _loadSuppliers() async {
    final repo = _suppliersRepo;
    if (repo == null) return;
    try {
      final list = await repo.getAllSuppliers();
      if (!mounted) return;
      setState(() => _suppliers = list);
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  String _statusLabel(AppLocalizations l10n, PurchasePaymentStatus status) {
    switch (status) {
      case PurchasePaymentStatus.paid:
        return l10n.purchaseStatusPaid;
      case PurchasePaymentStatus.unpaid:
        return l10n.purchaseStatusUnpaid;
      case PurchasePaymentStatus.partial:
        return l10n.purchaseStatusPartial;
    }
  }

  Future<void> _openCreatePage() async {
    final created = await Navigator.of(context).push<PurchaseInvoiceEntity>(
      MaterialPageRoute(
        builder: (_) => CreatePurchaseInvoicePage(
          suppliersRepository: widget.suppliersRepository,
        ),
      ),
    );
    if (!mounted) return;
    await _loadSuppliers();
    if (created != null && mounted) {
      await context.read<PurchaseInvoicesCubit>().loadInvoices();
    }
  }

  Future<void> _showDetails(PurchaseInvoiceEntity invoice) async {
    await showDialog<void>(
      context: context,
      builder: (_) => PurchaseInvoiceDetailsDialog(invoice: invoice),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;

    final content = BlocBuilder<PurchaseInvoicesCubit, PurchaseInvoicesState>(
      builder: (context, state) {
        if (state is PurchaseInvoicesInitial ||
            state is PurchaseInvoicesLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is PurchaseInvoicesError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(state.message),
                const SizedBox(height: BkSpace.sm),
                FilledButton(
                  onPressed: () =>
                      context.read<PurchaseInvoicesCubit>().loadInvoices(),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          );
        }

        final loaded = state as PurchaseInvoicesLoaded;
        final filtered = loaded.filteredInvoices;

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
                          l10n.purchaseInvoicesTitle,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.purchaseInvoicesSubtitle,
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
                        context.read<PurchaseInvoicesCubit>().loadInvoices(),
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  const SizedBox(width: BkSpace.sm),
                  FilledButton.icon(
                    onPressed: _openCreatePage,
                    icon: const Icon(Icons.add),
                    label: Text(l10n.purchaseNewInvoice),
                  ),
                ],
              ),
              const SizedBox(height: BkSpace.md),

              // KPI Cards
              LayoutBuilder(
                builder: (context, constraints) {
                  final cards = [
                    StatMetricCard(
                      title: l10n.purchaseTotalInvoices,
                      value: '${loaded.invoices.length}',
                      icon: Icons.description_outlined,
                      style: StatMetricStyle(color: theme.colorScheme.primary),
                    ),
                    StatMetricCard(
                      title: l10n.purchaseTotalSpent,
                      value:
                          '${loaded.totalSpent.toStringAsFixed(2)} ${loaded.displayCurrency}',
                      icon: Icons.account_balance_wallet_outlined,
                      style: StatMetricStyle(color: tokens['warning']!),
                    ),
                    StatMetricCard(
                      title: l10n.purchaseTotalUnits,
                      value: '${loaded.totalUnitsReceived}',
                      icon: Icons.inventory_2_outlined,
                      style: StatMetricStyle(color: tokens['success']!),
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

              // Search & Supplier Filter
              LayoutBuilder(
                builder: (context, constraints) {
                  final isArabic =
                      Localizations.localeOf(context).languageCode == 'ar';
                  final validSelectedSupplierId =
                      loaded.selectedSupplierId != null &&
                          _suppliers.any(
                            (s) => s.id == loaded.selectedSupplierId,
                          )
                      ? loaded.selectedSupplierId
                      : null;

                  final searchField = TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: l10n.purchaseSearchHint,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: loaded.searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                context
                                    .read<PurchaseInvoicesCubit>()
                                    .setSearchQuery('');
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
                        context.read<PurchaseInvoicesCubit>().setSearchQuery(v),
                  );

                  if (_suppliers.isEmpty) {
                    return searchField;
                  }

                  final supplierFilter = DropdownButtonFormField<int?>(
                    key: const ValueKey('purchase_supplier_filter_dropdown'),
                    initialValue: validSelectedSupplierId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: l10n.purchaseSupplierFilterLabel,
                      prefixIcon: const Icon(
                        Icons.local_shipping_outlined,
                        size: 18,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(BkRadius.md),
                      ),
                    ),
                    items: [
                      DropdownMenuItem<int?>(
                        value: null,
                        child: Text(
                          l10n.purchaseFilterAllSuppliers,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      for (final supplier in _suppliers)
                        if (supplier.id != null)
                          DropdownMenuItem<int?>(
                            value: supplier.id,
                            child: Text(
                              supplier.localizedName(isArabic),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                    ],
                    onChanged: (v) => context
                        .read<PurchaseInvoicesCubit>()
                        .setSupplierFilter(v),
                  );

                  if (constraints.maxWidth >= 640) {
                    return Row(
                      children: [
                        Expanded(child: searchField),
                        const SizedBox(width: BkSpace.sm),
                        SizedBox(width: 260, child: supplierFilter),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      searchField,
                      const SizedBox(height: BkSpace.sm),
                      supplierFilter,
                    ],
                  );
                },
              ),
              const SizedBox(height: BkSpace.md),

              // Invoices List
              Expanded(
                child: loaded.invoices.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.inventory_outlined,
                              size: 56,
                              color: theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: BkSpace.sm),
                            Text(
                              l10n.purchaseEmptyTitle,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: BkSpace.xs),
                            Text(
                              l10n.purchaseEmptySubtitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: BkSpace.md),
                            FilledButton.icon(
                              onPressed: _openCreatePage,
                              icon: const Icon(Icons.add),
                              label: Text(l10n.purchaseNewInvoice),
                            ),
                          ],
                        ),
                      )
                    : filtered.isEmpty
                    ? Center(
                        child: Text(
                          l10n.purchaseNoMatches,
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
                          final invoice = filtered[index];
                          return Card(
                            margin: EdgeInsets.zero,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(BkRadius.md),
                              side: BorderSide(color: theme.dividerColor),
                            ),
                            child: ListTile(
                              onTap: () => _showDetails(invoice),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: BkSpace.md,
                                vertical: BkSpace.xs,
                              ),
                              leading: CircleAvatar(
                                backgroundColor: theme.colorScheme.primary
                                    .withValues(alpha: 0.1),
                                child: Icon(
                                  Icons.local_shipping_outlined,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              title: Row(
                                children: [
                                  Text(
                                    invoice.invoiceNumber,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: BkSpace.sm),
                                  Flexible(
                                    child: Text(
                                      invoice.supplierName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                  const SizedBox(width: BkSpace.sm),
                                  Chip(
                                    label: Text(
                                      _statusLabel(l10n, invoice.paymentStatus),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                  ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  [
                                    _formatDate(invoice.createdAt),
                                    invoice.warehouseName,
                                    '${invoice.totalUnitsCount} ${l10n.posItemsCountLabel}',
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
                                    '${invoice.total.toStringAsFixed(2)} ${invoice.currencyCode}',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  const SizedBox(width: BkSpace.sm),
                                  TextButton(
                                    onPressed: () => _showDetails(invoice),
                                    child: Text(l10n.purchaseViewDetails),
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
      appBar: AppBar(title: Text(l10n.purchaseInvoicesTitle)),
      body: content,
    );
  }
}
