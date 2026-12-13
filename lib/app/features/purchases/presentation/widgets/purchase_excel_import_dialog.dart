import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_excel_importer.dart';
import 'package:flutter/material.dart';

/// User decision returned from [PurchaseExcelImportDialog].
class PurchaseExcelImportSelection {
  final List<PurchaseExcelRowResult> matchedRows;
  final bool replaceExisting;

  const PurchaseExcelImportSelection({
    required this.matchedRows,
    required this.replaceExisting,
  });
}

enum _PreviewFilter { all, matched, issues }

/// Preview dialog showing matched, unmatched, and invalid rows parsed from
/// an Excel workbook before applying them to a purchase invoice.
class PurchaseExcelImportDialog extends StatefulWidget {
  final String fileName;
  final PurchaseExcelImportResult result;
  final String currencyCode;
  final bool hasExistingRows;

  const PurchaseExcelImportDialog({
    super.key,
    required this.fileName,
    required this.result,
    required this.currencyCode,
    this.hasExistingRows = false,
  });

  @override
  State<PurchaseExcelImportDialog> createState() =>
      _PurchaseExcelImportDialogState();
}

class _PurchaseExcelImportDialogState extends State<PurchaseExcelImportDialog> {
  _PreviewFilter _filter = _PreviewFilter.all;
  bool _replaceExisting = false;

  List<PurchaseExcelRowResult> get _visibleRows {
    return switch (_filter) {
      _PreviewFilter.all => widget.result.rows,
      _PreviewFilter.matched => widget.result.matchedRows,
      _PreviewFilter.issues =>
        widget.result.rows
            .where((r) => r.status != PurchaseExcelRowStatus.matched)
            .toList(growable: false),
    };
  }

  String _issueText(AppLocalizations l10n, PurchaseExcelRowIssue? issue) {
    return switch (issue) {
      PurchaseExcelRowIssue.itemNotFound => l10n.purchaseExcelIssueItemNotFound,
      PurchaseExcelRowIssue.missingIdentifier =>
        l10n.purchaseExcelIssueMissingIdentifier,
      PurchaseExcelRowIssue.invalidQuantity =>
        l10n.purchaseExcelIssueInvalidQuantity,
      PurchaseExcelRowIssue.invalidUnitCost =>
        l10n.purchaseExcelIssueInvalidCost,
      null => '',
    };
  }

  Widget _buildSummaryChip({
    required String label,
    required int count,
    required Color color,
    required IconData icon,
  }) {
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;

    final matched = widget.result.matchedRows;
    final unmatched = widget.result.unmatchedRows;
    final invalid = widget.result.invalidRows;
    final issuesCount = unmatched.length + invalid.length;
    final visible = _visibleRows;

    final successColor = tokens['success'] ?? theme.colorScheme.primary;
    final warningColor = tokens['warning'] ?? theme.colorScheme.tertiary;
    final dangerColor = tokens['danger'] ?? theme.colorScheme.error;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      titlePadding: const EdgeInsetsDirectional.fromSTEB(
        BkSpace.lg,
        BkSpace.lg,
        BkSpace.lg,
        BkSpace.sm,
      ),
      contentPadding: const EdgeInsetsDirectional.fromSTEB(
        BkSpace.lg,
        BkSpace.xs,
        BkSpace.lg,
        BkSpace.md,
      ),
      title: Row(
        children: [
          Icon(Icons.table_view_rounded, color: theme.colorScheme.primary),
          const SizedBox(width: BkSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.purchaseExcelPreviewTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  widget.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 760,
        height: 460,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Summary badges
            Wrap(
              spacing: BkSpace.sm,
              runSpacing: BkSpace.xs,
              children: [
                _buildSummaryChip(
                  label: l10n.purchaseExcelSummaryTotal,
                  count: widget.result.rows.length,
                  color: theme.colorScheme.primary,
                  icon: Icons.list_alt_rounded,
                ),
                _buildSummaryChip(
                  label: l10n.purchaseExcelSummaryMatched,
                  count: matched.length,
                  color: successColor,
                  icon: Icons.check_circle_outline_rounded,
                ),
                if (unmatched.isNotEmpty)
                  _buildSummaryChip(
                    label: l10n.purchaseExcelSummaryUnmatched,
                    count: unmatched.length,
                    color: warningColor,
                    icon: Icons.help_outline_rounded,
                  ),
                if (invalid.isNotEmpty)
                  _buildSummaryChip(
                    label: l10n.purchaseExcelSummaryInvalid,
                    count: invalid.length,
                    color: dangerColor,
                    icon: Icons.error_outline_rounded,
                  ),
              ],
            ),
            const SizedBox(height: BkSpace.sm),

            // Filter bar + replace/append toggle
            Wrap(
              spacing: BkSpace.sm,
              runSpacing: BkSpace.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SegmentedButton<_PreviewFilter>(
                  segments: [
                    ButtonSegment<_PreviewFilter>(
                      value: _PreviewFilter.all,
                      label: Text(
                        '${l10n.purchaseExcelFilterAll} (${widget.result.rows.length})',
                      ),
                    ),
                    ButtonSegment<_PreviewFilter>(
                      value: _PreviewFilter.matched,
                      label: Text(
                        '${l10n.purchaseExcelFilterMatched} (${matched.length})',
                      ),
                    ),
                    ButtonSegment<_PreviewFilter>(
                      value: _PreviewFilter.issues,
                      label: Text(
                        '${l10n.purchaseExcelFilterIssues} ($issuesCount)',
                      ),
                    ),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (next) {
                    if (next.isNotEmpty) {
                      setState(() => _filter = next.first);
                    }
                  },
                ),
                if (widget.hasExistingRows && matched.isNotEmpty)
                  SegmentedButton<bool>(
                    key: const ValueKey('excel_import_mode_toggle'),
                    segments: [
                      ButtonSegment<bool>(
                        value: false,
                        label: Text(l10n.purchaseExcelAppendMode),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        label: Text(l10n.purchaseExcelReplaceMode),
                      ),
                    ],
                    selected: {_replaceExisting},
                    onSelectionChanged: (next) {
                      if (next.isNotEmpty) {
                        setState(() => _replaceExisting = next.first);
                      }
                    },
                  ),
              ],
            ),
            const SizedBox(height: BkSpace.sm),

            // Rows preview table
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: theme.dividerColor),
                  borderRadius: BorderRadius.circular(BkRadius.md),
                ),
                child: Column(
                  children: [
                    // Header row
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: BkSpace.sm,
                        vertical: BkSpace.xs + 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.6),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(BkRadius.md - 1),
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 48,
                            child: Text(
                              l10n.purchaseExcelRowColumn,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 96,
                            child: Text(
                              l10n.purchaseExcelStatusColumn,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              l10n.purchaseGridItemNameColumn,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 84,
                            child: Text(
                              l10n.purchaseGridUnitColumn,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 68,
                            child: Text(
                              l10n.warehouseQuantityLabel,
                              textAlign: TextAlign.end,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: BkSpace.sm),
                          SizedBox(
                            width: 96,
                            child: Text(
                              l10n.purchaseGridPriceColumn,
                              textAlign: TextAlign.end,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: visible.isEmpty
                          ? Center(
                              child: Text(
                                l10n.purchaseExcelNoMatchedRows,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: visible.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final row = visible[index];
                                final Color statusColor;
                                final String statusLabel;
                                final IconData statusIcon;
                                switch (row.status) {
                                  case PurchaseExcelRowStatus.matched:
                                    statusColor = successColor;
                                    statusLabel =
                                        l10n.purchaseExcelSummaryMatched;
                                    statusIcon =
                                        Icons.check_circle_outline_rounded;
                                  case PurchaseExcelRowStatus.unmatched:
                                    statusColor = warningColor;
                                    statusLabel =
                                        l10n.purchaseExcelSummaryUnmatched;
                                    statusIcon = Icons.help_outline_rounded;
                                  case PurchaseExcelRowStatus.invalid:
                                    statusColor = dangerColor;
                                    statusLabel =
                                        l10n.purchaseExcelSummaryInvalid;
                                    statusIcon = Icons.error_outline_rounded;
                                }

                                final displayTitle =
                                    row.matchedItem?.name ??
                                    (row.rawItemName.isNotEmpty
                                        ? row.rawItemName
                                        : row.rawBarcode);
                                final issueMsg = _issueText(l10n, row.issue);
                                final subtitleParts = <String>[
                                  if (row.rawBarcode.isNotEmpty) row.rawBarcode,
                                  if (issueMsg.isNotEmpty) issueMsg,
                                ];

                                return Padding(
                                  padding:
                                      const EdgeInsetsDirectional.symmetric(
                                        horizontal: BkSpace.sm,
                                        vertical: BkSpace.xs + 2,
                                      ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 48,
                                        child: Text(
                                          '#${row.rowNumber}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 96,
                                        child: Row(
                                          children: [
                                            Icon(
                                              statusIcon,
                                              size: 16,
                                              color: statusColor,
                                            ),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                statusLabel,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: statusColor,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              displayTitle.isEmpty
                                                  ? '-'
                                                  : displayTitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                            if (subtitleParts.isNotEmpty)
                                              Text(
                                                subtitleParts.join(' · '),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color:
                                                          row.status ==
                                                              PurchaseExcelRowStatus
                                                                  .matched
                                                          ? theme
                                                                .colorScheme
                                                                .onSurfaceVariant
                                                          : statusColor,
                                                    ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(
                                        width: 84,
                                        child: Text(
                                          row.matchedUnit?.name ??
                                              (row.rawUnitName.isNotEmpty
                                                  ? row.rawUnitName
                                                  : l10n.purchaseGridNoUnits),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ),
                                      SizedBox(
                                        width: 68,
                                        child: Text(
                                          row.quantity?.toString() ??
                                              (row.rawQuantity.isNotEmpty
                                                  ? row.rawQuantity
                                                  : '-'),
                                          textAlign: TextAlign.end,
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                      ),
                                      const SizedBox(width: BkSpace.sm),
                                      SizedBox(
                                        width: 96,
                                        child: Text(
                                          row.unitCost != null
                                              ? '${row.unitCost!.toStringAsFixed(2)} ${widget.currencyCode}'
                                              : (row.rawUnitCost.isNotEmpty
                                                    ? row.rawUnitCost
                                                    : '-'),
                                          textAlign: TextAlign.end,
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
            if (matched.isNotEmpty) ...[
              const SizedBox(height: BkSpace.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${l10n.posSubtotal}: ',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '${widget.result.matchedSubtotal.toStringAsFixed(2)} ${widget.currencyCode}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton.icon(
          key: const ValueKey('confirm_excel_import_btn'),
          onPressed: matched.isEmpty
              ? null
              : () => Navigator.of(context).pop(
                  PurchaseExcelImportSelection(
                    matchedRows: matched,
                    replaceExisting: _replaceExisting,
                  ),
                ),
          icon: const Icon(Icons.download_done_rounded, size: 18),
          label: Text('${l10n.purchaseExcelImportAction} (${matched.length})'),
        ),
      ],
    );
  }
}
