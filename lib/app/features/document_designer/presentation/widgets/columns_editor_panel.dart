import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_layout_helper.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/document_designer_labels.dart';
import 'package:flutter/material.dart';

class ColumnsEditorPanel extends StatefulWidget {
  final String templateId;
  final int syncRevision;
  final DocumentType documentType;
  final List<DocumentColumnConfig> columns;
  final bool canEdit;
  final ValueChanged<DocumentColumnConfig> onUpdateColumn;
  final void Function(int oldIndex, int newIndex) onReorder;

  const ColumnsEditorPanel({
    super.key,
    required this.templateId,
    required this.syncRevision,
    required this.documentType,
    required this.columns,
    required this.canEdit,
    required this.onUpdateColumn,
    required this.onReorder,
  });

  @override
  State<ColumnsEditorPanel> createState() => _ColumnsEditorPanelState();
}

class _ColumnsEditorPanelState extends State<ColumnsEditorPanel> {
  final Map<DocumentColumnType, TextEditingController> _arControllers = {};
  final Map<DocumentColumnType, TextEditingController> _enControllers = {};

  @override
  void initState() {
    super.initState();
    _syncControllers(force: true);
  }

  @override
  void didUpdateWidget(covariant ColumnsEditorPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldReset =
        oldWidget.templateId != widget.templateId ||
        oldWidget.syncRevision != widget.syncRevision;
    _syncControllers(force: shouldReset);
  }

  void _syncControllers({required bool force}) {
    final activeTypes = widget.columns.map((c) => c.type).toSet();
    final staleTypes = _arControllers.keys
        .where((type) => !activeTypes.contains(type))
        .toList(growable: false);
    for (final type in staleTypes) {
      _arControllers.remove(type)?.dispose();
      _enControllers.remove(type)?.dispose();
    }

    for (final col in widget.columns) {
      final arCtrl = _arControllers.putIfAbsent(
        col.type,
        () => TextEditingController(text: col.customLabelAr ?? ''),
      );
      final enCtrl = _enControllers.putIfAbsent(
        col.type,
        () => TextEditingController(text: col.customLabelEn ?? ''),
      );
      if (force) {
        final nextAr = col.customLabelAr ?? '';
        if (arCtrl.text != nextAr) arCtrl.text = nextAr;
        final nextEn = col.customLabelEn ?? '';
        if (enCtrl.text != nextEn) enCtrl.text = nextEn;
      }
    }
  }

  @override
  void dispose() {
    for (final ctrl in _arControllers.values) {
      ctrl.dispose();
    }
    for (final ctrl in _enControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return ReorderableListView.builder(
      padding: const EdgeInsets.all(BkSpace.lg),
      buildDefaultDragHandles: widget.canEdit,
      itemCount: widget.columns.length,
      onReorderItem: (oldIndex, newIndex) {
        if (!widget.canEdit) return;
        widget.onReorder(oldIndex, newIndex);
      },
      itemBuilder: (context, index) {
        final col = widget.columns[index];
        final defaultLabelAr = DocumentLayoutHelper.resolveColumnLabel(
          DocumentColumnConfig(type: col.type),
          documentType: widget.documentType,
          isArabic: true,
        );
        final defaultLabelEn = DocumentLayoutHelper.resolveColumnLabel(
          DocumentColumnConfig(type: col.type),
          documentType: widget.documentType,
          isArabic: false,
        );

        return Padding(
          key: ValueKey(col.type.key),
          padding: const EdgeInsets.only(bottom: BkSpace.sm),
          child: Material(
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
                  Row(
                    children: [
                      Icon(
                        Icons.drag_indicator_rounded,
                        size: BkIconSize.small + 2,
                        color: tokens['muted']!,
                      ),
                      const SizedBox(width: BkSpace.xs),
                      Expanded(
                        child: Text(
                          DocumentDesignerLabels.columnLabel(
                            col.type,
                            isArabic: isArabic,
                          ),
                          style: TextStyle(
                            fontSize: BkFontSize.small,
                            fontWeight: FontWeight.w600,
                            color: tokens['text']!,
                          ),
                        ),
                      ),
                      Switch(
                        value: col.visible,
                        onChanged: widget.canEdit
                            ? (val) => widget.onUpdateColumn(
                                col.copyWith(visible: val),
                              )
                            : null,
                      ),
                    ],
                  ),
                  if (col.visible) ...[
                    const SizedBox(height: BkSpace.sm),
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
                      onSelectionChanged: widget.canEdit
                          ? (set) => widget.onUpdateColumn(
                              col.copyWith(alignment: set.first),
                            )
                          : null,
                    ),
                    const SizedBox(height: BkSpace.sm),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: ValueKey('col_label_ar_${col.type.key}'),
                            controller: _arControllers[col.type],
                            enabled: widget.canEdit,
                            decoration: InputDecoration(
                              labelText: l10n.docDesignerColumnLabelAr,
                              hintText: defaultLabelAr,
                              isDense: true,
                              contentPadding:
                                  const EdgeInsetsDirectional.symmetric(
                                    horizontal: BkSpace.md,
                                    vertical: BkSpace.sm + 2,
                                  ),
                            ),
                            onChanged: (val) => widget.onUpdateColumn(
                              val.trim().isEmpty
                                  ? col.copyWith(clearCustomLabelAr: true)
                                  : col.copyWith(customLabelAr: val),
                            ),
                          ),
                        ),
                        const SizedBox(width: BkSpace.sm),
                        Expanded(
                          child: TextField(
                            key: ValueKey('col_label_en_${col.type.key}'),
                            controller: _enControllers[col.type],
                            enabled: widget.canEdit,
                            decoration: InputDecoration(
                              labelText: l10n.docDesignerColumnLabelEn,
                              hintText: defaultLabelEn,
                              isDense: true,
                              contentPadding:
                                  const EdgeInsetsDirectional.symmetric(
                                    horizontal: BkSpace.md,
                                    vertical: BkSpace.sm + 2,
                                  ),
                            ),
                            onChanged: (val) => widget.onUpdateColumn(
                              val.trim().isEmpty
                                  ? col.copyWith(clearCustomLabelEn: true)
                                  : col.copyWith(customLabelEn: val),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
