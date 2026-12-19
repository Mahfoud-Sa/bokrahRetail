import 'package:flutter/material.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_ai_suggestion.dart';
import 'package:bokrah_retailer/app/features/units/domain/services/unit_engine.dart';

/// Selectable fields produced by [ItemAiSuggestion].
enum ItemAiField {
  subname,
  usageStatus,
  popularNames,
  department,
  category,
  company,
  brand,
  manufactureYear,
  shortDescription,
  fullDescription,
  units,
  colors,
  advantages,
}

/// Interactive review dialog that lets the user inspect and selectively apply
/// AI-generated item fields before mutating the form.
class ItemAiSuggestionDialog extends StatefulWidget {
  final ItemAiSuggestion suggestion;
  final Set<ItemAiField> emptyFields;
  final String? departmentLabel;
  final String? categoryLabel;
  final String? companyLabel;
  final VoidCallback? onConfigureAi;

  const ItemAiSuggestionDialog({
    super.key,
    required this.suggestion,
    required this.emptyFields,
    this.departmentLabel,
    this.categoryLabel,
    this.companyLabel,
    this.onConfigureAi,
  });

  static Future<Set<ItemAiField>?> show(
    BuildContext context, {
    required ItemAiSuggestion suggestion,
    required Set<ItemAiField> emptyFields,
    String? departmentLabel,
    String? categoryLabel,
    String? companyLabel,
    VoidCallback? onConfigureAi,
  }) {
    return showDialog<Set<ItemAiField>>(
      context: context,
      builder: (_) => ItemAiSuggestionDialog(
        suggestion: suggestion,
        emptyFields: emptyFields,
        departmentLabel: departmentLabel,
        categoryLabel: categoryLabel,
        companyLabel: companyLabel,
        onConfigureAi: onConfigureAi,
      ),
    );
  }

  @override
  State<ItemAiSuggestionDialog> createState() => _ItemAiSuggestionDialogState();
}

class _ItemAiSuggestionDialogState extends State<ItemAiSuggestionDialog> {
  late Set<ItemAiField> _selected;
  late List<_FieldEntry> _entries;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _entries = _buildEntries(context);
    if (!_initialized) {
      _initialized = true;
      _selected = _entries
          .where((e) => widget.emptyFields.contains(e.field))
          .map((e) => e.field)
          .toSet();
    }
  }

  List<_FieldEntry> _buildEntries(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final s = widget.suggestion;
    final entries = <_FieldEntry>[];

    if (s.baseUnitName != null && s.baseUnitName!.trim().isNotEmpty) {
      final base = s.baseUnitName!.trim();
      final parts = <String>[base];
      for (final u in s.extraUnits) {
        final parent = u.parentUnitName ?? base;
        parts.add(
          '${u.name} = ${UnitEngine.formatNumber(u.quantityInParent)} $parent',
        );
      }
      entries.add(
        _FieldEntry(
          field: ItemAiField.units,
          icon: Icons.straighten_outlined,
          label: l10n.aiAutoFillFieldUnits,
          preview: parts.join('  •  '),
        ),
      );
    }

    if (s.subname != null && s.subname!.trim().isNotEmpty) {
      entries.add(
        _FieldEntry(
          field: ItemAiField.subname,
          icon: Icons.subtitles_outlined,
          label: l10n.aiAutoFillFieldSubname,
          preview: s.subname!.trim(),
        ),
      );
    }

    if (s.usageStatus != null) {
      entries.add(
        _FieldEntry(
          field: ItemAiField.usageStatus,
          icon: Icons.verified_outlined,
          label: l10n.aiAutoFillFieldUsageStatus,
          preview: isArabic ? s.usageStatus!.labelAr : s.usageStatus!.labelEn,
        ),
      );
    }

    if (s.departmentId != null &&
        widget.departmentLabel != null &&
        widget.departmentLabel!.isNotEmpty) {
      entries.add(
        _FieldEntry(
          field: ItemAiField.department,
          icon: Icons.account_tree_outlined,
          label: l10n.aiAutoFillFieldDepartment,
          preview: widget.departmentLabel!,
        ),
      );
    }

    if (s.categoryId != null &&
        widget.categoryLabel != null &&
        widget.categoryLabel!.isNotEmpty) {
      entries.add(
        _FieldEntry(
          field: ItemAiField.category,
          icon: Icons.category_outlined,
          label: l10n.aiAutoFillFieldCategory,
          preview: widget.categoryLabel!,
        ),
      );
    }

    final resolvedCompany = widget.companyLabel?.trim().isNotEmpty == true
        ? widget.companyLabel!.trim()
        : s.companyName?.trim();
    if (resolvedCompany != null && resolvedCompany.isNotEmpty) {
      entries.add(
        _FieldEntry(
          field: ItemAiField.company,
          icon: Icons.business_outlined,
          label: l10n.aiAutoFillFieldCompany,
          preview: resolvedCompany,
        ),
      );
    }

    if (s.brand != null && s.brand!.trim().isNotEmpty) {
      entries.add(
        _FieldEntry(
          field: ItemAiField.brand,
          icon: Icons.workspace_premium_outlined,
          label: l10n.aiAutoFillFieldBrand,
          preview: s.brand!.trim(),
        ),
      );
    }

    if (s.manufactureYear != null) {
      entries.add(
        _FieldEntry(
          field: ItemAiField.manufactureYear,
          icon: Icons.calendar_today_outlined,
          label: l10n.aiAutoFillFieldYear,
          preview: s.manufactureYear.toString(),
        ),
      );
    }

    if (s.popularNames.isNotEmpty) {
      entries.add(
        _FieldEntry(
          field: ItemAiField.popularNames,
          icon: Icons.label_outline,
          label: l10n.aiAutoFillFieldPopularNames,
          preview: s.popularNames.join('، '),
        ),
      );
    }

    if (s.shortDescription != null && s.shortDescription!.trim().isNotEmpty) {
      entries.add(
        _FieldEntry(
          field: ItemAiField.shortDescription,
          icon: Icons.short_text,
          label: l10n.aiAutoFillFieldShortDescription,
          preview: s.shortDescription!.trim(),
        ),
      );
    }

    if (s.fullDescription != null && s.fullDescription!.trim().isNotEmpty) {
      entries.add(
        _FieldEntry(
          field: ItemAiField.fullDescription,
          icon: Icons.description_outlined,
          label: l10n.aiAutoFillFieldFullDescription,
          preview: s.fullDescription!.trim(),
        ),
      );
    }

    if (s.colors.isNotEmpty) {
      entries.add(
        _FieldEntry(
          field: ItemAiField.colors,
          icon: Icons.palette_outlined,
          label: l10n.aiAutoFillFieldColors,
          preview: s.colors.join('، '),
        ),
      );
    }

    if (s.advantages.isNotEmpty) {
      entries.add(
        _FieldEntry(
          field: ItemAiField.advantages,
          icon: Icons.star_outline,
          label: l10n.aiAutoFillFieldAdvantages,
          preview: s.advantages.map((a) => '• $a').join('\n'),
        ),
      );
    }

    return entries;
  }

  String _sourceLabel(AppLocalizations l10n) {
    return switch (widget.suggestion.source) {
      ItemAiSuggestionSource.gemini => l10n.aiAutoFillSourceGemini,
      ItemAiSuggestionSource.openai => l10n.aiAutoFillSourceOpenAi,
      ItemAiSuggestionSource.localFallback => l10n.aiAutoFillSourceOffline,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.auto_awesome, color: colors.primary, size: 22),
          const SizedBox(width: 8),
          Expanded(child: Text(l10n.aiAutoFillDialogTitle)),
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 10,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _sourceLabel(l10n),
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (widget.onConfigureAi != null) ...[
            const SizedBox(width: 4),
            IconButton(
              key: const ValueKey('ai_suggestion_configure_button'),
              tooltip: l10n.aiSettingsConfigureButton,
              icon: const Icon(Icons.settings_outlined, size: 20),
              onPressed: () {
                Navigator.pop(context);
                widget.onConfigureAi!.call();
              },
            ),
          ],
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.aiAutoFillDialogSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (widget.suggestion.fallbackReason != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsetsDirectional.all(10),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: colors.onSecondaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.aiAutoFillFallbackNotice,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ActionChip(
                  label: Text(l10n.aiAutoFillSelectEmptyOnly),
                  onPressed: () {
                    setState(() {
                      _selected = _entries
                          .where((e) => widget.emptyFields.contains(e.field))
                          .map((e) => e.field)
                          .toSet();
                    });
                  },
                ),
                ActionChip(
                  label: Text(l10n.aiAutoFillSelectAll),
                  onPressed: () {
                    setState(() {
                      _selected = _entries.map((e) => e.field).toSet();
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.only(top: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var index = 0; index < _entries.length; index++) ...[
                      if (index > 0) const SizedBox(height: 6),
                      _buildEntryTile(
                        context,
                        _entries[index],
                        theme,
                        colors,
                        l10n,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton.icon(
          key: const ValueKey('ai_autofill_apply_button'),
          onPressed: _selected.isEmpty
              ? null
              : () => Navigator.pop(context, Set<ItemAiField>.from(_selected)),
          icon: const Icon(Icons.check, size: 18),
          label: Text(l10n.aiAutoFillApplySelected),
        ),
      ],
    );
  }

  Widget _buildEntryTile(
    BuildContext context,
    _FieldEntry entry,
    ThemeData theme,
    ColorScheme colors,
    AppLocalizations l10n,
  ) {
    final isChecked = _selected.contains(entry.field);
    final isAlreadyFilled = !widget.emptyFields.contains(entry.field);

    return Material(
      color: isChecked
          ? colors.primaryContainer.withValues(alpha: 0.2)
          : colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isChecked
              ? colors.primary.withValues(alpha: 0.5)
              : colors.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: CheckboxListTile(
        value: isChecked,
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        onChanged: (val) {
          setState(() {
            if (val == true) {
              _selected.add(entry.field);
            } else {
              _selected.remove(entry.field);
            }
          });
        },
        title: Row(
          children: [
            Icon(entry.icon, size: 16, color: colors.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                entry.label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (isAlreadyFilled)
              Text(
                l10n.aiAutoFillAlreadyFilledHint,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.tertiary,
                ),
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsetsDirectional.only(top: 4),
          child: Text(
            entry.preview,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldEntry {
  final ItemAiField field;
  final IconData icon;
  final String label;
  final String preview;

  const _FieldEntry({
    required this.field,
    required this.icon,
    required this.label,
    required this.preview,
  });
}
