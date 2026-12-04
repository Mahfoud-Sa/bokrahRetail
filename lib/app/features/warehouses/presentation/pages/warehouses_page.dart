import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/usecases/warehouse_usecases.dart';
import 'package:bokrah_retailer/app/features/warehouses/presentation/cubits/warehouse_cubit.dart';
import 'package:bokrah_retailer/app/features/warehouses/presentation/cubits/warehouse_state.dart';
import 'package:bokrah_retailer/app/features/warehouses/presentation/pages/warehouse_details_page.dart';
import 'package:bokrah_retailer/app/features/warehouses/presentation/warehouse_access.dart';
import 'package:bokrah_retailer/app/features/warehouses/presentation/widgets/warehouse_card.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Management page for defining and administering store warehouses.
class WarehousesPage extends StatelessWidget {
  final bool showAppBar;
  final WarehouseCubit? cubit;

  const WarehousesPage({super.key, this.showAppBar = true, this.cubit});

  @override
  Widget build(BuildContext context) {
    if (cubit != null) {
      return BlocProvider<WarehouseCubit>.value(
        value: cubit!,
        child: _WarehousesView(showAppBar: showAppBar),
      );
    }

    return BlocProvider<WarehouseCubit>(
      create: (_) => singelton<WarehouseCubit>()..loadWarehouses(),
      child: _WarehousesView(showAppBar: showAppBar),
    );
  }
}

class _WarehousesView extends StatefulWidget {
  final bool showAppBar;

  const _WarehousesView({required this.showAppBar});

  @override
  State<_WarehousesView> createState() => _WarehousesViewState();
}

class _WarehousesViewState extends State<_WarehousesView> {
  final TextEditingController _searchController = TextEditingController();
  final SearchWarehousesUseCase _searchWarehouses =
      const SearchWarehousesUseCase();
  String _searchQuery = '';
  WarehouseStatusFilter _statusFilter = WarehouseStatusFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<bool> _ensureCanMutate() async {
    if (!await AppAccessGuard.requireStore(
      context: context,
      returnRoute: '/warehouses',
    )) {
      return false;
    }
    if (!mounted) return false;
    return WarehouseAccess.requireManage(context);
  }

  Future<void> _showAddEditDialog({
    WarehouseEntity? warehouse,
    required List<WarehouseEntity> existingWarehouses,
  }) async {
    if (!await _ensureCanMutate()) return;
    if (!mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<WarehouseCubit>();
    final isEditing = warehouse != null;

    final entity = await showDialog<WarehouseEntity>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddEditWarehouseDialog(
        warehouse: warehouse,
        existingWarehouses: existingWarehouses,
      ),
    );

    if (entity == null || !mounted) return;

    final ok = isEditing
        ? await cubit.editWarehouse(entity)
        : await cubit.addWarehouse(entity);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (isEditing
                    ? l10n.warehouseUpdatedSuccess
                    : l10n.warehouseSavedSuccess)
              : l10n.warehouseActionFailed,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(WarehouseEntity warehouse) async {
    if (!await _ensureCanMutate()) return;
    if (!mounted || warehouse.id == null) return;

    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<WarehouseCubit>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.lg),
        ),
        title: Text(l10n.confirmDeleteWarehouseTitle),
        content: Text(
          '${l10n.confirmDeleteWarehouseMessage}\n\n${warehouse.name}',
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
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ok = await cubit.removeWarehouse(warehouse.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? l10n.warehouseDeletedSuccess : l10n.warehouseActionFailed,
        ),
      ),
    );
  }

  void _openDetails(WarehouseEntity warehouse) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WarehouseDetailsPage(warehouse: warehouse),
      ),
    );
  }

  Future<void> _setDefault(WarehouseEntity warehouse) async {
    if (!await _ensureCanMutate()) return;
    if (!mounted || warehouse.id == null) return;

    final l10n = AppLocalizations.of(context)!;
    final ok = await context.read<WarehouseCubit>().setDefault(warehouse.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? l10n.warehouseDefaultUpdated : l10n.warehouseActionFailed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final canManage = WarehouseAccess.canManage(context);

    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(title: Text(l10n.warehousesManagementTitle))
          : null,
      body: BlocBuilder<WarehouseCubit, WarehouseState>(
        builder: (context, state) {
          final allWarehouses = state is WarehouseLoaded
              ? state.warehouses
              : const <WarehouseEntity>[];
          final filtered = _searchWarehouses(
            allWarehouses,
            query: _searchQuery,
            statusFilter: _statusFilter,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Search & primary action toolbar
              SearchFilterToolbar(
                controller: _searchController,
                hintText: l10n.searchWarehousesHint,
                onSearchChanged: (value) =>
                    setState(() => _searchQuery = value),
                onClear: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                actions: [
                  if (canManage)
                    FilledButton.icon(
                      key: const ValueKey('add_warehouse_button'),
                      onPressed: () =>
                          _showAddEditDialog(existingWarehouses: allWarehouses),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(l10n.addWarehouse),
                    ),
                ],
              ),

              Expanded(
                child: switch (state) {
                  WarehouseLoading() => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  WarehouseError(:final message) => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: 48,
                          color: tokens['danger']!,
                        ),
                        const SizedBox(height: BkSpace.md),
                        Text(message, textAlign: TextAlign.center),
                        const SizedBox(height: BkSpace.md),
                        FilledButton(
                          onPressed: () =>
                              context.read<WarehouseCubit>().loadWarehouses(),
                          child: Text(l10n.retry),
                        ),
                      ],
                    ),
                  ),
                  _ => ListView(
                    padding: const EdgeInsets.all(BkSpace.lg),
                    children: [
                      // Summary KPI cards
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 700;
                          final defaultName =
                              (state is WarehouseLoaded
                                  ? state.defaultWarehouse?.name
                                  : null) ??
                              '—';
                          final cards = [
                            StatMetricCard(
                              title: l10n.totalWarehouses,
                              value:
                                  '${state is WarehouseLoaded ? state.totalCount : 0}',
                              icon: Icons.warehouse_outlined,
                              style: const StatMetricStyle(
                                color: AppTheme.actionBlue,
                              ),
                            ),
                            StatMetricCard(
                              title: l10n.activeWarehouses,
                              value:
                                  '${state is WarehouseLoaded ? state.activeCount : 0}',
                              icon: Icons.check_circle_outline_rounded,
                              style: const StatMetricStyle(
                                color: AppTheme.success,
                              ),
                            ),
                            StatMetricCard(
                              title: l10n.defaultWarehouseLabel,
                              value: defaultName,
                              icon: Icons.star_outline_rounded,
                              style: const StatMetricStyle(
                                color: AppTheme.warmOrange,
                              ),
                            ),
                          ];

                          if (isWide) {
                            return Row(
                              children: [
                                for (var i = 0; i < cards.length; i++) ...[
                                  if (i > 0) const SizedBox(width: BkSpace.md),
                                  Expanded(child: cards[i]),
                                ],
                              ],
                            );
                          }

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < cards.length; i++) ...[
                                if (i > 0) const SizedBox(height: BkSpace.sm),
                                cards[i],
                              ],
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: BkSpace.md),

                      // Status filter chips
                      Wrap(
                        spacing: BkSpace.sm,
                        runSpacing: BkSpace.xs,
                        children: [
                          ChoiceChip(
                            label: Text(l10n.filterAll),
                            selected:
                                _statusFilter == WarehouseStatusFilter.all,
                            onSelected: (_) => setState(
                              () => _statusFilter = WarehouseStatusFilter.all,
                            ),
                          ),
                          ChoiceChip(
                            label: Text(l10n.warehouseActiveStatus),
                            selected:
                                _statusFilter == WarehouseStatusFilter.active,
                            onSelected: (_) => setState(
                              () =>
                                  _statusFilter = WarehouseStatusFilter.active,
                            ),
                          ),
                          ChoiceChip(
                            label: Text(l10n.warehouseInactiveStatus),
                            selected:
                                _statusFilter == WarehouseStatusFilter.inactive,
                            onSelected: (_) => setState(
                              () => _statusFilter =
                                  WarehouseStatusFilter.inactive,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: BkSpace.md),

                      if (allWarehouses.isEmpty)
                        _buildEmptyState(
                          context,
                          title: l10n.noWarehousesTitle,
                          subtitle: l10n.noWarehousesSubtitle,
                          showAddButton: canManage,
                          onAdd: () => _showAddEditDialog(
                            existingWarehouses: allWarehouses,
                          ),
                        )
                      else if (filtered.isEmpty)
                        _buildEmptyState(
                          context,
                          title: l10n.noMatchingWarehouses,
                          subtitle: l10n.tryAnotherSearch,
                          showAddButton: false,
                        )
                      else
                        ...filtered.map(
                          (warehouse) => WarehouseCard(
                            warehouse: warehouse,
                            canManage: canManage,
                            onTap: () => _openDetails(warehouse),
                            onSetDefault: () => _setDefault(warehouse),
                            onEdit: () => _showAddEditDialog(
                              warehouse: warehouse,
                              existingWarehouses: allWarehouses,
                            ),
                            onDelete: () => _confirmDelete(warehouse),
                          ),
                        ),
                    ],
                  ),
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool showAddButton,
    VoidCallback? onAdd,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: BkSpace.xxl),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: tokens['surfaceAlt']!,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.warehouse_outlined,
                size: BkIconSize.large,
                color: tokens['muted']!,
              ),
            ),
            const SizedBox(height: BkSpace.md),
            Text(
              title,
              style: TextStyle(
                fontSize: BkFontSize.body,
                fontWeight: FontWeight.w700,
                color: tokens['text']!,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: BkSpace.xs),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: BkFontSize.small,
                color: tokens['muted']!,
              ),
              textAlign: TextAlign.center,
            ),
            if (showAddButton && onAdd != null) ...[
              const SizedBox(height: BkSpace.lg),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.addWarehouse),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AddEditWarehouseDialog extends StatefulWidget {
  final WarehouseEntity? warehouse;
  final List<WarehouseEntity> existingWarehouses;

  const _AddEditWarehouseDialog({
    required this.warehouse,
    required this.existingWarehouses,
  });

  @override
  State<_AddEditWarehouseDialog> createState() =>
      _AddEditWarehouseDialogState();
}

class _AddEditWarehouseDialogState extends State<_AddEditWarehouseDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _codeCtrl;
  late final TextEditingController _managerCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _notesCtrl;

  late WarehouseType _selectedType;
  late bool _isDefault;
  late bool _isActive;

  bool get _isEditing => widget.warehouse != null;

  @override
  void initState() {
    super.initState();
    final w = widget.warehouse;
    _nameCtrl = TextEditingController(text: w?.name ?? '');
    _codeCtrl = TextEditingController(text: w?.code ?? '');
    _managerCtrl = TextEditingController(text: w?.managerName ?? '');
    _phoneCtrl = TextEditingController(text: w?.phone ?? '');
    _addressCtrl = TextEditingController(text: w?.address ?? '');
    _notesCtrl = TextEditingController(text: w?.notes ?? '');
    _selectedType = w?.type ?? WarehouseType.main;
    _isDefault = w?.isDefault ?? widget.existingWarehouses.isEmpty;
    _isActive = w?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _managerCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String _typeLabel(AppLocalizations l10n, WarehouseType type) {
    return switch (type) {
      WarehouseType.main => l10n.warehouseTypeMain,
      WarehouseType.branch => l10n.warehouseTypeBranch,
      WarehouseType.pos => l10n.warehouseTypePos,
      WarehouseType.storage => l10n.warehouseTypeStorage,
    };
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final entity = WarehouseEntity(
      id: widget.warehouse?.id,
      name: _nameCtrl.text.trim(),
      code: _codeCtrl.text.trim(),
      type: _selectedType,
      managerName: _managerCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      notes: _notesCtrl.text.trim(),
      isDefault: _isDefault,
      isActive: _isDefault ? true : _isActive,
      createdAt: widget.warehouse?.createdAt ?? DateTime.now(),
    );

    Navigator.of(context).pop(entity);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      title: Row(
        children: [
          Icon(
            Icons.warehouse_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: BkSpace.sm),
          Expanded(
            child: Text(
              _isEditing ? l10n.editWarehouse : l10n.addWarehouse,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const ValueKey('warehouse_name_field'),
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.warehouseName,
                    hintText: l10n.warehouseNameHint,
                    prefixIcon: const Icon(Icons.warehouse_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return l10n.warehouseNameRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: BkSpace.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const ValueKey('warehouse_code_field'),
                        controller: _codeCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.warehouseCode,
                          hintText: l10n.warehouseCodeHint,
                          prefixIcon: const Icon(Icons.tag_rounded),
                        ),
                        validator: (value) {
                          final trimmed = (value ?? '').trim().toLowerCase();
                          if (trimmed.isEmpty) return null;
                          final duplicate = widget.existingWarehouses.any(
                            (w) =>
                                w.id != widget.warehouse?.id &&
                                w.code.trim().toLowerCase() == trimmed,
                          );
                          return duplicate ? l10n.warehouseCodeDuplicate : null;
                        },
                      ),
                    ),
                    const SizedBox(width: BkSpace.md),
                    Expanded(
                      child: DropdownButtonFormField<WarehouseType>(
                        key: const ValueKey('warehouse_type_field'),
                        initialValue: _selectedType,
                        decoration: InputDecoration(
                          labelText: l10n.warehouseTypeLabel,
                          prefixIcon: const Icon(Icons.category_outlined),
                        ),
                        items: WarehouseType.values
                            .map(
                              (t) => DropdownMenuItem<WarehouseType>(
                                value: t,
                                child: Text(_typeLabel(l10n, t)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedType = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BkSpace.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _managerCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.warehouseManager,
                          hintText: l10n.warehouseManagerHint,
                          prefixIcon: const Icon(Icons.person_outline),
                        ),
                      ),
                    ),
                    const SizedBox(width: BkSpace.md),
                    Expanded(
                      child: TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: l10n.warehousePhone,
                          hintText: l10n.warehousePhoneHint,
                          prefixIcon: const Icon(Icons.phone_outlined),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BkSpace.md),
                TextFormField(
                  controller: _addressCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.warehouseAddress,
                    hintText: l10n.warehouseAddressHint,
                    prefixIcon: const Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: BkSpace.md),
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.warehouseNotes,
                    hintText: l10n.warehouseNotesHint,
                    prefixIcon: const Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: BkSpace.sm),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.warehouseIsDefault),
                  subtitle: Text(l10n.warehouseIsDefaultSubtitle),
                  value: _isDefault,
                  onChanged: (val) {
                    setState(() {
                      _isDefault = val;
                      if (val) _isActive = true;
                    });
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.warehouseIsActive),
                  value: _isActive,
                  onChanged: _isDefault
                      ? null
                      : (val) => setState(() => _isActive = val),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const ValueKey('save_warehouse_button'),
          onPressed: _submit,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
