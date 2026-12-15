import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:bokrah_retailer/app/core/widgets/inputs/app_form_text_field.dart';
import 'package:bokrah_retailer/app/features/units/data/datasources/unit_local_datasource.dart';
import 'package:bokrah_retailer/app/features/units/data/repositories/unit_repository_impl.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/measurement_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/repositories/unit_repository.dart';
import 'package:bokrah_retailer/app/features/units/domain/usecases/unit_usecases.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';

/// Inline item-units editor for the Add/Edit Item form.
///
/// Lets the user pick a measurement (e.g. Count, Weight, Volume, Length),
/// add system units with an auto-calculated conversion factor relative to the
/// item's base unit, promote any unit to be the item's base unit, or remove
/// non-base units directly inside the form without modal friction.
class ItemUnitsSection extends StatefulWidget {
  final List<UnitEntity> units;
  final int? itemId;
  final ValueChanged<List<UnitEntity>> onUnitsChanged;
  final VoidCallback? onOpenAdvancedManager;
  final List<MeasurementEntity>? measurements;
  final List<UnitEntity>? systemUnits;
  final UnitRepository? unitRepository;

  const ItemUnitsSection({
    super.key,
    required this.units,
    this.itemId,
    required this.onUnitsChanged,
    this.onOpenAdvancedManager,
    this.measurements,
    this.systemUnits,
    this.unitRepository,
  });

  @override
  State<ItemUnitsSection> createState() => _ItemUnitsSectionState();
}

class _ItemUnitsSectionState extends State<ItemUnitsSection> {
  final SetItemBaseUnitUseCase _setItemBaseUnit = SetItemBaseUnitUseCase();
  final TextEditingController _factorController = TextEditingController(
    text: '1',
  );

  List<MeasurementEntity> _measurements = [];
  List<UnitEntity> _systemUnits = [];
  int? _selectedMeasurementId;
  UnitEntity? _selectedSystemUnit;
  String? _factorError;
  bool _isLoadingCatalog = false;

  List<UnitEntity> get _normalizedUnits =>
      _setItemBaseUnit.ensureBaseUnit(List<UnitEntity>.from(widget.units));

  UnitEntity? get _itemBaseUnit {
    final normalized = _normalizedUnits;
    return normalized.where((u) => u.isItemBaseUnit).firstOrNull ??
        (normalized.isNotEmpty ? normalized.first : null);
  }

  @override
  void initState() {
    super.initState();
    _selectedMeasurementId = _itemBaseUnit?.measurementId;
    if (widget.measurements != null && widget.systemUnits != null) {
      _measurements = List<MeasurementEntity>.from(widget.measurements!);
      _systemUnits = List<UnitEntity>.from(widget.systemUnits!);
      _syncSelectionWithCatalog();
    } else {
      _loadSystemCatalog();
    }
  }

  @override
  void didUpdateWidget(covariant ItemUnitsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.units != widget.units) {
      _syncSelectionWithCatalog();
    }
  }

  @override
  void dispose() {
    _factorController.dispose();
    super.dispose();
  }

  Future<UnitRepository> _resolveRepository() async {
    if (widget.unitRepository != null) return widget.unitRepository!;
    if (singelton.isRegistered<UnitRepository>()) {
      return singelton<UnitRepository>();
    }
    final prefs = await SharedPreferences.getInstance();
    return UnitRepositoryImpl(
      localDataSource: UnitLocalDataSourceImpl(sharedPreferences: prefs),
    );
  }

  Future<void> _loadSystemCatalog() async {
    setState(() => _isLoadingCatalog = true);
    try {
      final repo = await _resolveRepository();
      final results = await Future.wait([
        repo.getAllMeasurements(),
        repo.getSystemUnits(),
      ]);
      if (!mounted) return;
      setState(() {
        _measurements = results[0] as List<MeasurementEntity>;
        _systemUnits = results[1] as List<UnitEntity>;
        _isLoadingCatalog = false;
        _syncSelectionWithCatalog();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingCatalog = false);
    }
  }

  List<UnitEntity> _availableUnitsFor(int? measurementId) {
    final current = _normalizedUnits;
    return _systemUnits.where((u) {
      if (measurementId != null && u.measurementId != measurementId) {
        return false;
      }
      return !hasDuplicateUnitName(current, u.name);
    }).toList();
  }

  double _suggestedFactorFor(UnitEntity? picked) {
    if (picked == null) return 1.0;
    final itemBase = _itemBaseUnit;
    if (itemBase == null) return 1.0;
    if (picked.measurementId != null &&
        itemBase.measurementId == picked.measurementId) {
      final baseGlobal = _systemUnits
          .where(
            (u) =>
                u.id == itemBase.sourceUnitId ||
                (u.measurementId == itemBase.measurementId &&
                    normalizeUnitName(u.name) ==
                        normalizeUnitName(itemBase.name)),
          )
          .firstOrNull;
      if (baseGlobal != null && baseGlobal.factor > 0) {
        return roundUnitValue(picked.factor / baseGlobal.factor);
      }
    }
    return roundUnitValue(picked.factor);
  }

  String _formatFactor(double factor) {
    final rounded = roundUnitValue(factor);
    return rounded == rounded.roundToDouble()
        ? rounded.toInt().toString()
        : rounded.toString();
  }

  void _syncSelectionWithCatalog() {
    final available = _availableUnitsFor(_selectedMeasurementId);
    if (available.isEmpty) {
      _selectedSystemUnit = null;
      _factorController.text = '1';
      _factorError = null;
      return;
    }

    final stillAvailable =
        _selectedSystemUnit != null &&
        available.any((u) => u.id == _selectedSystemUnit!.id);
    _selectedSystemUnit = stillAvailable
        ? available.firstWhere((u) => u.id == _selectedSystemUnit!.id)
        : available.first;
    _factorController.text = _formatFactor(
      _suggestedFactorFor(_selectedSystemUnit),
    );
    _factorError = null;
  }

  String? _measurementNameFor(int? measurementId) {
    if (measurementId == null) return null;
    for (final m in _measurements) {
      if (m.id == measurementId) return m.name;
    }
    return null;
  }

  void _selectMeasurement(int? measurementId) {
    setState(() {
      _selectedMeasurementId = measurementId;
      _selectedSystemUnit = null;
      _syncSelectionWithCatalog();
    });
  }

  void _addSelectedUnit() {
    final picked = _selectedSystemUnit;
    if (picked == null) return;
    final l10n = AppLocalizations.of(context)!;
    final current = _normalizedUnits;

    if (hasDuplicateUnitName(current, picked.name)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.unitAlreadyAdded),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    final isFirst = current.isEmpty;
    final parsedFactor = isFirst
        ? 1.0
        : double.tryParse(_factorController.text.trim());
    if (parsedFactor == null || parsedFactor <= 0) {
      setState(() => _factorError = l10n.conversionFactorInvalid);
      return;
    }

    final updated = [
      ...current,
      UnitEntity(
        name: picked.name,
        symbol: picked.symbol,
        measurementId: picked.measurementId,
        factor: isFirst ? 1.0 : roundUnitValue(parsedFactor),
        itemId: widget.itemId ?? 0,
        isItemBaseUnit: isFirst,
        sourceUnitId: picked.id,
        barcodes: picked.barcodes,
      ),
    ];

    setState(() => _factorError = null);
    widget.onUnitsChanged(updated);
  }

  void _promoteToBase(int index) {
    final updated = _setItemBaseUnit(_normalizedUnits, index);
    widget.onUnitsChanged(updated);
  }

  void _removeUnit(int index) {
    final updated = List<UnitEntity>.from(_normalizedUnits)..removeAt(index);
    widget.onUnitsChanged(_setItemBaseUnit.ensureBaseUnit(updated));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentUnits = _normalizedUnits;
    final baseUnit = _itemBaseUnit;
    final availableUnits = _availableUnitsFor(_selectedMeasurementId);
    final effectiveSelected =
        (_selectedSystemUnit != null &&
            availableUnits.any((u) => u.id == _selectedSystemUnit!.id))
        ? availableUnits.firstWhere((u) => u.id == _selectedSystemUnit!.id)
        : (availableUnits.isNotEmpty ? availableUnits.first : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isLoadingCatalog)
          const Padding(
            padding: EdgeInsetsDirectional.only(bottom: 12),
            child: LinearProgressIndicator(),
          ),

        // 1. Measurement selector chips (الكل | العدد | الوزن | الحجم | الطول)
        if (_measurements.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(l10n.allMeasurements),
                selected: _selectedMeasurementId == null,
                onSelected: (_) => _selectMeasurement(null),
              ),
              ..._measurements.map(
                (m) => ChoiceChip(
                  label: Text(m.name),
                  selected: _selectedMeasurementId == m.id,
                  onSelected: (_) => _selectMeasurement(m.id),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],

        // 2. Simple inline unit picker + conversion factor + add button
        if (availableUnits.isNotEmpty) ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 520;
              final unitDropdown = DropdownButtonFormField<UnitEntity>(
                key: ValueKey(
                  'unit_picker_${_selectedMeasurementId}_${effectiveSelected?.id}_${availableUnits.length}',
                ),
                initialValue: effectiveSelected,
                isExpanded: true,
                decoration: buildAppInputDecoration(
                  label: l10n.unitName,
                  icon: Icons.straighten_outlined,
                ),
                items: availableUnits
                    .map(
                      (u) => DropdownMenuItem<UnitEntity>(
                        value: u,
                        child: Text(
                          u.displayLabel,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (u) {
                  setState(() {
                    _selectedSystemUnit = u;
                    _factorError = null;
                    _factorController.text = _formatFactor(
                      _suggestedFactorFor(u),
                    );
                  });
                },
              );

              final factorField = TextField(
                controller: _factorController,
                enabled: currentUnits.isNotEmpty,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addSelectedUnit(),
                onChanged: (_) {
                  if (_factorError != null) {
                    setState(() => _factorError = null);
                  }
                },
                decoration: buildAppInputDecoration(
                  label: l10n.conversionFactor,
                  icon: Icons.calculate_outlined,
                  hintText: baseUnit != null ? baseUnit.name : '1',
                ).copyWith(errorText: _factorError),
              );

              final addButton = SizedBox(
                height: 52,
                child: FilledButton.tonalIcon(
                  onPressed: effectiveSelected == null
                      ? null
                      : _addSelectedUnit,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.addUnit),
                ),
              );

              if (isCompact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    unitDropdown,
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: factorField),
                        const SizedBox(width: 8),
                        addButton,
                      ],
                    ),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: unitDropdown),
                  const SizedBox(width: 8),
                  SizedBox(width: 150, child: factorField),
                  const SizedBox(width: 8),
                  addButton,
                ],
              );
            },
          ),
          const SizedBox(height: 12),
        ] else if (!_isLoadingCatalog && _systemUnits.isEmpty) ...[
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 12),
            child: Text(
              l10n.noSystemUnitsAvailable,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],

        // 3. Clear, scannable list of units attached to this item
        if (currentUnits.isEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(vertical: 8),
            child: Text(
              l10n.noItemUnitsAdded,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          Column(
            children: List.generate(currentUnits.length, (index) {
              final unit = currentUnits[index];
              final isBase = unit.isItemBaseUnit;
              final measurementName = _measurementNameFor(unit.measurementId);
              final conversionText = isBase
                  ? l10n.itemBaseUnitBadge
                  : (baseUnit != null
                        ? '1 ${unit.name} = ${_formatFactor(unit.factor)} ${baseUnit.name}'
                        : '${l10n.factorPrefix} ${_formatFactor(unit.factor)}');

              return Container(
                margin: const EdgeInsetsDirectional.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isBase
                      ? AppTheme.warmOrange.withValues(alpha: 0.08)
                      : colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isBase
                        ? AppTheme.warmOrange.withValues(alpha: 0.6)
                        : colorScheme.outlineVariant,
                  ),
                ),
                child: ListTile(
                  dense: true,
                  contentPadding: const EdgeInsetsDirectional.only(
                    start: 12,
                    end: 6,
                  ),
                  leading: isBase
                      ? Tooltip(
                          message: l10n.itemBaseUnitBadge,
                          child: const Icon(
                            Icons.star,
                            color: AppTheme.warmOrange,
                          ),
                        )
                      : IconButton(
                          icon: const Icon(
                            Icons.star_border,
                            color: AppTheme.warmOrange,
                          ),
                          tooltip: l10n.setAsBaseUnit,
                          onPressed: () => _promoteToBase(index),
                        ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          unit.displayLabel,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (measurementName != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer.withValues(
                              alpha: 0.5,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            measurementName,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  subtitle: Text(
                    conversionText,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  trailing: isBase
                      ? null
                      : IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            color: colorScheme.error,
                          ),
                          tooltip: l10n.deleteUnit,
                          onPressed: () => _removeUnit(index),
                        ),
                ),
              );
            }),
          ),

        // 4. Optional shortcut to create a custom unit in the system catalog
        if (widget.onOpenAdvancedManager != null)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: widget.onOpenAdvancedManager,
              icon: const Icon(Icons.add_circle_outline, size: 18),
              label: Text(l10n.createCustomUnit),
            ),
          ),
      ],
    );
  }
}
