import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:bokrah_retailer/app/features/suppliers/presentation/cubits/suppliers_cubit.dart';
import 'package:bokrah_retailer/app/features/suppliers/presentation/cubits/suppliers_state.dart';
import 'package:bokrah_retailer/app/features/suppliers/presentation/supplier_access.dart';
import 'package:bokrah_retailer/app/features/suppliers/presentation/widgets/add_edit_supplier_dialog.dart';
import 'package:bokrah_retailer/app/features/suppliers/presentation/widgets/supplier_card.dart';
import 'package:bokrah_retailer/app/features/suppliers/presentation/widgets/supplier_details_dialog.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SuppliersPage extends StatelessWidget {
  final bool showAppBar;
  final SuppliersCubit? cubit;
  final bool? canManageOverride;

  const SuppliersPage({
    super.key,
    this.showAppBar = true,
    this.cubit,
    this.canManageOverride,
  });

  @override
  Widget build(BuildContext context) {
    if (cubit != null) {
      return BlocProvider<SuppliersCubit>.value(
        value: cubit!,
        child: _SuppliersView(
          showAppBar: showAppBar,
          canManageOverride: canManageOverride,
        ),
      );
    }

    return BlocProvider<SuppliersCubit>(
      create: (_) => singelton<SuppliersCubit>()..loadSuppliers(),
      child: _SuppliersView(
        showAppBar: showAppBar,
        canManageOverride: canManageOverride,
      ),
    );
  }
}

class _SuppliersView extends StatefulWidget {
  final bool showAppBar;
  final bool? canManageOverride;

  const _SuppliersView({required this.showAppBar, this.canManageOverride});

  @override
  State<_SuppliersView> createState() => _SuppliersViewState();
}

class _SuppliersViewState extends State<_SuppliersView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _canManage =>
      widget.canManageOverride ?? SupplierAccess.canManage(context);

  Future<bool> _requireAdmin() async {
    if (widget.canManageOverride != null) {
      if (widget.canManageOverride!) return true;
      await SupplierAccess.requireManage(context);
      return false;
    }

    if (!await AppAccessGuard.requireStore(
      context: context,
      returnRoute: '/suppliers',
    )) {
      return false;
    }
    if (!mounted) return false;
    if (!await SupplierAccess.requireManage(context)) return false;
    if (!mounted) return false;
    return true;
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? theme.colorScheme.error : null,
      ),
    );
  }

  Future<void> _openAddDialog() async {
    if (!await _requireAdmin()) return;
    if (!mounted) return;

    final created = await showDialog<SupplierEntity>(
      context: context,
      builder: (_) => const AddEditSupplierDialog(),
    );
    if (created == null || !mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final saved = await context.read<SuppliersCubit>().addSupplier(created);
    if (!mounted) return;
    if (saved != null) {
      _showSnack(l10n.supplierSavedSuccess);
    } else {
      _showSnack(l10n.supplierSaveFailed, isError: true);
    }
  }

  Future<void> _openEditDialog(SupplierEntity supplier) async {
    if (!await _requireAdmin()) return;
    if (!mounted) return;

    final updated = await showDialog<SupplierEntity>(
      context: context,
      builder: (_) => AddEditSupplierDialog(initialSupplier: supplier),
    );
    if (updated == null || !mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final ok = await context.read<SuppliersCubit>().updateSupplier(updated);
    if (!mounted) return;
    if (ok) {
      _showSnack(l10n.supplierUpdatedSuccess);
    } else {
      _showSnack(l10n.supplierSaveFailed, isError: true);
    }
  }

  Future<void> _toggleStatus(SupplierEntity supplier) async {
    if (!await _requireAdmin()) return;
    if (!mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final ok = await context.read<SuppliersCubit>().toggleStatus(supplier);
    if (!mounted) return;
    if (ok) {
      _showSnack(l10n.supplierUpdatedSuccess);
    } else {
      _showSnack(l10n.supplierSaveFailed, isError: true);
    }
  }

  Future<void> _confirmDelete(SupplierEntity supplier) async {
    if (!await _requireAdmin()) return;
    if (!mounted || supplier.id == null) return;

    final cubit = context.read<SuppliersCubit>();
    final linkedInvoices = cubit.invoicesForSupplier(supplier);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.lg),
        ),
        title: Text(l10n.supplierDeleteTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.supplierDeleteConfirm),
            if (linkedInvoices.isNotEmpty) ...[
              const SizedBox(height: BkSpace.sm),
              Text(
                l10n.supplierDeleteLinkedWarning,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final ok = await cubit.deleteSupplier(supplier.id!);
    if (!mounted) return;
    if (ok) {
      _showSnack(l10n.supplierDeletedSuccess);
    } else {
      _showSnack(l10n.supplierSaveFailed, isError: true);
    }
  }

  Future<void> _openDetails(SupplierEntity supplier) async {
    final cubit = context.read<SuppliersCubit>();
    final invoices = cubit.invoicesForSupplier(supplier);
    final canManage = _canManage;

    await showDialog<void>(
      context: context,
      builder: (_) => SupplierDetailsDialog(
        supplier: supplier,
        invoices: invoices,
        canManage: canManage,
        onEdit: () => _openEditDialog(supplier),
        onToggleStatus: () => _toggleStatus(supplier),
        onDelete: () => _confirmDelete(supplier),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final canManage = _canManage;

    final content = BlocBuilder<SuppliersCubit, SuppliersState>(
      builder: (context, state) {
        if (state is SuppliersInitial || state is SuppliersLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is SuppliersError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(state.message),
                const SizedBox(height: BkSpace.sm),
                FilledButton(
                  onPressed: () =>
                      context.read<SuppliersCubit>().loadSuppliers(),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          );
        }

        final loaded = state as SuppliersLoaded;
        final cubit = context.read<SuppliersCubit>();
        final filtered = loaded.filteredSuppliers;

        return Padding(
          padding: const EdgeInsetsDirectional.all(BkSpace.md),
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
                          l10n.suppliersTitle,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.suppliersSubtitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (canManage)
                    FilledButton.icon(
                      key: const ValueKey('suppliers_add_button'),
                      onPressed: _openAddDialog,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.supplierAddButton),
                    ),
                ],
              ),
              if (!canManage) ...[
                const SizedBox(height: BkSpace.sm),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: BkSpace.md,
                    vertical: BkSpace.sm,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.55,
                    ),
                    borderRadius: BorderRadius.circular(BkRadius.sm),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: BkSpace.sm),
                      Expanded(
                        child: Text(
                          l10n.supplierReadOnlyNotice,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: BkSpace.md),
              // Summary metrics
              LayoutBuilder(
                builder: (context, constraints) {
                  final metrics = [
                    StatMetricCard(
                      title: l10n.supplierTotalCount,
                      value: '${loaded.totalCount}',
                      icon: Icons.local_shipping_outlined,
                    ),
                    StatMetricCard(
                      title: l10n.supplierActiveCount,
                      value: '${loaded.activeCount}',
                      icon: Icons.check_circle_outline,
                    ),
                    StatMetricCard(
                      title: l10n.supplierLinkedInvoicesCount,
                      value: '${loaded.linkedInvoicesCount}',
                      icon: Icons.receipt_long_outlined,
                    ),
                  ];

                  if (constraints.maxWidth < 640) {
                    return Column(
                      children: [
                        for (int i = 0; i < metrics.length; i++) ...[
                          if (i > 0) const SizedBox(height: BkSpace.sm),
                          metrics[i],
                        ],
                      ],
                    );
                  }

                  return Row(
                    children: [
                      for (int i = 0; i < metrics.length; i++) ...[
                        if (i > 0) const SizedBox(width: BkSpace.md),
                        Expanded(child: metrics[i]),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: BkSpace.md),
              // Search & Status Filter
              Wrap(
                spacing: BkSpace.sm,
                runSpacing: BkSpace.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 340,
                    child: TextField(
                      key: const ValueKey('suppliers_search_field'),
                      controller: _searchController,
                      onChanged: cubit.search,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: l10n.supplierSearchHint,
                        prefixIcon: const Icon(Icons.search, size: 18),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  cubit.search('');
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(BkRadius.sm),
                        ),
                      ),
                    ),
                  ),
                  ChoiceChip(
                    label: Text(l10n.supplierFilterAll),
                    selected: loaded.statusFilter == SupplierStatusFilter.all,
                    onSelected: (_) =>
                        cubit.setStatusFilter(SupplierStatusFilter.all),
                  ),
                  ChoiceChip(
                    label: Text(l10n.supplierFilterActive),
                    selected:
                        loaded.statusFilter == SupplierStatusFilter.active,
                    onSelected: (_) =>
                        cubit.setStatusFilter(SupplierStatusFilter.active),
                  ),
                  ChoiceChip(
                    label: Text(l10n.supplierFilterInactive),
                    selected:
                        loaded.statusFilter == SupplierStatusFilter.inactive,
                    onSelected: (_) =>
                        cubit.setStatusFilter(SupplierStatusFilter.inactive),
                  ),
                ],
              ),
              const SizedBox(height: BkSpace.md),
              // Directory Grid / Empty state
              Expanded(
                child: loaded.suppliers.isEmpty
                    ? _EmptyState(
                        icon: Icons.local_shipping_outlined,
                        title: l10n.supplierEmptyTitle,
                        subtitle: l10n.supplierEmptySubtitle,
                        actionLabel: canManage ? l10n.supplierAddButton : null,
                        onAction: canManage ? _openAddDialog : null,
                      )
                    : filtered.isEmpty
                    ? _EmptyState(
                        icon: Icons.search_off_outlined,
                        title: l10n.supplierNoMatches,
                        subtitle: '',
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final crossAxisCount = constraints.maxWidth >= 1120
                              ? 3
                              : constraints.maxWidth >= 700
                              ? 2
                              : 1;
                          return GridView.builder(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: BkSpace.md,
                                  mainAxisSpacing: BkSpace.md,
                                  mainAxisExtent: 245,
                                ),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final supplier = filtered[index];
                              final count = cubit
                                  .invoicesForSupplier(supplier)
                                  .length;
                              return SupplierCard(
                                supplier: supplier,
                                invoicesCount: count,
                                canManage: canManage,
                                onTap: () => _openDetails(supplier),
                                onEdit: () => _openEditDialog(supplier),
                                onToggleStatus: () => _toggleStatus(supplier),
                                onDelete: () => _confirmDelete(supplier),
                              );
                            },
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
      return Scaffold(body: content);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.suppliersTitle)),
      body: content,
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: BkSpace.sm),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: BkSpace.xs),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: BkSpace.md),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add, size: 18),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
