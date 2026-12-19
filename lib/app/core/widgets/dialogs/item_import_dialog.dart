import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:flutter/material.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/items/domain/usecases/item_catalog_importer.dart';

/// Action chosen by the user in [ItemImportDialog].
enum ItemImportAction { fillForm, bulkSave }

/// Result returned when confirming [ItemImportDialog].
class ItemImportDialogDecision {
  final ItemImportAction action;
  final List<ItemImportRow> selectedRows;

  const ItemImportDialogDecision({
    required this.action,
    required this.selectedRows,
  });
}

enum _ImportPreviewFilter { all, ready, issues }

/// Preview and selection dialog for parsed Excel, CSV, JSON, or pasted items.
///
/// Lets the user inspect ready vs invalid rows, toggle individual rows, either
/// fill the Add Item form (when 1 ready row is selected) or bulk-import all
/// selected ready rows directly into the catalog.
class ItemImportDialog extends StatefulWidget {
  final String sourceLabel;
  final ItemImportResult result;

  const ItemImportDialog({
    super.key,
    required this.sourceLabel,
    required this.result,
  });

  static Future<ItemImportDialogDecision?> show(
    BuildContext context, {
    required String sourceLabel,
    required ItemImportResult result,
  }) {
    return showDialog<ItemImportDialogDecision>(
      context: context,
      builder: (_) =>
          ItemImportDialog(sourceLabel: sourceLabel, result: result),
    );
  }

  @override
  State<ItemImportDialog> createState() => _ItemImportDialogState();
}

class _ItemImportDialogState extends State<ItemImportDialog> {
  _ImportPreviewFilter _filter = _ImportPreviewFilter.all;
  late final Set<int> _selectedRowNumbers;

  @override
  void initState() {
    super.initState();
    _selectedRowNumbers = widget.result.readyRows
        .map((r) => r.rowNumber)
        .toSet();
  }

  List<ItemImportRow> get _visibleRows {
    return switch (_filter) {
      _ImportPreviewFilter.all => widget.result.rows,
      _ImportPreviewFilter.ready => widget.result.readyRows,
      _ImportPreviewFilter.issues => widget.result.invalidRows,
    };
  }

  List<ItemImportRow> get _selectedReadyRows => widget.result.readyRows
      .where((r) => _selectedRowNumbers.contains(r.rowNumber))
      .toList(growable: false);

  String _issueText(AppLocalizations l10n, ItemImportRowIssue? issue) {
    return switch (issue) {
      ItemImportRowIssue.missingName => l10n.itemImportIssueMissingName,
      ItemImportRowIssue.invalidYear => l10n.itemImportIssueInvalidYear,
      ItemImportRowIssue.invalidPrice => l10n.itemImportIssueInvalidPrice,
      null => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = BkThemeTokens.of(context);

    final totalCount = widget.result.rows.length;
    final readyCount = widget.result.readyRows.length;
    final issuesCount = widget.result.invalidRows.length;
    final selectedRows = _selectedReadyRows;
    final visible = _visibleRows;

    final successColor = tokens['success'] ?? colors.primary;
    final dangerColor = tokens['danger'] ?? colors.error;

    return AlertDialog(
      key: const ValueKey('item_import_preview_dialog'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      title: Row(
        children: [
          Icon(Icons.table_view_rounded, color: colors.primary),
          const SizedBox(width: BkSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.itemImportPreviewTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  widget.sourceLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 720,
        height: 440,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: BkSpace.sm,
              runSpacing: BkSpace.xs,
              children: [
                _SummaryChip(
                  label: l10n.itemImportSummaryTotal,
                  count: totalCount,
                  color: colors.primary,
                  icon: Icons.list_alt_rounded,
                ),
                _SummaryChip(
                  label: l10n.itemImportSummaryReady,
                  count: readyCount,
                  color: successColor,
                  icon: Icons.check_circle_outline_rounded,
                ),
                if (issuesCount > 0)
                  _SummaryChip(
                    label: l10n.itemImportSummaryIssues,
                    count: issuesCount,
                    color: dangerColor,
                    icon: Icons.error_outline_rounded,
                  ),
              ],
            ),
            const SizedBox(height: BkSpace.sm),
            Wrap(
              spacing: BkSpace.xs,
              children: [
                ChoiceChip(
                  label: Text('${l10n.itemImportFilterAll} ($totalCount)'),
                  selected: _filter == _ImportPreviewFilter.all,
                  onSelected: (_) =>
                      setState(() => _filter = _ImportPreviewFilter.all),
                ),
                ChoiceChip(
                  label: Text('${l10n.itemImportFilterReady} ($readyCount)'),
                  selected: _filter == _ImportPreviewFilter.ready,
                  onSelected: (_) =>
                      setState(() => _filter = _ImportPreviewFilter.ready),
                ),
                if (issuesCount > 0)
                  ChoiceChip(
                    label: Text(
                      '${l10n.itemImportFilterIssues} ($issuesCount)',
                    ),
                    selected: _filter == _ImportPreviewFilter.issues,
                    onSelected: (_) =>
                        setState(() => _filter = _ImportPreviewFilter.issues),
                  ),
              ],
            ),
            const SizedBox(height: BkSpace.sm),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsetsDirectional.only(top: BkSpace.sm),
                itemCount: visible.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (ctx, index) {
                  final row = visible[index];
                  return _buildRowTile(
                    row: row,
                    l10n: l10n,
                    theme: theme,
                    colors: colors,
                    successColor: successColor,
                    dangerColor: dangerColor,
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        OutlinedButton.icon(
          key: const ValueKey('item_import_fill_form_button'),
          onPressed: selectedRows.length == 1
              ? () => Navigator.of(context).pop(
                  ItemImportDialogDecision(
                    action: ItemImportAction.fillForm,
                    selectedRows: selectedRows,
                  ),
                )
              : null,
          icon: const Icon(Icons.edit_note_rounded, size: 18),
          label: Text(l10n.itemImportFillFormButton),
        ),
        FilledButton.icon(
          key: const ValueKey('item_import_bulk_save_button'),
          onPressed: selectedRows.isNotEmpty
              ? () => Navigator.of(context).pop(
                  ItemImportDialogDecision(
                    action: ItemImportAction.bulkSave,
                    selectedRows: selectedRows,
                  ),
                )
              : null,
          icon: const Icon(Icons.download_done_rounded, size: 18),
          label: Text(
            '${l10n.itemImportBulkSaveButton} (${selectedRows.length})',
          ),
        ),
      ],
    );
  }

  Widget _buildRowTile({
    required ItemImportRow row,
    required AppLocalizations l10n,
    required ThemeData theme,
    required ColorScheme colors,
    required Color successColor,
    required Color dangerColor,
  }) {
    final isReady = row.isReady;
    final isSelected = isReady && _selectedRowNumbers.contains(row.rowNumber);
    final item = row.item;

    final subtitleParts = <String>[];
    if (isReady && item != null) {
      if (item.subname != null && item.subname!.isNotEmpty) {
        subtitleParts.add(item.subname!);
      }
      subtitleParts.add(item.baseUnitName);
      if (row.extraUnits.isNotEmpty) {
        subtitleParts.add(
          row.extraUnits
              .map((u) => '${u.name}×${u.quantityInParent}')
              .join(', '),
        );
      }
      if (row.barcodes.isNotEmpty) {
        subtitleParts.add(row.barcodes.join(', '));
      }
      if (item.sellPrice > 0) {
        subtitleParts.add(item.sellPrice.toStringAsFixed(2));
      }
    } else {
      subtitleParts.add(_issueText(l10n, row.issue));
    }

    return Material(
      color: isReady
          ? (isSelected
                ? colors.primaryContainer.withValues(alpha: 0.18)
                : colors.surfaceContainerLowest)
          : dangerColor.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.md),
        side: BorderSide(
          color: isReady
              ? (isSelected
                    ? colors.primary.withValues(alpha: 0.45)
                    : colors.outlineVariant)
              : dangerColor.withValues(alpha: 0.4),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: CheckboxListTile(
        value: isSelected,
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        onChanged: isReady
            ? (checked) {
                setState(() {
                  if (checked == true) {
                    _selectedRowNumbers.add(row.rowNumber);
                  } else {
                    _selectedRowNumbers.remove(row.rowNumber);
                  }
                });
              }
            : null,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 6,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '#${row.rowNumber}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                row.rawName.isNotEmpty ? row.rawName : '—',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              isReady
                  ? Icons.check_circle_outline_rounded
                  : Icons.error_outline_rounded,
              size: 18,
              color: isReady ? successColor : dangerColor,
            ),
          ],
        ),
        subtitle: Text(
          subtitleParts.join(' • '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: isReady ? colors.onSurfaceVariant : dangerColor,
          ),
        ),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final IconData icon;

  const _SummaryChip({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: BkSpace.sm + 2,
        vertical: BkSpace.xs + 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(BkRadius.sm),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: BkSpace.xs),
          Text(
            '$label: $count',
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
