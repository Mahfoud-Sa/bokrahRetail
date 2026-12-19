import 'package:flutter/material.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:bokrah_retailer/app/core/widgets/inputs/app_form_text_field.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/services/unit_engine.dart';

/// Clean, 1:N item-units editor for the Add/Edit Item form.
///
/// - The item itself owns [baseUnitName] (stored directly on `ItemEntity`).
/// - Additional packaging/larger units (e.g. `لفة = 305 متر`, `لفة = 500 متر`,
///   `كرتون = 12 لفة`) are attached to the item and resolved automatically by
///   [UnitEngine].
class ItemUnitsSection extends StatefulWidget {
  final String baseUnitName;
  final ValueChanged<String> onBaseUnitNameChanged;
  final List<UnitEntity> units;
  final int? itemId;
  final ValueChanged<List<UnitEntity>> onUnitsChanged;
  final List<String> quickBasePresets;

  const ItemUnitsSection({
    super.key,
    required this.baseUnitName,
    required this.onBaseUnitNameChanged,
    required this.units,
    this.itemId,
    required this.onUnitsChanged,
    this.quickBasePresets = const ['حبة', 'متر', 'كيلوجرام', 'لتر'],
  });

  @override
  State<ItemUnitsSection> createState() => _ItemUnitsSectionState();
}

class _ItemUnitsSectionState extends State<ItemUnitsSection> {
  late final TextEditingController _baseUnitController;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();

  int? _selectedParentId;
  String? _nameError;
  String? _quantityError;

  String get _effectiveBaseName {
    final trimmed = _baseUnitController.text.trim();
    return trimmed.isEmpty ? 'حبة' : trimmed;
  }

  /// Resolves the full chain, ensuring the base unit reflects [baseUnitName].
  List<UnitEntity> get _resolvedUnits {
    final baseName = _effectiveBaseName;
    if (widget.units.isEmpty) {
      return UnitEngine.resolveChain([
        UnitEntity(
          name: baseName,
          factor: 1.0,
          itemId: widget.itemId ?? 0,
          isItemBaseUnit: true,
        ),
      ]);
    }
    final resolved = UnitEngine.resolveChain(widget.units);
    return resolved.map((u) {
      if (!u.isItemBaseUnit) return u;
      return u.name == baseName ? u : u.copyWith(name: baseName);
    }).toList();
  }

  UnitEntity get _baseUnit =>
      _resolvedUnits.firstWhere((u) => u.isItemBaseUnit);

  List<UnitEntity> get _extraUnits =>
      _resolvedUnits.where((u) => !u.isItemBaseUnit).toList();

  @override
  void initState() {
    super.initState();
    _baseUnitController = TextEditingController(
      text: widget.baseUnitName.trim().isEmpty
          ? 'حبة'
          : widget.baseUnitName.trim(),
    );
    _selectedParentId = _baseUnit.id;
  }

  @override
  void didUpdateWidget(covariant ItemUnitsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incomingBase = widget.baseUnitName.trim();
    if (incomingBase.isNotEmpty &&
        incomingBase != _baseUnitController.text.trim()) {
      _baseUnitController.text = incomingBase;
    }
    final resolved = _resolvedUnits;
    if (_selectedParentId == null ||
        !resolved.any((u) => u.id == _selectedParentId)) {
      _selectedParentId = _baseUnit.id;
    }
  }

  @override
  void dispose() {
    _baseUnitController.dispose();
    _nameController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  void _updateBaseUnitName(String rawName) {
    final trimmed = rawName.trim();
    final effective = trimmed.isEmpty ? 'حبة' : trimmed;
    // Emit the raw (possibly empty) value so the parent does not echo a
    // fallback back into this field while the user is clearing it.
    widget.onBaseUnitNameChanged(trimmed);

    final resolved = _resolvedUnits;
    final synced = resolved.map((u) {
      return u.isItemBaseUnit ? u.copyWith(name: effective) : u;
    }).toList();
    widget.onUnitsChanged(synced);
  }

  void _addUnit() {
    final l10n = AppLocalizations.of(context)!;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = l10n.unitNameRequired);
      return;
    }

    final parsedQty = double.tryParse(_quantityController.text.trim());
    if (parsedQty == null || parsedQty <= 0) {
      setState(() => _quantityError = l10n.conversionFactorInvalid);
      return;
    }

    final resolved = _resolvedUnits;
    final parentId = _selectedParentId ?? _baseUnit.id;
    final previewFactor = UnitEngine.previewFactorToBase(
      resolved,
      quantityInParent: parsedQty,
      parentUnitId: parentId,
    );

    if (UnitEngine.isExactDuplicate(
      resolved,
      name: name,
      resolvedFactor: previewFactor,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.unitAlreadyAdded),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    final updated = UnitEngine.addUnit(
      currentUnits: resolved,
      name: name,
      quantityInParent: parsedQty,
      parentUnitId: parentId,
      itemId: widget.itemId ?? 0,
    );

    setState(() {
      _nameError = null;
      _quantityError = null;
      _nameController.clear();
      _quantityController.clear();
      // Default back to the item's base unit so adding لفة 305م then لفة 500م
      // is effortless; user can pick a previous unit when chaining (e.g. كرتون = 12 لفة).
      _selectedParentId = _baseUnit.id;
    });
    widget.onUnitsChanged(updated);
  }

  Future<void> _showHelpDialog() {
    return showDialog<void>(
      context: context,
      builder: (_) => const _ItemUnitsHelpDialog(),
    );
  }

  Future<void> _showGeneralNameDialog(UnitEntity unit) async {
    final resolved = _resolvedUnits;
    final result = await showDialog<String?>(
      context: context,
      builder: (_) => _GeneralNameDialog(
        initialValue: unit.generalName ?? '',
        hintText: UnitEngine.smartDisplayName(unit, resolved),
      ),
    );
    if (result == null || !mounted) return;
    final updated = UnitEngine.updateGeneralName(
      resolved,
      unitId: unit.id!,
      generalName: result,
    );
    widget.onUnitsChanged(updated);
  }

  String? _buildLivePreview(List<UnitEntity> resolved) {
    final name = _nameController.text.trim();
    final qty = double.tryParse(_quantityController.text.trim());
    if (name.isEmpty || qty == null || qty <= 0) return null;

    final base = resolved.firstWhere((u) => u.isItemBaseUnit);
    final parent =
        resolved.where((u) => u.id == _selectedParentId).firstOrNull ?? base;
    final totalInBase = UnitEngine.previewFactorToBase(
      resolved,
      quantityInParent: qty,
      parentUnitId: parent.id,
    );

    if (parent.id != base.id) {
      final parentLabel = UnitEngine.smartDisplayName(parent, resolved);
      return '1 $name = ${UnitEngine.formatNumber(qty)} $parentLabel = ${UnitEngine.formatNumber(totalInBase)} ${base.name}';
    }
    return '1 $name = ${UnitEngine.formatNumber(totalInBase)} ${base.name}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final resolved = _resolvedUnits;
    final base = _baseUnit;
    final extraUnits = _extraUnits;
    final effectiveParentId =
        (_selectedParentId != null &&
            resolved.any((u) => u.id == _selectedParentId))
        ? _selectedParentId!
        : base.id!;
    final livePreview = _buildLivePreview(resolved);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              Icons.straighten_outlined,
              size: 18,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.manageItemUnitsTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.help_outline_rounded,
                size: 20,
                color: colorScheme.primary,
              ),
              tooltip: l10n.itemUnitsHelpTooltip,
              visualDensity: VisualDensity.compact,
              onPressed: _showHelpDialog,
            ),
          ],
        ),
        const SizedBox(height: 8),
        // 1. Base unit (lives on the Item itself)
        TextField(
          controller: _baseUnitController,
          textInputAction: TextInputAction.next,
          onChanged: (val) {
            setState(() {});
            _updateBaseUnitName(val);
          },
          decoration: buildAppInputDecoration(
            label: l10n.itemBaseUnitBadge,
            icon: Icons.star_outline,
            hintText: l10n.unitNameHint,
          ),
        ),
        if (widget.quickBasePresets.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: widget.quickBasePresets.map((preset) {
              final selected =
                  normalizeUnitName(_effectiveBaseName) ==
                  normalizeUnitName(preset);
              return ChoiceChip(
                label: Text(preset),
                selected: selected,
                onSelected: (_) {
                  setState(() => _baseUnitController.text = preset);
                  _updateBaseUnitName(preset);
                },
              );
            }).toList(),
          ),
        ],

        const Divider(height: 24),

        // 2. Add additional unit (Item 1 : N Units)
        LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 580;

            final nameField = TextField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                setState(() {
                  if (_nameError != null) _nameError = null;
                });
              },
              decoration: buildAppInputDecoration(
                label: l10n.unitName,
                icon: Icons.straighten_outlined,
                hintText: l10n.unitNameHint,
              ).copyWith(errorText: _nameError),
            );

            final quantityField = TextField(
              controller: _quantityController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _addUnit(),
              onChanged: (_) {
                setState(() {
                  if (_quantityError != null) _quantityError = null;
                });
              },
              decoration: buildAppInputDecoration(
                label: l10n.conversionFactor,
                icon: Icons.calculate_outlined,
                hintText: '305 / 500 / 12',
              ).copyWith(errorText: _quantityError),
            );

            final parentDropdown = DropdownButtonFormField<int>(
              key: ValueKey(
                'parent_${effectiveParentId}_${resolved.length}_${base.name}',
              ),
              initialValue: effectiveParentId,
              isExpanded: true,
              decoration: buildAppInputDecoration(
                label: l10n.purchaseGridUnitColumn,
                icon: Icons.link_outlined,
              ),
              items: resolved
                  .map(
                    (u) => DropdownMenuItem<int>(
                      value: u.id,
                      child: Text(
                        UnitEngine.smartDisplayName(u, resolved),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (id) {
                if (id != null) {
                  setState(() => _selectedParentId = id);
                }
              },
            );

            final addButton = SizedBox(
              height: 52,
              child: FilledButton.tonalIcon(
                onPressed: _addUnit,
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n.addUnit),
              ),
            );

            if (isCompact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  nameField,
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: quantityField),
                      const SizedBox(width: 8),
                      Expanded(child: parentDropdown),
                    ],
                  ),
                  const SizedBox(height: 8),
                  addButton,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: nameField),
                const SizedBox(width: 8),
                SizedBox(width: 135, child: quantityField),
                const SizedBox(width: 8),
                Expanded(flex: 3, child: parentDropdown),
                const SizedBox(width: 8),
                addButton,
              ],
            );
          },
        ),

        if (livePreview != null) ...[
          const SizedBox(height: 8),
          Text(
            livePreview,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.primary,
            ),
          ),
        ],

        // 3. Only the extra/packaging units attached to this item
        if (extraUnits.isNotEmpty) ...[
          const SizedBox(height: 12),
          ...extraUnits.map((unit) {
            final displayName = UnitEngine.smartDisplayName(unit, resolved);
            final equation = UnitEngine.conversionEquation(unit, resolved);
            final isSharedName = UnitEngine.hasSharedName(unit, resolved);

            return Container(
              margin: const EdgeInsetsDirectional.only(bottom: 8),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: ListTile(
                dense: true,
                contentPadding: const EdgeInsetsDirectional.only(
                  start: 12,
                  end: 6,
                ),
                title: Text(
                  displayName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  equation,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSharedName || unit.generalName != null)
                      IconButton(
                        icon: Icon(
                          Icons.label_outline,
                          color: colorScheme.primary,
                        ),
                        tooltip: l10n.editUnit,
                        onPressed: () => _showGeneralNameDialog(unit),
                      ),
                    IconButton(
                      icon: Icon(
                        Icons.delete_outline,
                        color: colorScheme.error,
                      ),
                      tooltip: l10n.deleteUnit,
                      onPressed: () {
                        widget.onUnitsChanged(
                          UnitEngine.removeUnit(resolved, unit.id!),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _GeneralNameDialog extends StatefulWidget {
  final String initialValue;
  final String hintText;

  const _GeneralNameDialog({
    required this.initialValue,
    required this.hintText,
  });

  @override
  State<_GeneralNameDialog> createState() => _GeneralNameDialogState();
}

class _GeneralNameDialogState extends State<_GeneralNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.editUnit),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: buildAppInputDecoration(
          label: l10n.unitName,
          icon: Icons.label_outline,
          hintText: widget.hintText,
        ),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _ItemUnitsHelpDialog extends StatelessWidget {
  const _ItemUnitsHelpDialog();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AlertDialog(
      title: Row(
        children: [
          Icon(
            Icons.help_outline_rounded,
            color: colorScheme.primary,
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(l10n.itemUnitsHelpTitle)),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HelpStepTile(
                icon: Icons.star_outline,
                title: l10n.itemUnitsHelpStep1Title,
                body: l10n.itemUnitsHelpStep1Body,
              ),
              const SizedBox(height: 12),
              _HelpStepTile(
                icon: Icons.straighten_outlined,
                title: l10n.itemUnitsHelpStep2Title,
                body: l10n.itemUnitsHelpStep2Body,
              ),
              const SizedBox(height: 12),
              _HelpStepTile(
                icon: Icons.link_outlined,
                title: l10n.itemUnitsHelpStep3Title,
                body: l10n.itemUnitsHelpStep3Body,
              ),
              const SizedBox(height: 12),
              _HelpStepTile(
                icon: Icons.label_outline,
                title: l10n.itemUnitsHelpStep4Title,
                body: l10n.itemUnitsHelpStep4Body,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsetsDirectional.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.itemUnitsHelpExampleTitle,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.itemUnitsHelpExampleBody,
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}

class _HelpStepTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _HelpStepTile({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsetsDirectional.all(6),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: colorScheme.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
