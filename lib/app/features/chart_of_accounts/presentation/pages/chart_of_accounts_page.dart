import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_entity.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/services/account_tree_engine.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/presentation/cubits/chart_of_accounts_cubit.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/presentation/cubits/chart_of_accounts_state.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/presentation/widgets/account_form_dialog.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/presentation/widgets/account_l10n_helper.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/presentation/widgets/account_reparent_dialog.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/presentation/widgets/account_tree_tile.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';

/// Interactive hierarchical Chart of Accounts management screen.
class ChartOfAccountsPage extends StatelessWidget {
  final bool showAppBar;
  final ChartOfAccountsCubit? cubit;

  const ChartOfAccountsPage({super.key, this.showAppBar = true, this.cubit});

  @override
  Widget build(BuildContext context) {
    if (cubit != null) {
      return BlocProvider.value(
        value: cubit!,
        child: _ChartOfAccountsView(showAppBar: showAppBar),
      );
    }

    return BlocProvider(
      create: (_) => singelton<ChartOfAccountsCubit>()..loadAccounts(),
      child: _ChartOfAccountsView(showAppBar: showAppBar),
    );
  }
}

class _ChartOfAccountsView extends StatefulWidget {
  final bool showAppBar;

  const _ChartOfAccountsView({required this.showAppBar});

  @override
  State<_ChartOfAccountsView> createState() => _ChartOfAccountsViewState();
}

class _ChartOfAccountsViewState extends State<_ChartOfAccountsView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? scheme.error : null,
      ),
    );
  }

  Future<void> _openCreateDialog({AccountEntity? parent}) async {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ChartOfAccountsCubit>();
    final suggestedCode = await cubit.suggestNextCode(parentId: parent?.id);
    if (!mounted) return;

    final created = await showDialog<bool>(
      context: context,
      builder: (_) => AccountFormDialog(
        parentAccount: parent,
        suggestedCode: suggestedCode,
        onSubmit: (result) => cubit.createAccount(
          parentId: parent?.id,
          code: result.code,
          nameAr: result.nameAr,
          nameEn: result.nameEn,
          accountType: result.accountType,
          isPosting: result.isPosting,
        ),
      ),
    );

    if (created == true && mounted) {
      _showSnack(l10n.coaAccountCreated);
    }
  }

  Future<void> _openEditDialog(
    AccountTreeNode node,
    List<AccountEntity> allAccounts,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ChartOfAccountsCubit>();
    final parent = node.account.parentId == null
        ? null
        : allAccounts.cast<AccountEntity?>().firstWhere(
            (a) => a?.id == node.account.parentId,
            orElse: () => null,
          );

    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => AccountFormDialog(
        existingAccount: node.account,
        parentAccount: parent,
        suggestedCode: node.account.code,
        hasChildren: node.hasChildren,
        onSubmit: (result) => cubit.updateAccount(
          id: node.account.id,
          code: result.code,
          nameAr: result.nameAr,
          nameEn: result.nameEn,
          isPosting: result.isPosting,
          isActive: result.isActive,
        ),
      ),
    );

    if (updated == true && mounted) {
      _showSnack(l10n.coaAccountUpdated);
    }
  }

  Future<void> _openReparentDialog(
    AccountEntity account,
    List<AccountEntity> allAccounts,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ChartOfAccountsCubit>();
    final targets = AccountTreeEngine.validReparentTargets(
      allAccounts,
      account.id,
    );

    final moved = await showDialog<bool>(
      context: context,
      builder: (_) => AccountReparentDialog(
        account: account,
        validTargets: targets,
        onConfirm: (newParentId) =>
            cubit.reparentAccount(id: account.id, newParentId: newParentId),
      ),
    );

    if (moved == true && mounted) {
      _showSnack(l10n.coaAccountMoved);
    }
  }

  Future<void> _confirmDelete(AccountEntity account) async {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ChartOfAccountsCubit>();
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(l10n.coaDeleteConfirmTitle),
        content: Text(
          '${l10n.coaDeleteConfirmMessage}\n\n${account.code} — ${account.localizedName(isArabic)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogCtx).colorScheme.error,
              foregroundColor: Theme.of(dialogCtx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(l10n.coaDeleteAccount),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final error = await cubit.deleteAccount(account.id);
    if (!mounted) return;
    if (error == null) {
      _showSnack(l10n.coaAccountDeleted);
    } else {
      _showSnack(
        AccountL10nHelper.validationErrorMessage(l10n, error),
        isError: true,
      );
    }
  }

  Future<void> _toggleActive(AccountEntity account) async {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ChartOfAccountsCubit>();
    final error = await cubit.toggleAccountActive(
      account.id,
      !account.isActive,
    );
    if (!mounted) return;
    if (error == null) {
      _showSnack(l10n.coaAccountUpdated);
    } else {
      _showSnack(
        AccountL10nHelper.validationErrorMessage(l10n, error),
        isError: true,
      );
    }
  }

  List<Widget> _buildTreeRows(
    List<AccountTreeNode> nodes,
    ChartOfAccountsLoaded state, {
    int depth = 0,
  }) {
    final widgets = <Widget>[];
    for (final node in nodes) {
      final isExpanded = state.expandedIds.contains(node.account.id);
      widgets.add(
        AccountTreeTile(
          node: node,
          depth: depth,
          isExpanded: isExpanded,
          onToggleExpand: () => context
              .read<ChartOfAccountsCubit>()
              .toggleNodeExpanded(node.account.id),
          onAddSubAccount: node.account.isHeader
              ? () => _openCreateDialog(parent: node.account)
              : null,
          onEdit: () => _openEditDialog(node, state.flatAccounts),
          onMove: node.account.isRoot
              ? null
              : () => _openReparentDialog(node.account, state.flatAccounts),
          onToggleActive: () => _toggleActive(node.account),
          onDelete: () => _confirmDelete(node.account),
        ),
      );
      if (isExpanded && node.children.isNotEmpty) {
        widgets.addAll(_buildTreeRows(node.children, state, depth: depth + 1));
      }
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final body = BlocBuilder<ChartOfAccountsCubit, ChartOfAccountsState>(
      builder: (context, state) {
        if (state is ChartOfAccountsInitial ||
            state is ChartOfAccountsLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is ChartOfAccountsError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 40, color: scheme.error),
                const SizedBox(height: 12),
                Text(state.message),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () =>
                      context.read<ChartOfAccountsCubit>().loadAccounts(),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          );
        }

        final loaded = state as ChartOfAccountsLoaded;
        final treeRows = _buildTreeRows(loaded.visibleTree, loaded);

        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header row
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.coaTitle,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.coaSubtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: const ValueKey('coa_expand_all_btn'),
                        onPressed: () =>
                            context.read<ChartOfAccountsCubit>().expandAll(),
                        icon: const Icon(Icons.unfold_more_rounded, size: 18),
                        label: Text(l10n.coaExpandAll),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('coa_collapse_all_btn'),
                        onPressed: () =>
                            context.read<ChartOfAccountsCubit>().collapseAll(),
                        icon: const Icon(Icons.unfold_less_rounded, size: 18),
                        label: Text(l10n.coaCollapseAll),
                      ),
                      FilledButton.icon(
                        key: const ValueKey('coa_add_root_btn'),
                        onPressed: () => _openCreateDialog(),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(l10n.coaAddRootAccount),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 5 Root Category Summary / Filter Cards
              SizedBox(
                height: 86,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _CategorySummaryCard(
                      label: l10n.coaFilterAllTypes,
                      subtitle:
                          '${loaded.totalCount} (${loaded.headerCount} / ${loaded.postingCount})',
                      icon: Icons.account_tree_outlined,
                      color: scheme.primary,
                      isSelected: loaded.typeFilter == null,
                      onTap: () => context
                          .read<ChartOfAccountsCubit>()
                          .setTypeFilter(null),
                    ),
                    ...AccountType.values.map((type) {
                      final color = AccountL10nHelper.accountTypeColor(
                        scheme,
                        type,
                      );
                      return _CategorySummaryCard(
                        label: AccountL10nHelper.accountTypeLabel(l10n, type),
                        subtitle: AccountL10nHelper.formatBalance(
                          loaded.totalBalanceForType(type),
                        ),
                        badge: AccountL10nHelper.normalBalanceLabel(
                          l10n,
                          type.defaultNormalBalance,
                        ),
                        icon: AccountL10nHelper.accountTypeIcon(type),
                        color: color,
                        isSelected: loaded.typeFilter == type,
                        onTap: () =>
                            context.read<ChartOfAccountsCubit>().setTypeFilter(
                              loaded.typeFilter == type ? null : type,
                            ),
                      );
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Search & Filter Toolbar
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('coa_search_field'),
                      controller: _searchController,
                      onChanged: (value) => context
                          .read<ChartOfAccountsCubit>()
                          .setSearchQuery(value),
                      decoration: InputDecoration(
                        hintText: l10n.coaSearchHint,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: loaded.searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  context
                                      .read<ChartOfAccountsCubit>()
                                      .setSearchQuery('');
                                },
                              )
                            : null,
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(BkRadius.md),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilterChip(
                    label: Text(l10n.coaShowInactive),
                    selected: loaded.showInactive,
                    onSelected: (v) => context
                        .read<ChartOfAccountsCubit>()
                        .toggleShowInactive(v),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Interactive Tree List
              Expanded(
                child: treeRows.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 44,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              l10n.coaNoAccountsFound,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: treeRows.length,
                        itemBuilder: (context, index) => treeRows[index],
                      ),
              ),
            ],
          ),
        );
      },
    );

    if (!widget.showAppBar) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.coaTitle)),
      body: body,
    );
  }
}

class _CategorySummaryCard extends StatelessWidget {
  final String label;
  final String subtitle;
  final String? badge;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategorySummaryCard({
    required this.label,
    required this.subtitle,
    this.badge,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 10),
      child: Material(
        color: isSelected
            ? color.withValues(alpha: 0.14)
            : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.md),
          side: BorderSide(
            color: isSelected
                ? color
                : scheme.outlineVariant.withValues(alpha: 0.6),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(BkRadius.md),
          onTap: onTap,
          child: Container(
            width: 185,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 18, color: color),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        label,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (badge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(BkRadius.sm),
                        ),
                        child: Text(
                          badge!,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: color,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
