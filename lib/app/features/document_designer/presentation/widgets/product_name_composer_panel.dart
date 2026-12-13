import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/product_name_composition.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/document_designer_labels.dart';
import 'package:flutter/material.dart';

class ProductNameComposerPanel extends StatelessWidget {
  final ProductNameComposition composition;
  final bool canEdit;
  final ValueChanged<ProductNameComposition> onChanged;

  const ProductNameComposerPanel({
    super.key,
    required this.composition,
    required this.canEdit,
    required this.onChanged,
  });

  List<({String value, String label})> _buildSeparators(AppLocalizations l10n) {
    return [
      (value: ' - ', label: ' - '),
      (value: ' | ', label: ' | '),
      (value: ' / ', label: ' / '),
      (value: ' ', label: l10n.docDesignerSpaceSeparator),
      (value: ', ', label: ', '),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final separators = _buildSeparators(l10n);
    final remaining = ProductNameField.values
        .where((f) => !composition.fields.contains(f))
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsetsDirectional.all(BkSpace.lg),
      children: [
        _FluentGroupCard(
          tokens: tokens,
          title: l10n.docDesignerSeparator,
          child: Wrap(
            spacing: BkSpace.xs,
            runSpacing: BkSpace.xs,
            children: separators
                .map((sep) {
                  final selected = composition.separator == sep.value;
                  return ChoiceChip(
                    label: Text(sep.label),
                    selected: selected,
                    onSelected: canEdit
                        ? (_) => onChanged(
                            composition.copyWith(separator: sep.value),
                          )
                        : null,
                  );
                })
                .toList(growable: false),
          ),
        ),
        const SizedBox(height: BkSpace.md),
        _FluentGroupCard(
          tokens: tokens,
          title: l10n.docDesignerSelectedFields,
          child: ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: canEdit,
            itemCount: composition.fields.length,
            onReorderItem: (oldIndex, newIndex) {
              if (!canEdit) return;
              final list = List<ProductNameField>.from(composition.fields);
              final moved = list.removeAt(oldIndex);
              list.insert(newIndex, moved);
              onChanged(composition.copyWith(fields: list));
            },
            itemBuilder: (context, index) {
              final field = composition.fields[index];
              return Padding(
                key: ValueKey(field.key),
                padding: const EdgeInsets.only(bottom: BkSpace.xs),
                child: Material(
                  color: tokens['background']!,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(BkRadius.sm),
                    side: BorderSide(
                      color: tokens['border']!,
                      width: BkBorderWidth.hairline,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    dense: true,
                    contentPadding: const EdgeInsetsDirectional.symmetric(
                      horizontal: BkSpace.sm,
                    ),
                    leading: Icon(
                      Icons.drag_indicator_rounded,
                      size: BkIconSize.small + 2,
                      color: tokens['muted']!,
                    ),
                    title: Text(
                      DocumentDesignerLabels.productFieldLabel(
                        field,
                        isArabic: isArabic,
                      ),
                      style: TextStyle(
                        fontSize: BkFontSize.small,
                        fontWeight: FontWeight.w500,
                        color: tokens['text']!,
                      ),
                    ),
                    trailing: canEdit && composition.fields.length > 1
                        ? IconButton(
                            icon: Icon(
                              Icons.close_rounded,
                              size: BkIconSize.small + 2,
                              color: tokens['muted']!,
                            ),
                            onPressed: () {
                              final updated = List<ProductNameField>.from(
                                composition.fields,
                              )..removeAt(index);
                              onChanged(composition.copyWith(fields: updated));
                            },
                          )
                        : null,
                  ),
                ),
              );
            },
          ),
        ),
        if (remaining.isNotEmpty) ...[
          const SizedBox(height: BkSpace.md),
          _FluentGroupCard(
            tokens: tokens,
            title: l10n.docDesignerAvailableFields,
            child: Wrap(
              spacing: BkSpace.xs,
              runSpacing: BkSpace.xs,
              children: remaining
                  .map((field) {
                    return ActionChip(
                      avatar: const Icon(Icons.add_rounded, size: 16),
                      label: Text(
                        DocumentDesignerLabels.productFieldLabel(
                          field,
                          isArabic: isArabic,
                        ),
                      ),
                      onPressed: canEdit
                          ? () {
                              final updated = List<ProductNameField>.from(
                                composition.fields,
                              )..add(field);
                              onChanged(composition.copyWith(fields: updated));
                            }
                          : null,
                    );
                  })
                  .toList(growable: false),
            ),
          ),
        ],
      ],
    );
  }
}

class _FluentGroupCard extends StatelessWidget {
  final Map<String, Color> tokens;
  final String title;
  final Widget child;

  const _FluentGroupCard({
    required this.tokens,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: tokens['surface']!,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.md),
        side: BorderSide(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(BkSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: BkFontSize.small,
                fontWeight: FontWeight.w600,
                color: tokens['text']!,
              ),
            ),
            const SizedBox(height: BkSpace.sm),
            child,
          ],
        ),
      ),
    );
  }
}
