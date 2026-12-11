import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/measurement_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/usecases/unit_usecases.dart';
import 'package:bokrah_retailer/app/features/units/presentation/cubits/unit_cubit.dart';
import 'package:bokrah_retailer/app/features/units/presentation/cubits/unit_state.dart';
import 'package:bokrah_retailer/app/features/units/presentation/widgets/unit_card.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';

/// Management page for Measurements (المقاييس) and Units of Measurement (وحدات القياس).
class UnitsPage extends StatelessWidget {
  final bool showAppBar;

  const UnitsPage({super.key, this.showAppBar = true});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => singelton<UnitCubit>()..loadAllUnits(),
      child: _UnitsView(showAppBar: showAppBar),
    );
  }
}

class _UnitsView extends StatefulWidget {
  final bool showAppBar;

  const _UnitsView({required this.showAppBar});

  @override
  State<_UnitsView> createState() => _UnitsViewState();
}

class _UnitsViewState extends State<_UnitsView> {
  final TextEditingController _searchController = TextEditingController();
  final SearchUnitsUseCase _searchUnits = SearchUnitsUseCase();
  String _searchQuery = '';
  int? _selectedMeasurementId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<MeasurementEntity?> _showAddEditMeasurementDialog({
    MeasurementEntity? measurement,
  }) async {
    if (!await AppAccessGuard.requireStore(
      context: context,
      returnRoute: '/units',
    )) {
      return null;
    }
    if (!mounted) return null;

    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<UnitCubit>();
    final isEditing = measurement != null;

    final outcome = await showDialog<_MeasurementDialogResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _MeasurementFormDialog(
        measurement: measurement,
        onSubmit: (name, description) async {
          if (isEditing) {
            final updated = measurement.copyWith(
              name: name,
              description: description,
              clearDescription: description == null,
            );
            final ok = await cubit.updateMeasurement(updated);
            return _MeasurementDialogResult(
              success: ok,
              measurement: ok ? updated : null,
            );
          } else {
            final saved = await cubit.saveMeasurement(
              MeasurementEntity(name: name, description: description),
            );
            return _MeasurementDialogResult(
              success: saved != null,
              measurement: saved,
            );
          }
        },
      ),
    );

    if (outcome == null || !mounted) return null;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          outcome.success
              ? (isEditing
                    ? l10n.measurementUpdatedSuccess
                    : l10n.measurementSavedSuccess)
              : l10n.unitActionFailed,
        ),
        backgroundColor: outcome.success ? AppTheme.success : AppTheme.error,
      ),
    );

    return outcome.measurement;
  }

  Future<void> _confirmDeleteMeasurement(MeasurementEntity measurement) async {
    if (measurement.id == null) return;
    if (!await AppAccessGuard.requireStore(
      context: context,
      returnRoute: '/units',
    )) {
      return;
    }
    if (!mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<UnitCubit>();

    final check = await cubit.checkCanDeleteMeasurement(measurement.id!);
    if (!mounted) return;
    if (!check.canDelete) {
      final message = check.reason == UnitDeletionBlockReason.assignedToItem
          ? l10n.cannotDeleteMeasurementAssigned
          : l10n.cannotDeleteMeasurementWithDependents;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppTheme.error),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(l10n.confirmDeleteMeasurementTitle),
        content: Text(
          '${l10n.confirmDeleteMeasurementMessage}\n(${measurement.name})',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await cubit.deleteMeasurement(measurement.id!);
      if (!mounted) return;
      if (success && _selectedMeasurementId == measurement.id) {
        setState(() => _selectedMeasurementId = null);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success ? l10n.measurementDeletedSuccess : l10n.unitActionFailed,
          ),
          backgroundColor: success ? AppTheme.success : AppTheme.error,
        ),
      );
    }
  }

  Future<void> _showAddEditUnitDialog({
    UnitEntity? unit,
    required List<MeasurementEntity> measurements,
    required List<UnitEntity> systemUnits,
  }) async {
    if (!await AppAccessGuard.requireStore(
      context: context,
      returnRoute: '/units',
    )) {
      return;
    }
    if (!mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<UnitCubit>();
    final isEditing = unit != null;

    final success = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UnitFormDialog(
        unit: unit,
        initialMeasurementId:
            unit?.measurementId ??
            _selectedMeasurementId ??
            (measurements.isNotEmpty ? measurements.first.id : null),
        measurements: measurements,
        systemUnits: systemUnits,
        onAddMeasurement: () => _showAddEditMeasurementDialog(),
        onSubmit: (unitToSave, {double? switchBaseRatio}) async {
          if (switchBaseRatio != null) {
            return await cubit.switchMeasurementBaseUnit(
              newBaseUnit: unitToSave,
              ratioToPreviousBase: switchBaseRatio,
            );
          }
          if (isEditing) {
            return await cubit.updateUnit(unitToSave);
          } else {
            return await cubit.saveUnit(unitToSave);
          }
        },
      ),
    );

    if (success == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (isEditing ? l10n.unitUpdatedSuccess : l10n.unitSavedSuccess)
              : l10n.unitActionFailed,
        ),
        backgroundColor: success ? AppTheme.success : AppTheme.error,
      ),
    );
  }

  Future<void> _confirmDeleteUnit(UnitEntity unit) async {
    if (unit.id == null) return;
    if (!await AppAccessGuard.requireStore(
      context: context,
      returnRoute: '/units',
    )) {
      return;
    }
    if (!mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<UnitCubit>();

    final check = await cubit.checkCanDeleteUnit(unit.id!);
    if (!mounted) return;
    if (!check.canDelete) {
      final message = check.reason == UnitDeletionBlockReason.assignedToItem
          ? l10n.cannotDeleteUnitAssigned
          : l10n.cannotDeleteBaseUnitWithDependents;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppTheme.error),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(l10n.confirmDeleteUnitTitle),
        content: Text('${l10n.confirmDeleteUnitMessage} (${unit.name})'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await cubit.deleteUnit(unit.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success ? l10n.unitDeletedSuccess : l10n.unitActionFailed,
          ),
          backgroundColor: success ? AppTheme.success : AppTheme.error,
        ),
      );
    }
  }

  Widget _buildMetricsRow(
    AppLocalizations l10n,
    List<MeasurementEntity> measurements,
    List<UnitEntity> units,
  ) {
    final baseCount = units.where((u) => u.isBaseUnit).length;
    final packagingCount = units.length - baseCount;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 760;
          final cards = [
            StatMetricCard(
              title: l10n.totalMeasurements,
              value: '${measurements.length}',
              icon: Icons.category_outlined,
              style: const StatMetricStyle(color: AppTheme.actionBlue),
            ),
            StatMetricCard(
              title: l10n.totalUnits,
              value: '${units.length}',
              icon: Icons.straighten_rounded,
            ),
            StatMetricCard(
              title: l10n.baseUnits,
              value: '$baseCount',
              icon: Icons.looks_one_outlined,
              style: const StatMetricStyle(color: AppTheme.success),
            ),
            StatMetricCard(
              title: l10n.packagingUnits,
              value: '$packagingCount',
              icon: Icons.inventory_2_outlined,
              style: const StatMetricStyle(color: AppTheme.deepCobalt),
            ),
          ];

          if (isWide) {
            return Row(
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: 12),
                Expanded(child: cards[1]),
                const SizedBox(width: 12),
                Expanded(child: cards[2]),
                const SizedBox(width: 12),
                Expanded(child: cards[3]),
              ],
            );
          }

          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 8),
                  Expanded(child: cards[1]),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: cards[2]),
                  const SizedBox(width: 8),
                  Expanded(child: cards[3]),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMeasurementsFilterBar(
    AppLocalizations l10n,
    List<MeasurementEntity> measurements,
    List<UnitEntity> systemUnits,
  ) {
    final selectedMeasurement = _selectedMeasurementId == null
        ? null
        : measurements.where((m) => m.id == _selectedMeasurementId).firstOrNull;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                l10n.measurementsLabel,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              if (selectedMeasurement != null) ...[
                TextButton.icon(
                  onPressed: () => _showAddEditMeasurementDialog(
                    measurement: selectedMeasurement,
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: Text(l10n.editMeasurement),
                ),
                TextButton.icon(
                  onPressed: () =>
                      _confirmDeleteMeasurement(selectedMeasurement),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 16,
                    color: AppTheme.error,
                  ),
                  label: Text(
                    l10n.deleteMeasurement,
                    style: const TextStyle(color: AppTheme.error),
                  ),
                ),
              ],
              OutlinedButton.icon(
                onPressed: () => _showAddEditMeasurementDialog(),
                icon: const Icon(Icons.add, size: 16),
                label: Text(l10n.addMeasurement),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text('${l10n.allMeasurements} (${systemUnits.length})'),
                selected: _selectedMeasurementId == null,
                onSelected: (_) =>
                    setState(() => _selectedMeasurementId = null),
              ),
              ...measurements.map((m) {
                final count = systemUnits
                    .where((u) => u.measurementId == m.id)
                    .length;
                final isSelected = _selectedMeasurementId == m.id;
                return ChoiceChip(
                  label: Text('${m.name} ($count)'),
                  tooltip: m.description ?? m.name,
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      _selectedMeasurementId = isSelected ? null : m.id;
                    });
                  },
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
    AppLocalizations l10n,
    List<MeasurementEntity> measurements,
    List<UnitEntity> systemUnits,
  ) {
    final isFiltering =
        _searchQuery.trim().isNotEmpty || _selectedMeasurementId != null;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.straighten_outlined,
              size: 72,
              color: Theme.of(context).disabledColor,
            ),
            const SizedBox(height: 16),
            Text(
              isFiltering ? l10n.noMatchingUnits : l10n.noUnitsTitle,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isFiltering ? l10n.tryAnotherSearch : l10n.noUnitsSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => _showAddEditUnitDialog(
                measurements: measurements,
                systemUnits: systemUnits,
              ),
              icon: const Icon(Icons.add),
              label: Text(l10n.addUnit),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocBuilder<UnitCubit, UnitState>(
      builder: (context, state) {
        final measurements = state is UnitLoaded
            ? state.measurements
            : <MeasurementEntity>[];
        final systemUnits = state is UnitLoaded
            ? state.systemUnits
            : <UnitEntity>[];
        final measurementNames = <int, String>{
          for (final m in measurements)
            if (m.id != null) m.id!: m.name,
        };
        final baseLabelByMeasurement = <int, String>{};
        for (final unit in systemUnits) {
          if (unit.isBaseUnit && unit.measurementId != null) {
            baseLabelByMeasurement.putIfAbsent(
              unit.measurementId!,
              () => unit.symbol.trim().isNotEmpty
                  ? unit.symbol.trim()
                  : unit.name,
            );
          }
        }

        final body = Column(
          children: [
            SearchFilterToolbar(
              controller: _searchController,
              hintText: l10n.searchUnitsHint,
              onSearchChanged: (value) => setState(() => _searchQuery = value),
              onClear: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
              actions: [
                FilledButton.icon(
                  onPressed: () => _showAddEditUnitDialog(
                    measurements: measurements,
                    systemUnits: systemUnits,
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.addUnit),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: Builder(
                builder: (context) {
                  if (state is UnitLoading || state is UnitInitial) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is UnitError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(state.message),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () =>
                                context.read<UnitCubit>().refresh(),
                            icon: const Icon(Icons.refresh),
                            label: Text(l10n.retry),
                          ),
                        ],
                      ),
                    );
                  }

                  final filtered = _searchUnits(
                    systemUnits,
                    _searchQuery,
                    measurementNames: measurementNames,
                    measurementIdFilter: _selectedMeasurementId,
                  );

                  return Column(
                    children: [
                      _buildMetricsRow(l10n, measurements, systemUnits),
                      _buildMeasurementsFilterBar(
                        l10n,
                        measurements,
                        systemUnits,
                      ),
                      Expanded(
                        child: filtered.isEmpty
                            ? _buildEmptyState(l10n, measurements, systemUnits)
                            : RefreshIndicator(
                                onRefresh: () =>
                                    context.read<UnitCubit>().refresh(),
                                child: ListView.builder(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: filtered.length,
                                  itemBuilder: (context, index) {
                                    final unit = filtered[index];
                                    final mName = unit.measurementId != null
                                        ? measurementNames[unit.measurementId!]
                                        : null;
                                    final baseLabel = unit.measurementId != null
                                        ? baseLabelByMeasurement[unit
                                              .measurementId!]
                                        : null;
                                    return UnitCard(
                                      unit: unit,
                                      measurementName: mName,
                                      baseUnitLabel: baseLabel,
                                      onEdit: () => _showAddEditUnitDialog(
                                        unit: unit,
                                        measurements: measurements,
                                        systemUnits: systemUnits,
                                      ),
                                      onDelete: () => _confirmDeleteUnit(unit),
                                    );
                                  },
                                ),
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        );

        if (!widget.showAppBar) return body;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(
              l10n.unitsManagementTitle,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
                child: FilledButton.icon(
                  onPressed: () => _showAddEditUnitDialog(
                    measurements: measurements,
                    systemUnits: systemUnits,
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.addUnit),
                ),
              ),
            ],
          ),
          body: body,
        );
      },
    );
  }
}

class _MeasurementDialogResult {
  final bool success;
  final MeasurementEntity? measurement;

  const _MeasurementDialogResult({required this.success, this.measurement});
}

class _MeasurementFormDialog extends StatefulWidget {
  final MeasurementEntity? measurement;
  final Future<_MeasurementDialogResult> Function(
    String name,
    String? description,
  )
  onSubmit;

  const _MeasurementFormDialog({
    required this.measurement,
    required this.onSubmit,
  });

  @override
  State<_MeasurementFormDialog> createState() => _MeasurementFormDialogState();
}

class _MeasurementFormDialogState extends State<_MeasurementFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.measurement?.name ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.measurement?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEditing = widget.measurement != null;

    return AlertDialog(
      title: Text(
        isEditing ? l10n.editMeasurement : l10n.addMeasurement,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.measurementName,
                  hintText: l10n.measurementNameHint,
                  prefixIcon: const Icon(Icons.category_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? l10n.measurementNameRequired
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: l10n.measurementDescription,
                  hintText: l10n.measurementDescriptionHint,
                  prefixIcon: const Icon(Icons.notes_outlined),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _isSaving
              ? null
              : () async {
                  if (!_formKey.currentState!.validate()) return;
                  setState(() => _isSaving = true);
                  final name = _nameController.text.trim();
                  final desc = _descriptionController.text.trim();
                  final result = await widget.onSubmit(
                    name,
                    desc.isEmpty ? null : desc,
                  );
                  if (!context.mounted) return;
                  Navigator.pop(context, result);
                },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _UnitFormDialog extends StatefulWidget {
  final UnitEntity? unit;
  final int? initialMeasurementId;
  final List<MeasurementEntity> measurements;
  final List<UnitEntity> systemUnits;
  final Future<MeasurementEntity?> Function() onAddMeasurement;
  final Future<bool> Function(UnitEntity unit, {double? switchBaseRatio})
  onSubmit;

  const _UnitFormDialog({
    required this.unit,
    required this.initialMeasurementId,
    required this.measurements,
    required this.systemUnits,
    required this.onAddMeasurement,
    required this.onSubmit,
  });

  @override
  State<_UnitFormDialog> createState() => _UnitFormDialogState();
}

class _UnitFormDialogState extends State<_UnitFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _symbolController;
  late final TextEditingController _factorController;
  late final TextEditingController _barcodesController;
  late List<MeasurementEntity> _availableMeasurements;
  int? _selectedMeasurementId;
  late bool _isBaseUnit;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final unit = widget.unit;
    _nameController = TextEditingController(text: unit?.name ?? '');
    _symbolController = TextEditingController(text: unit?.symbol ?? '');
    _factorController = TextEditingController(
      text: unit != null ? unit.factor.toString() : '1.0',
    );
    _barcodesController = TextEditingController(
      text: unit?.barcodes.join(', ') ?? '',
    );
    _availableMeasurements = List<MeasurementEntity>.from(widget.measurements);
    _selectedMeasurementId = widget.initialMeasurementId;
    _isBaseUnit = unit != null ? unit.isBaseUnit : false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _symbolController.dispose();
    _factorController.dispose();
    _barcodesController.dispose();
    super.dispose();
  }

  UnitEntity? _findExistingBaseUnit() {
    if (_selectedMeasurementId == null) return null;
    return widget.systemUnits
        .where(
          (u) =>
              u.measurementId == _selectedMeasurementId &&
              u.isBaseUnit &&
              u.id != widget.unit?.id,
        )
        .firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEditing = widget.unit != null;
    final baseUnitForMeasurement = _findExistingBaseUnit();

    return AlertDialog(
      title: Text(
        isEditing ? l10n.editUnit : l10n.addUnit,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int?>(
                        initialValue:
                            _availableMeasurements.any(
                              (m) => m.id == _selectedMeasurementId,
                            )
                            ? _selectedMeasurementId
                            : null,
                        decoration: InputDecoration(
                          labelText: l10n.selectMeasurement,
                          prefixIcon: const Icon(Icons.category_outlined),
                        ),
                        items: [
                          DropdownMenuItem<int?>(
                            value: null,
                            child: Text(l10n.unassignedMeasurement),
                          ),
                          ..._availableMeasurements.map(
                            (m) => DropdownMenuItem<int?>(
                              value: m.id,
                              child: Text(m.name),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          setState(() => _selectedMeasurementId = val);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: l10n.addMeasurement,
                      icon: const Icon(Icons.add_circle_outline),
                      color: AppTheme.actionBlue,
                      onPressed: () async {
                        final created = await widget.onAddMeasurement();
                        if (created != null && mounted) {
                          setState(() {
                            _availableMeasurements = [
                              ..._availableMeasurements,
                              created,
                            ];
                            _selectedMeasurementId = created.id;
                          });
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: l10n.unitName,
                    hintText: l10n.unitNameHint,
                    prefixIcon: const Icon(Icons.straighten_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return l10n.unitNameRequired;
                    }
                    if (hasDuplicateUnitName(
                      widget.systemUnits,
                      value,
                      excludeUnitId: widget.unit?.id,
                    )) {
                      return l10n.unitNameDuplicate;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _symbolController,
                  decoration: InputDecoration(
                    labelText: l10n.unitSymbol,
                    hintText: l10n.unitSymbolHint,
                    prefixIcon: const Icon(Icons.tag_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  value: _isBaseUnit,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    l10n.isBaseUnitLabel,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  onChanged: (checked) {
                    setState(() {
                      _isBaseUnit = checked ?? false;
                      if (_isBaseUnit) {
                        _factorController.text = '1.0';
                      }
                    });
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _factorController,
                  enabled: !_isBaseUnit,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.conversionFactor,
                    hintText: baseUnitForMeasurement != null
                        ? '1 ... = ? ${baseUnitForMeasurement.displayLabel}'
                        : l10n.conversionFactorHint,
                    helperText: !_isBaseUnit && baseUnitForMeasurement != null
                        ? '${l10n.baseUnitBadge}: ${baseUnitForMeasurement.displayLabel}'
                        : null,
                    prefixIcon: const Icon(Icons.calculate_outlined),
                  ),
                  validator: (value) {
                    if (_isBaseUnit) return null;
                    final parsed = double.tryParse(value?.trim() ?? '');
                    if (parsed == null || parsed <= 0) {
                      return l10n.conversionFactorInvalid;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _barcodesController,
                  decoration: InputDecoration(
                    labelText: l10n.unitBarcodes,
                    prefixIcon: const Icon(Icons.qr_code_2_outlined),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _isSaving
              ? null
              : () async {
                  if (!_formKey.currentState!.validate()) return;

                  final name = _nameController.text.trim();
                  final symbol = _symbolController.text.trim();
                  final barcodes = _barcodesController.text
                      .split(',')
                      .map((b) => b.trim())
                      .where((b) => b.isNotEmpty)
                      .toList();

                  double? switchBaseRatio;
                  final existingBase = _findExistingBaseUnit();
                  if (_isBaseUnit &&
                      _selectedMeasurementId != null &&
                      existingBase != null) {
                    final hasExistingFactor =
                        isEditing &&
                        widget.unit!.measurementId == _selectedMeasurementId &&
                        !widget.unit!.isBaseUnit &&
                        widget.unit!.factor > 0;
                    final confirmedRatio = await showDialog<double>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => _SwitchBaseUnitConfirmDialog(
                        currentBaseUnit: existingBase,
                        newBaseUnitName: symbol.isNotEmpty
                            ? '$name ($symbol)'
                            : name,
                        initialRatio: hasExistingFactor
                            ? widget.unit!.factor
                            : null,
                      ),
                    );
                    if (confirmedRatio == null) return;
                    switchBaseRatio = confirmedRatio;
                  }

                  if (!mounted) return;
                  setState(() => _isSaving = true);

                  final factor = _isBaseUnit
                      ? 1.0
                      : roundUnitValue(
                          double.parse(_factorController.text.trim()),
                        );

                  final unitToSave = isEditing
                      ? widget.unit!.copyWith(
                          name: name,
                          symbol: symbol,
                          measurementId: _selectedMeasurementId,
                          clearMeasurementId: _selectedMeasurementId == null,
                          factor: factor,
                          barcodes: barcodes,
                        )
                      : UnitEntity(
                          name: name,
                          symbol: symbol,
                          measurementId: _selectedMeasurementId,
                          factor: factor,
                          itemId: 0,
                          barcodes: barcodes,
                        );

                  final success = await widget.onSubmit(
                    unitToSave,
                    switchBaseRatio: switchBaseRatio,
                  );
                  if (!context.mounted) return;
                  Navigator.pop(context, success);
                },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _SwitchBaseUnitConfirmDialog extends StatefulWidget {
  final UnitEntity currentBaseUnit;
  final String newBaseUnitName;
  final double? initialRatio;

  const _SwitchBaseUnitConfirmDialog({
    required this.currentBaseUnit,
    required this.newBaseUnitName,
    this.initialRatio,
  });

  @override
  State<_SwitchBaseUnitConfirmDialog> createState() =>
      _SwitchBaseUnitConfirmDialogState();
}

class _SwitchBaseUnitConfirmDialogState
    extends State<_SwitchBaseUnitConfirmDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ratioController;

  @override
  void initState() {
    super.initState();
    _ratioController = TextEditingController(
      text: widget.initialRatio != null ? widget.initialRatio.toString() : '',
    );
  }

  @override
  void dispose() {
    _ratioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(
        l10n.switchBaseUnitTitle,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.switchBaseUnitWarning),
              const SizedBox(height: 12),
              Text(
                '${l10n.baseUnitBadge}: ${widget.currentBaseUnit.displayLabel}',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ratioController,
                autofocus: widget.initialRatio == null,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.switchBaseUnitRatioLabel,
                  hintText:
                      '1 ${widget.newBaseUnitName} = ? ${widget.currentBaseUnit.displayLabel}',
                  prefixIcon: const Icon(Icons.calculate_outlined),
                ),
                validator: (value) {
                  final parsed = double.tryParse(value?.trim() ?? '');
                  if (parsed == null || parsed <= 0) {
                    return l10n.conversionFactorInvalid;
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            final ratio = double.parse(_ratioController.text.trim());
            Navigator.pop(context, ratio);
          },
          child: Text(l10n.switchBaseUnitConfirm),
        ),
      ],
    );
  }
}
