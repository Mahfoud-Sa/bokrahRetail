import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_cubit.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_statistics.dart';
import 'package:bokrah_retailer/app/features/warehouses/presentation/warehouse_access.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Displays inventory statistics, stock health breakdown, and items assigned
/// to a specific [WarehouseEntity].
class WarehouseDetailsPage extends StatefulWidget {
  final WarehouseEntity warehouse;
  final ItemsService? itemsService;

  const WarehouseDetailsPage({
    super.key,
    required this.warehouse,
    this.itemsService,
  });

  @override
  State<WarehouseDetailsPage> createState() => _WarehouseDetailsPageState();
}

class _WarehouseDetailsPageState extends State<WarehouseDetailsPage> {
  late final ItemsService _itemsService;
  final TextEditingController _searchController = TextEditingController();

  List<ItemEntity> _allItems = const [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  WarehouseStockFilter _stockFilter = WarehouseStockFilter.all;

  @override
  void initState() {
    super.initState();
    _itemsService =
        widget.itemsService ??
        (singelton.isRegistered<ItemsService>()
            ? singelton<ItemsService>()
            : ItemsService());
    _loadItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final items = await _itemsService.getAllItems();
      if (!mounted) return;
      setState(() {
        _allItems = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _resolveCurrency(BuildContext context) {
    try {
      return context.watch<CurrencyCubit>().state.primaryCurrency.code;
    } catch (_) {}
    try {
      final storeState = context.watch<StoreCubit>().state;
      if (storeState is StoreLoaded && storeState.store.currency.isNotEmpty) {
        return storeState.store.currency;
      }
    } catch (_) {}
    return '';
  }

  String _formatMoney(double amount, String currency) {
    final formatted = amount.toStringAsFixed(2);
    return currency.isEmpty ? formatted : '$formatted $currency';
  }

  String _typeLabel(AppLocalizations l10n, WarehouseType type) {
    return switch (type) {
      WarehouseType.main => l10n.warehouseTypeMain,
      WarehouseType.branch => l10n.warehouseTypeBranch,
      WarehouseType.pos => l10n.warehouseTypePos,
      WarehouseType.storage => l10n.warehouseTypeStorage,
    };
  }

  Future<void> _showAssignItemsDialog(WarehouseStatistics stats) async {
    if (!await WarehouseAccess.requireManage(context)) return;
    if (!mounted || widget.warehouse.id == null) return;

    final assignedIds = stats.items.map((e) => e.id).whereType<int>().toSet();
    final candidates = _allItems
        .where((item) => item.id != null && !assignedIds.contains(item.id))
        .toList();

    final selectedIds = await showDialog<Set<int>>(
      context: context,
      builder: (_) => _AssignItemsDialog(candidates: candidates),
    );

    if (selectedIds == null || selectedIds.isEmpty || !mounted) return;

    final l10n = AppLocalizations.of(context)!;
    for (final item in candidates) {
      if (item.id != null && selectedIds.contains(item.id)) {
        await _itemsService.updateItem(
          item.copyWith(warehouseId: widget.warehouse.id),
        );
      }
    }

    await _loadItems();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.warehouseAssignItemsSuccess)));
  }

  Future<void> _removeItemFromWarehouse(ItemEntity item) async {
    if (!await WarehouseAccess.requireManage(context)) return;
    if (!mounted) return;

    await _itemsService.updateItem(item.copyWith(clearWarehouse: true));
    await _loadItems();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final currency = _resolveCurrency(context);
    final canManage = WarehouseAccess.canManage(context);

    final stats = WarehouseStatistics.fromItems(
      warehouse: widget.warehouse,
      allItems: _allItems,
    );
    final filteredItems = stats.filterItems(
      query: _searchQuery,
      stockFilter: _stockFilter,
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(
              child: Text(
                widget.warehouse.name,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (widget.warehouse.code.isNotEmpty) ...[
              const SizedBox(width: BkSpace.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BkSpace.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: tokens['surfaceAlt']!,
                  borderRadius: BorderRadius.circular(BkRadius.sm),
                ),
                child: Text(
                  widget.warehouse.code,
                  style: TextStyle(
                    fontSize: BkFontSize.caption,
                    fontWeight: FontWeight.w600,
                    color: tokens['muted']!,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (canManage && widget.warehouse.id != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: BkSpace.sm),
              child: FilledButton.icon(
                key: const ValueKey('assign_items_button'),
                onPressed: () => _showAssignItemsDialog(stats),
                icon: const Icon(Icons.playlist_add_rounded, size: 18),
                label: Text(l10n.warehouseAssignItems),
              ),
            ),
          IconButton(
            tooltip: l10n.retry,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadItems,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 48,
                    color: tokens['danger']!,
                  ),
                  const SizedBox(height: BkSpace.md),
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: BkSpace.md),
                  FilledButton(onPressed: _loadItems, child: Text(l10n.retry)),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(BkSpace.lg),
              children: [
                // 1. Warehouse profile metadata header
                _buildWarehouseHeaderCard(context, l10n, tokens),
                const SizedBox(height: BkSpace.lg),

                // 2. Inventory Statistics KPIs
                Text(
                  l10n.warehouseStatisticsTitle,
                  style: TextStyle(
                    fontSize: BkFontSize.body,
                    fontWeight: FontWeight.w700,
                    color: tokens['text']!,
                  ),
                ),
                const SizedBox(height: BkSpace.md),
                _buildStatsGrid(l10n, stats, currency),
                const SizedBox(height: BkSpace.md),

                // 3. Stock Health Distribution Bar
                _buildStockHealthCard(l10n, tokens, stats),
                const SizedBox(height: BkSpace.xl),

                // 4. Items in Warehouse Section
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${l10n.warehouseItemsSectionTitle} (${stats.totalItemsCount})',
                        style: TextStyle(
                          fontSize: BkFontSize.body,
                          fontWeight: FontWeight.w700,
                          color: tokens['text']!,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BkSpace.sm),

                // Search & stock status filters
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    hintText: l10n.warehouseSearchItemsHint,
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: BkSpace.sm),
                Wrap(
                  spacing: BkSpace.sm,
                  runSpacing: BkSpace.xs,
                  children: [
                    ChoiceChip(
                      label: Text(
                        '${l10n.filterAll} (${stats.totalItemsCount})',
                      ),
                      selected: _stockFilter == WarehouseStockFilter.all,
                      onSelected: (_) => setState(
                        () => _stockFilter = WarehouseStockFilter.all,
                      ),
                    ),
                    ChoiceChip(
                      label: Text(
                        '${l10n.warehouseInStock} (${stats.inStockCount})',
                      ),
                      selected: _stockFilter == WarehouseStockFilter.inStock,
                      onSelected: (_) => setState(
                        () => _stockFilter = WarehouseStockFilter.inStock,
                      ),
                    ),
                    ChoiceChip(
                      label: Text(
                        '${l10n.warehouseLowStock} (${stats.lowStockCount})',
                      ),
                      selected: _stockFilter == WarehouseStockFilter.lowStock,
                      onSelected: (_) => setState(
                        () => _stockFilter = WarehouseStockFilter.lowStock,
                      ),
                    ),
                    ChoiceChip(
                      label: Text(
                        '${l10n.warehouseOutOfStock} (${stats.outOfStockCount})',
                      ),
                      selected: _stockFilter == WarehouseStockFilter.outOfStock,
                      onSelected: (_) => setState(
                        () => _stockFilter = WarehouseStockFilter.outOfStock,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BkSpace.md),

                if (stats.items.isEmpty)
                  _buildEmptyItemsState(
                    context,
                    l10n,
                    tokens,
                    canManage: canManage && widget.warehouse.id != null,
                    onAssign: () => _showAssignItemsDialog(stats),
                  )
                else if (filteredItems.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: BkSpace.xl),
                    child: Center(
                      child: Text(
                        l10n.tryAnotherSearch,
                        style: TextStyle(color: tokens['muted']!),
                      ),
                    ),
                  )
                else
                  ...filteredItems.map(
                    (item) => _buildWarehouseItemCard(
                      context,
                      l10n: l10n,
                      tokens: tokens,
                      item: item,
                      currency: currency,
                      canRemove: canManage && !widget.warehouse.isDefault,
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _buildWarehouseHeaderCard(
    BuildContext context,
    AppLocalizations l10n,
    Map<String, Color> tokens,
  ) {
    final w = widget.warehouse;
    return Card(
      elevation: BkElevation.flat,
      color: tokens['surface']!,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
        side: BorderSide(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(BkSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: BkSpace.sm,
              runSpacing: BkSpace.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                BkBadge(label: _typeLabel(l10n, w.type), tone: BkTone.info),
                if (w.isDefault)
                  BkBadge(
                    label: l10n.warehouseDefaultBadge,
                    tone: BkTone.warning,
                  ),
                BkBadge(
                  label: w.isActive
                      ? l10n.warehouseActiveStatus
                      : l10n.warehouseInactiveStatus,
                  tone: w.isActive ? BkTone.success : BkTone.neutral,
                ),
              ],
            ),
            if (w.managerName.isNotEmpty ||
                w.phone.isNotEmpty ||
                w.address.isNotEmpty) ...[
              const SizedBox(height: BkSpace.md),
              Wrap(
                spacing: BkSpace.xl,
                runSpacing: BkSpace.sm,
                children: [
                  if (w.managerName.isNotEmpty)
                    _InfoChip(
                      icon: Icons.person_outline,
                      text: w.managerName,
                      color: tokens['muted']!,
                    ),
                  if (w.phone.isNotEmpty)
                    _InfoChip(
                      icon: Icons.phone_outlined,
                      text: w.phone,
                      color: tokens['muted']!,
                    ),
                  if (w.address.isNotEmpty)
                    _InfoChip(
                      icon: Icons.location_on_outlined,
                      text: w.address,
                      color: tokens['muted']!,
                    ),
                ],
              ),
            ],
            if (w.notes.isNotEmpty) ...[
              const SizedBox(height: BkSpace.sm),
              Text(
                w.notes,
                style: TextStyle(
                  fontSize: BkFontSize.small,
                  color: tokens['muted']!,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatsGrid(
    AppLocalizations l10n,
    WarehouseStatistics stats,
    String currency,
  ) {
    final cards = [
      StatMetricCard(
        title: l10n.warehouseTotalItems,
        value: '${stats.totalItemsCount}',
        icon: Icons.inventory_2_outlined,
        style: const StatMetricStyle(color: AppTheme.actionBlue),
      ),
      StatMetricCard(
        title: l10n.warehouseTotalQuantity,
        value: '${stats.totalQuantity}',
        icon: Icons.layers_outlined,
        style: const StatMetricStyle(color: AppTheme.information),
      ),
      StatMetricCard(
        title: l10n.warehouseRetailValue,
        value: _formatMoney(stats.totalRetailValue, currency),
        icon: Icons.sell_outlined,
        style: const StatMetricStyle(color: AppTheme.success),
      ),
      StatMetricCard(
        title: l10n.warehouseCostValue,
        value: _formatMoney(stats.totalCostValue, currency),
        icon: Icons.account_balance_wallet_outlined,
        style: StatMetricStyle(
          color: AppTheme.deepCobalt,
          subtitle:
              '${l10n.warehouseEstimatedProfit}: ${_formatMoney(stats.estimatedProfit, currency)}',
        ),
      ),
      StatMetricCard(
        title: l10n.warehouseLowStock,
        value: '${stats.lowStockCount}',
        icon: Icons.warning_amber_rounded,
        style: const StatMetricStyle(color: AppTheme.warmOrange),
      ),
      StatMetricCard(
        title: l10n.warehouseOutOfStock,
        value: '${stats.outOfStockCount}',
        icon: Icons.remove_shopping_cart_outlined,
        style: const StatMetricStyle(color: AppTheme.error),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 3
            : constraints.maxWidth >= 560
            ? 2
            : 1;
        final spacing = BkSpace.md;
        final itemWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((card) => SizedBox(width: itemWidth, child: card))
              .toList(),
        );
      },
    );
  }

  Widget _buildStockHealthCard(
    AppLocalizations l10n,
    Map<String, Color> tokens,
    WarehouseStatistics stats,
  ) {
    final total = stats.totalItemsCount;
    final inStockFlex = (stats.inStockRatio * 1000).round();
    final lowStockFlex = (stats.lowStockRatio * 1000).round();
    final outOfStockFlex = (stats.outOfStockRatio * 1000).round();

    return Card(
      elevation: BkElevation.flat,
      color: tokens['surface']!,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
        side: BorderSide(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(BkSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.warehouseStockHealth,
              style: TextStyle(
                fontSize: BkFontSize.small,
                fontWeight: FontWeight.w700,
                color: tokens['text']!,
              ),
            ),
            const SizedBox(height: BkSpace.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(BkRadius.pill),
              child: SizedBox(
                height: 10,
                child: total == 0
                    ? ColoredBox(color: tokens['surfaceAlt']!)
                    : Row(
                        children: [
                          if (inStockFlex > 0)
                            Expanded(
                              flex: inStockFlex,
                              child: ColoredBox(color: tokens['success']!),
                            ),
                          if (lowStockFlex > 0)
                            Expanded(
                              flex: lowStockFlex,
                              child: ColoredBox(color: tokens['warning']!),
                            ),
                          if (outOfStockFlex > 0)
                            Expanded(
                              flex: outOfStockFlex,
                              child: ColoredBox(color: tokens['danger']!),
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: BkSpace.md),
            Wrap(
              spacing: BkSpace.lg,
              runSpacing: BkSpace.xs,
              children: [
                _LegendDot(
                  color: tokens['success']!,
                  label:
                      '${l10n.warehouseInStock}: ${stats.inStockCount} (${(stats.inStockRatio * 100).round()}%)',
                  textColor: tokens['muted']!,
                ),
                _LegendDot(
                  color: tokens['warning']!,
                  label:
                      '${l10n.warehouseLowStock}: ${stats.lowStockCount} (${(stats.lowStockRatio * 100).round()}%)',
                  textColor: tokens['muted']!,
                ),
                _LegendDot(
                  color: tokens['danger']!,
                  label:
                      '${l10n.warehouseOutOfStock}: ${stats.outOfStockCount} (${(stats.outOfStockRatio * 100).round()}%)',
                  textColor: tokens['muted']!,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWarehouseItemCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ItemEntity item,
    required String currency,
    required bool canRemove,
  }) {
    final qty = item.quantity < 0 ? 0 : item.quantity;
    final stockTone = qty <= 0
        ? BkTone.danger
        : qty <= WarehouseStatistics.defaultLowStockThreshold
        ? BkTone.warning
        : BkTone.success;
    final stockValue = item.sellPrice * qty;

    return Card(
      elevation: BkElevation.flat,
      margin: const EdgeInsetsDirectional.only(bottom: BkSpace.sm),
      color: tokens['surface']!,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
        side: BorderSide(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(BkRadius.lg),
        splashFactory: InkRipple.splashFactory,
        onTap: () {
          try {
            context.push('/item-details', extra: item);
          } catch (_) {}
        },
        child: Padding(
          padding: const EdgeInsets.all(BkSpace.md),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tokens['surfaceAlt']!,
                  borderRadius: BorderRadius.circular(BkRadius.md),
                ),
                child: Icon(
                  Icons.inventory_2_outlined,
                  size: BkIconSize.medium,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: BkSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: TextStyle(
                        fontSize: BkFontSize.small,
                        fontWeight: FontWeight.w700,
                        color: tokens['text']!,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: BkSpace.md,
                      runSpacing: BkSpace.xs,
                      children: [
                        if (item.brand != null && item.brand!.isNotEmpty)
                          Text(
                            item.brand!,
                            style: TextStyle(
                              fontSize: BkFontSize.caption,
                              color: tokens['muted']!,
                            ),
                          ),
                        Text(
                          '${l10n.warehouseUnitPriceLabel}: ${_formatMoney(item.sellPrice, currency)}',
                          style: TextStyle(
                            fontSize: BkFontSize.caption,
                            color: tokens['muted']!,
                          ),
                        ),
                        Text(
                          '${l10n.warehouseStockValueLabel}: ${_formatMoney(stockValue, currency)}',
                          style: TextStyle(
                            fontSize: BkFontSize.caption,
                            fontWeight: FontWeight.w600,
                            color: tokens['text']!,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: BkSpace.sm),
              BkBadge(
                label: '${l10n.warehouseQuantityLabel}: $qty',
                tone: stockTone,
              ),
              if (canRemove) ...[
                const SizedBox(width: BkSpace.xs),
                IconButton(
                  tooltip: l10n.warehouseRemoveFromWarehouse,
                  icon: Icon(
                    Icons.link_off_rounded,
                    size: BkIconSize.medium,
                    color: tokens['muted']!,
                  ),
                  onPressed: () => _removeItemFromWarehouse(item),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyItemsState(
    BuildContext context,
    AppLocalizations l10n,
    Map<String, Color> tokens, {
    required bool canManage,
    required VoidCallback onAssign,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: BkSpace.xl),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: tokens['surfaceAlt']!,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                size: BkIconSize.standard,
                color: tokens['muted']!,
              ),
            ),
            const SizedBox(height: BkSpace.md),
            Text(
              l10n.warehouseNoItemsTitle,
              style: TextStyle(
                fontSize: BkFontSize.small,
                fontWeight: FontWeight.w700,
                color: tokens['text']!,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: BkSpace.xs),
            Text(
              l10n.warehouseNoItemsSubtitle,
              style: TextStyle(
                fontSize: BkFontSize.caption,
                color: tokens['muted']!,
              ),
              textAlign: TextAlign.center,
            ),
            if (canManage) ...[
              const SizedBox(height: BkSpace.md),
              FilledButton.icon(
                onPressed: onAssign,
                icon: const Icon(Icons.playlist_add_rounded, size: 18),
                label: Text(l10n.warehouseAssignItems),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _InfoChip({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: BkIconSize.small, color: color),
        const SizedBox(width: BkSpace.xs),
        Text(
          text,
          style: TextStyle(fontSize: BkFontSize.small, color: color),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final Color textColor;

  const _LegendDot({
    required this.color,
    required this.label,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: BkSpace.xs + 2),
        Text(
          label,
          style: TextStyle(fontSize: BkFontSize.caption, color: textColor),
        ),
      ],
    );
  }
}

class _AssignItemsDialog extends StatefulWidget {
  final List<ItemEntity> candidates;

  const _AssignItemsDialog({required this.candidates});

  @override
  State<_AssignItemsDialog> createState() => _AssignItemsDialogState();
}

class _AssignItemsDialogState extends State<_AssignItemsDialog> {
  final Set<int> _selected = <int>{};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      title: Text(l10n.warehouseAssignItemsTitle),
      content: SizedBox(
        width: 460,
        height: 360,
        child: widget.candidates.isEmpty
            ? Center(
                child: Text(
                  l10n.warehouseAssignItemsEmpty,
                  textAlign: TextAlign.center,
                ),
              )
            : ListView.builder(
                itemCount: widget.candidates.length,
                itemBuilder: (context, index) {
                  final item = widget.candidates[index];
                  final id = item.id!;
                  final checked = _selected.contains(id);
                  return CheckboxListTile(
                    value: checked,
                    onChanged: (val) {
                      setState(() {
                        if (val == true) {
                          _selected.add(id);
                        } else {
                          _selected.remove(id);
                        }
                      });
                    },
                    title: Text(item.name),
                    subtitle: Text(
                      '${l10n.warehouseQuantityLabel}: ${item.quantity}',
                    ),
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _selected.isEmpty
              ? null
              : () => Navigator.of(context).pop(_selected),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
