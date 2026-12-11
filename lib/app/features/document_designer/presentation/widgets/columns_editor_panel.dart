import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/document_designer_labels.dart';
import 'package:flutter/material.dart';

class ColumnsEditorPanel extends StatelessWidget {
  final List<DocumentColumnConfig> columns;
  final bool canEdit;
  final ValueChanged<DocumentColumnConfig> onUpdateColumn;
  final void Function(int oldIndex, int newIndex) onReorder;

  const ColumnsEditorPanel({
    super.key,
    required this.columns,
    required this.canEdit,
    required this.onUpdateColumn,
    required this.onReorder,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return ReorderableListView.builder(
      padding: const EdgeInsets.all(BkSpace.md),
      buildDefaultDragHandles: canEdit,
      itemCount: columns.length,
      onReorderItem: (oldIndex, newIndex) {
        if (!canEdit) return;
        onReorder(oldIndex, newIndex);
      },
      itemBuilder: (context, index) {
        final col = columns[index];
        return Card(
          key: ValueKey(col.type.key),
          margin: const EdgeInsets.only(bottom: BkSpace.sm),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(BkSpace.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.drag_handle, size: 18),
                    const SizedBox(width: BkSpace.xs),
                    Expanded(
                      child: Text(
                        DocumentDesignerLabels.columnLabel(
                          col.type,
                          isArabic: isArabic,
                        ),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    Switch(
                      value: col.visible,
                      onChanged: canEdit
                          ? (val) => onUpdateColumn(col.copyWith(visible: val))
                          : null,
                    ),
                  ],
                ),
                if (col.visible) ...[
                  const SizedBox(height: BkSpace.xs),
                  SegmentedButton<DocumentColumnAlignment>(
                    segments: [
                      ButtonSegment(
                        value: DocumentColumnAlignment.start,
                        label: Text(l10n.docDesignerAlignStart),
                      ),
                      ButtonSegment(
                        value: DocumentColumnAlignment.center,
                        label: Text(l10n.docDesignerAlignCenter),
                      ),
                      ButtonSegment(
                        value: DocumentColumnAlignment.end,
                        label: Text(l10n.docDesignerAlignEnd),
                      ),
                    ],
                    selected: {col.alignment},
                    onSelectionChanged: canEdit
                        ? (set) =>
                              onUpdateColumn(col.copyWith(alignment: set.first))
                        : null,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
