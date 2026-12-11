import 'package:flutter/material.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/measurement_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/repositories/unit_repository.dart';
import 'package:bokrah_retailer/app/features/units/domain/usecases/unit_usecases.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';

/// A reusable bottom sheet modal for managing item units using system-defined
/// measurements and units, with item-level base unit designation and
/// cross-measurement conversion factors relative to that item's base unit.
class ItemUnitsSheet extends StatefulWidget {
  final List<UnitEntity> units;
  final int? itemId;
  final ValueChanged<List<UnitEntity>> onUnitsChanged;
  final List<UnitEntity>? systemUnits;
  final List<MeasurementEntity>? measurements;
  final UnitRepository? unitRepository;

  const ItemUnitsSheet({
    super.key,
    required this.units,
    this.itemId,
    required this.onUnitsChanged,
    this.systemUnits,
    this.measurements,
    this.unitRepository,
  });

  /// Displays the units management sheet.
  static Future<void> show(
    BuildContext context, {
    required List<UnitEntity> units,
    int? itemId,
    required ValueChanged<List<UnitEntity>> onUnitsChanged,
    List<UnitEntity>? systemUnits,
    List<MeasurementEntity>? measurements,
    UnitRepository? unitRepository,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => ItemUnitsSheet(
        units: units,
        itemId: itemId,
        onUnitsChanged: onUnitsChanged,
        systemUnits: systemUnits,
        measurements: measurements,
        unitRepository: unitRepository,
      ),
    );
  }

  @override
  State<ItemUnitsSheet> createState() => _ItemUnitsSheetState();
}

class _ItemUnitsSheetState extends State<ItemUnitsSheet> {
  final SetItemBaseUnitUseCase _setItemBaseUnit = SetItemBaseUnitUseCase();
  late List<UnitEntity> _currentUnits;
  List<UnitEntity> _systemUnits = [];
  List<MeasurementEntity> _measurements = [];
  bool _isLoadingCatalog = false;

  UnitRepository? get _repository =>
      widget.unitRepository ??
      (singelton.isRegistered<UnitRepository>()
          ? singelton<UnitRepository>()
          : null);

  UnitEntity? get _itemBaseUnit =>
      _currentUnits.where((u) => u.isItemBaseUnit).firstOrNull ??
      (_currentUnits.isNotEmpty ? _currentUnits.first : null);

  @override
  void initState() {
    super.initState();
    _currentUnits = _setItemBaseUnit.ensureBaseUnit(List.from(widget.units));
    if (widget.systemUnits != null && widget.measurements != null) {
      _systemUnits = List.from(widget.systemUnits!);
      _measurements = List.from(widget.measurements!);
    } else {
      _loadSystemCatalog();
    }
  }

  Future<void> _loadSystemCatalog() async {
    final repo = _repository;
    if (repo == null) return;
    setState(() => _isLoadingCatalog = true);
    try {
      final results = await Future.wait([
        repo.getAllMeasurements(),
        repo.getSystemUnits(),
      ]);
      if (!mounted) return;
      setState(() {
        _measurements = results[0] as List<MeasurementEntity>;
        _systemUnits = results[1] as List<UnitEntity>;
        _isLoadingCatalog = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingCatalog = false);
    }
  }

  String? _measurementNameFor(int? measurementId) {
    if (measurementId == null) return null;
    for (final m in _measurements) {
      if (m.id == measurementId) return m.name;
    }
    return null;
  }

  String _formatFactor(double factor) {
    final rounded = roundUnitValue(factor);
    return rounded == rounded.roundToDouble()
        ? rounded.toInt().toString()
        : rounded.toString();
  }

  void _addUnitToItem(UnitEntity unit, {int? sourceUnitId}) {
    final l10n = AppLocalizations.of(context)!;
    final alreadyExists = hasDuplicateUnitName(_currentUnits, unit.name);
    if (alreadyExists) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.unitAlreadyAdded),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    final isFirst = _currentUnits.isEmpty;
    setState(() {
      _currentUnits.add(
        UnitEntity(
          name: unit.name,
          symbol: unit.symbol,
          measurementId: unit.measurementId,
          factor: isFirst ? 1.0 : roundUnitValue(unit.factor),
          itemId: widget.itemId ?? 0,
          isItemBaseUnit: isFirst,
          sourceUnitId: sourceUnitId ?? unit.sourceUnitId ?? unit.id,
          barcodes: unit.barcodes,
        ),
      );
    });
    widget.onUnitsChanged(_currentUnits);
  }

  void _promoteToItemBase(int index) {
    setState(() {
      _currentUnits = _setItemBaseUnit(_currentUnits, index);
    });
    widget.onUnitsChanged(_currentUnits);
  }

  Future<void> _showPickSystemUnitDialog() async {
    final picked = await showDialog<UnitEntity>(
      context: context,
      builder: (_) => _PickSystemUnitDialog(
        measurements: _measurements,
        systemUnits: _systemUnits,
        itemBaseUnit: _itemBaseUnit,
      ),
    );
    if (picked != null && mounted) {
      _addUnitToItem(picked, sourceUnitId: picked.sourceUnitId ?? picked.id);
    }
  }

  Future<void> _showCreateNewUnitDialog() async {
    final created = await showDialog<UnitEntity>(
      context: context,
      builder: (_) => _CreateCustomUnitDialog(
        measurements: _measurements,
        systemUnits: _systemUnits,
        itemUnits: _currentUnits,
        itemBaseUnit: _itemBaseUnit,
        onSaveToSystem: (newSystemUnit) async {
          final repo = _repository;
          if (repo != null) {
            final saved = await repo.saveUnit(newSystemUnit);
            if (saved != null && mounted) {
              setState(() {
                _systemUnits = [..._systemUnits, saved];
              });
            }
            return saved;
          }
          return newSystemUnit;
        },
      ),
    );
    if (created != null && mounted) {
      _addUnitToItem(created, sourceUnitId: created.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final baseUnit = _itemBaseUnit;

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      maxChildSize: 0.92,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scrollController) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.manageItemUnitsTitle,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.deepCobalt,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _showCreateNewUnitDialog,
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: Text(l10n.createCustomUnit),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _isLoadingCatalog
                      ? null
                      : _showPickSystemUnitDialog,
                  icon: const Icon(Icons.straighten_outlined, size: 18),
                  label: Text(l10n.addUnit),
                ),
              ],
            ),
            const Divider(height: 20),
            if (_isLoadingCatalog)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(),
              ),
            Expanded(
              child: _currentUnits.isEmpty
                  ? Center(
                      child: Text(
                        l10n.noItemUnitsAdded,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).disabledColor,
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      itemCount: _currentUnits.length,
                      itemBuilder: (context, index) {
                        final unit = _currentUnits[index];
                        final isBase = unit.isItemBaseUnit;
                        final measurementName = _measurementNameFor(
                          unit.measurementId,
                        );
                        final baseShortLabel = baseUnit != null
                            ? (baseUnit.symbol.trim().isNotEmpty
                                  ? baseUnit.symbol.trim()
                                  : baseUnit.name)
                            : null;
                        final unitShortLabel = unit.symbol.trim().isNotEmpty
                            ? unit.symbol.trim()
                            : unit.name;

                        return Card(
                          elevation: 0,
                          margin: const EdgeInsetsDirectional.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color: isBase
                                  ? AppTheme.warmOrange.withValues(alpha: 0.6)
                                  : Theme.of(context).dividerColor,
                            ),
                          ),
                          child: ListTile(
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    unit.displayLabel,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (measurementName != null) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding:
                                        const EdgeInsetsDirectional.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.primaryContainer
                                          .withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      measurementName,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onPrimaryContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              isBase
                                  ? l10n.itemBaseUnitBadge
                                  : (baseShortLabel != null
                                        ? '1 $unitShortLabel = ${_formatFactor(unit.factor)} $baseShortLabel'
                                        : '${l10n.factorPrefix} ${_formatFactor(unit.factor)}'),
                            ),
                            trailing: isBase
                                ? Tooltip(
                                    message: l10n.itemBaseUnitBadge,
                                    child: const Icon(
                                      Icons.star,
                                      color: AppTheme.warmOrange,
                                    ),
                                  )
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.star_border,
                                          color: AppTheme.warmOrange,
                                        ),
                                        tooltip: l10n.setAsBaseUnit,
                                        onPressed: () =>
                                            _promoteToItemBase(index),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: AppTheme.error,
                                        ),
                                        tooltip: l10n.deleteUnit,
                                        onPressed: () {
                                          setState(() {
                                            _currentUnits.removeAt(index);
                                          });
                                          widget.onUnitsChanged(_currentUnits);
                                        },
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
      ),
    );
  }
}

class _PickSystemUnitDialog extends StatefulWidget {
  final List<MeasurementEntity> measurements;
  final List<UnitEntity> systemUnits;
  final UnitEntity? itemBaseUnit;

  const _PickSystemUnitDialog({
    required this.measurements,
    required this.systemUnits,
    required this.itemBaseUnit,
  });

  @override
  State<_PickSystemUnitDialog> createState() => _PickSystemUnitDialogState();
}

class _PickSystemUnitDialogState extends State<_PickSystemUnitDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _factorController;
  int? _filterMeasurementId;
  UnitEntity? _selectedUnit;

  double _suggestedFactorFor(UnitEntity? picked) {
    if (picked == null) return 1.0;
    final itemBase = widget.itemBaseUnit;
    if (itemBase == null) return 1.0;
    // If both belong to the same global measurement, compute the exact ratio
    // from their global factors; otherwise default to the picked unit's factor
    // and let the user specify the cross-measurement ratio (e.g. 1 Sack = 25 kg).
    if (picked.measurementId != null &&
        itemBase.measurementId == picked.measurementId) {
      final baseGlobal = widget.systemUnits
          .where(
            (u) =>
                u.id == itemBase.sourceUnitId ||
                (u.measurementId == itemBase.measurementId &&
                    u.name.toLowerCase() == itemBase.name.toLowerCase()),
          )
          .firstOrNull;
      if (baseGlobal != null && baseGlobal.factor > 0) {
        return roundUnitValue(picked.factor / baseGlobal.factor);
      }
    }
    return roundUnitValue(picked.factor);
  }

  @override
  void initState() {
    super.initState();
    _selectedUnit = widget.systemUnits.isNotEmpty
        ? widget.systemUnits.first
        : null;
    _factorController = TextEditingController(
      text: _suggestedFactorFor(_selectedUnit).toString(),
    );
  }

  @override
  void dispose() {
    _factorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final filteredSystemUnits = _filterMeasurementId == null
        ? widget.systemUnits
        : widget.systemUnits
              .where((u) => u.measurementId == _filterMeasurementId)
              .toList();

    final effectiveSelected = filteredSystemUnits.contains(_selectedUnit)
        ? _selectedUnit
        : (filteredSystemUnits.isNotEmpty ? filteredSystemUnits.first : null);

    final itemBase = widget.itemBaseUnit;

    return AlertDialog(
      title: Text(
        l10n.pickSystemUnitTitle,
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
              if (widget.measurements.isNotEmpty) ...[
                DropdownButtonFormField<int?>(
                  initialValue: _filterMeasurementId,
                  decoration: InputDecoration(
                    labelText: l10n.selectMeasurement,
                    prefixIcon: const Icon(Icons.category_outlined),
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(l10n.allMeasurements),
                    ),
                    ...widget.measurements.map(
                      (m) => DropdownMenuItem<int?>(
                        value: m.id,
                        child: Text(m.name),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _filterMeasurementId = val;
                      final nextList = val == null
                          ? widget.systemUnits
                          : widget.systemUnits
                                .where((u) => u.measurementId == val)
                                .toList();
                      _selectedUnit = nextList.isNotEmpty
                          ? nextList.first
                          : null;
                      _factorController.text = _suggestedFactorFor(
                        _selectedUnit,
                      ).toString();
                    });
                  },
                ),
                const SizedBox(height: 12),
              ],
              if (filteredSystemUnits.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    l10n.noSystemUnitsAvailable,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else ...[
                DropdownButtonFormField<UnitEntity>(
                  initialValue: effectiveSelected,
                  decoration: InputDecoration(
                    labelText: l10n.unitName,
                    prefixIcon: const Icon(Icons.straighten_outlined),
                  ),
                  items: filteredSystemUnits
                      .map(
                        (u) => DropdownMenuItem<UnitEntity>(
                          value: u,
                          child: Text(u.displayLabel),
                        ),
                      )
                      .toList(),
                  onChanged: (u) {
                    setState(() {
                      _selectedUnit = u;
                      if (u != null) {
                        _factorController.text = _suggestedFactorFor(
                          u,
                        ).toString();
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _factorController,
                  decoration: InputDecoration(
                    labelText: l10n.conversionFactor,
                    hintText: itemBase != null && effectiveSelected != null
                        ? '1 ${effectiveSelected.displayLabel} = ? ${itemBase.displayLabel}'
                        : l10n.conversionFactorHint,
                    helperText: itemBase != null
                        ? '${l10n.relativeToItemBaseHint}: ${itemBase.displayLabel}'
                        : null,
                    prefixIcon: const Icon(Icons.calculate_outlined),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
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
          onPressed: effectiveSelected == null
              ? null
              : () {
                  if (!_formKey.currentState!.validate()) return;
                  final factor = roundUnitValue(
                    double.parse(_factorController.text.trim()),
                  );
                  Navigator.pop(
                    context,
                    effectiveSelected.copyWith(
                      factor: factor,
                      sourceUnitId: effectiveSelected.id,
                    ),
                  );
                },
          child: Text(l10n.addUnitToItem),
        ),
      ],
    );
  }
}

class _CreateCustomUnitDialog extends StatefulWidget {
  final List<MeasurementEntity> measurements;
  final List<UnitEntity> systemUnits;
  final List<UnitEntity> itemUnits;
  final UnitEntity? itemBaseUnit;
  final Future<UnitEntity?> Function(UnitEntity newSystemUnit) onSaveToSystem;

  const _CreateCustomUnitDialog({
    required this.measurements,
    required this.systemUnits,
    required this.itemUnits,
    required this.itemBaseUnit,
    required this.onSaveToSystem,
  });

  @override
  State<_CreateCustomUnitDialog> createState() =>
      _CreateCustomUnitDialogState();
}

class _CreateCustomUnitDialogState extends State<_CreateCustomUnitDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _symbolController = TextEditingController();
  final _factorController = TextEditingController(text: '1.0');
  int? _selectedMeasurementId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedMeasurementId = widget.measurements.isNotEmpty
        ? widget.measurements.first.id
        : null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _symbolController.dispose();
    _factorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final itemBase = widget.itemBaseUnit;

    return AlertDialog(
      title: Text(
        l10n.createCustomUnit,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.measurements.isNotEmpty) ...[
                DropdownButtonFormField<int?>(
                  initialValue: _selectedMeasurementId,
                  decoration: InputDecoration(
                    labelText: l10n.selectMeasurement,
                    prefixIcon: const Icon(Icons.category_outlined),
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(l10n.unassignedMeasurement),
                    ),
                    ...widget.measurements.map(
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
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.unitName,
                  hintText: l10n.unitNameHint,
                  prefixIcon: const Icon(Icons.straighten_outlined),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return l10n.unitNameRequired;
                  }
                  if (hasDuplicateUnitName(widget.systemUnits, v) ||
                      hasDuplicateUnitName(widget.itemUnits, v)) {
                    return l10n.unitNameDuplicate;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _symbolController,
                decoration: InputDecoration(
                  labelText: l10n.unitSymbol,
                  hintText: l10n.unitSymbolHint,
                  prefixIcon: const Icon(Icons.tag_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _factorController,
                decoration: InputDecoration(
                  labelText: l10n.conversionFactor,
                  hintText: itemBase != null
                      ? '1 ... = ? ${itemBase.displayLabel}'
                      : l10n.conversionFactorHint,
                  helperText: itemBase != null
                      ? '${l10n.relativeToItemBaseHint}: ${itemBase.displayLabel}'
                      : null,
                  prefixIcon: const Icon(Icons.calculate_outlined),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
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
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _isSaving
              ? null
              : () async {
                  if (!_formKey.currentState!.validate()) return;
                  setState(() => _isSaving = true);
                  final newSystemUnit = UnitEntity(
                    name: _nameController.text.trim(),
                    symbol: _symbolController.text.trim(),
                    measurementId: _selectedMeasurementId,
                    factor: roundUnitValue(
                      double.parse(_factorController.text.trim()),
                    ),
                    itemId: 0,
                  );
                  final saved = await widget.onSaveToSystem(newSystemUnit);
                  if (!context.mounted) return;
                  Navigator.pop(context, saved);
                },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
