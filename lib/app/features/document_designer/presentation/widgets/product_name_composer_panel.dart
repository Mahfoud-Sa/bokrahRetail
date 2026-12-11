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

  static const List<({String value, String label})> _separators = [
    (value: ' - ', label: ' - '),
    (value: ' | ', label: ' | '),
    (value: ' / ', label: ' / '),
    (value: ' ', label: 'Space'),
    (value: ', ', label: ', '),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final remaining = ProductNameField.values
        .where((f) => !composition.fields.contains(f))
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsetsDirectional.all(BkSpace.md),
      children: [
        Text(
          l10n.docDesignerSeparator,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: BkSpace.xs),
        Wrap(
          spacing: BkSpace.xs,
          runSpacing: BkSpace.xs,
          children: _separators.map((sep) {
            final selected = composition.separator == sep.value;
            return ChoiceChip(
              label: Text(sep.label),
              selected: selected,
              onSelected: canEdit
                  ? (_) => onChanged(composition.copyWith(separator: sep.value))
                  : null,
            );
          }).toList(growable: false),
        ),
        const SizedBox(height: BkSpace.lg),
        Text(
          l10n.docDesignerSelectedFields,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: BkSpace.xs),
        ReorderableListView.builder(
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
            return Card(
              key: ValueKey(field.key),
              margin: const EdgeInsets.only(bottom: BkSpace.xs),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.drag_handle),
                title: Text(
                  DocumentDesignerLabels.productFieldLabel(
                    field,
                    isArabic: isArabic,
                  ),
                ),
                trailing: canEdit && composition.fields.length > 1
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          final updated = List<ProductNameField>.from(
                            composition.fields,
                          )..removeAt(index);
                          onChanged(composition.copyWith(fields: updated));
                        },
                      )
                    : null,
              ),
            );
          },
        ),
        if (remaining.isNotEmpty) ...[
          const SizedBox(height: BkSpace.lg),
          Text(
            l10n.docDesignerAvailableFields,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: BkSpace.xs),
          Wrap(
            spacing: BkSpace.xs,
            runSpacing: BkSpace.xs,
            children: remaining.map((field) {
              return ActionChip(
                avatar: const Icon(Icons.add, size: 16),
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
            }).toList(growable: false),
          ),
        ],
      ],
    );
  }
}
