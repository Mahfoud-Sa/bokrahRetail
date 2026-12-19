import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:flutter/material.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';

/// Template formats offered by [ItemImportBar].
enum ItemImportTemplateType { excel, csv, json }

/// Reusable toolbar card for importing item details into a form or bulk-importing
/// items from Excel (`.xlsx`), CSV, JSON, clipboard/pasted tables, or existing
/// catalog items.
class ItemImportBar extends StatelessWidget {
  final bool isBusy;
  final VoidCallback onImportFromFile;
  final VoidCallback onPasteImport;
  final VoidCallback onImportFromExisting;
  final ValueChanged<ItemImportTemplateType> onDownloadTemplate;

  const ItemImportBar({
    super.key,
    this.isBusy = false,
    required this.onImportFromFile,
    required this.onPasteImport,
    required this.onImportFromExisting,
    required this.onDownloadTemplate,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final title = l10n?.itemImportBannerTitle ?? 'استيراد سريع للأصناف';
    final subtitle =
        l10n?.itemImportBannerSubtitle ??
        'استورد صنفاً لتعبئة هذا النموذج، أو استورد عدة أصناف دفعة واحدة من Excel أو CSV أو JSON أو الحافظة أو من صنف حالي.';

    return Card(
      key: const ValueKey('item_import_bar'),
      elevation: 0,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(BkRadius.md),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.upload_file_rounded,
                    size: 18,
                    color: colors.primary,
                  ),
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
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isBusy) ...[
                  const SizedBox(width: 12),
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.tonalIcon(
                  key: const ValueKey('item_import_file_button'),
                  onPressed: isBusy ? null : onImportFromFile,
                  icon: const Icon(Icons.table_chart_outlined, size: 18),
                  label: Text(
                    l10n?.itemImportFromFileButton ?? 'ملف Excel / CSV / JSON',
                  ),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('item_import_paste_button'),
                  onPressed: isBusy ? null : onPasteImport,
                  icon: const Icon(Icons.content_paste_rounded, size: 18),
                  label: Text(l10n?.itemImportPasteButton ?? 'لصق بيانات'),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('item_import_existing_button'),
                  onPressed: isBusy ? null : onImportFromExisting,
                  icon: const Icon(Icons.copy_all_outlined, size: 18),
                  label: Text(
                    l10n?.itemImportFromExistingButton ?? 'نسخ من صنف حالي',
                  ),
                ),
                PopupMenuButton<ItemImportTemplateType>(
                  key: const ValueKey('item_import_template_button'),
                  enabled: !isBusy,
                  onSelected: onDownloadTemplate,
                  itemBuilder: (ctx) => [
                    _buildTemplateMenuItem(
                      value: ItemImportTemplateType.excel,
                      icon: Icons.grid_on_outlined,
                      label:
                          l10n?.itemImportTemplateExcel ?? 'قالب Excel (.xlsx)',
                    ),
                    _buildTemplateMenuItem(
                      value: ItemImportTemplateType.csv,
                      icon: Icons.text_snippet_outlined,
                      label: l10n?.itemImportTemplateCsv ?? 'قالب CSV (.csv)',
                    ),
                    _buildTemplateMenuItem(
                      value: ItemImportTemplateType.json,
                      icon: Icons.data_object_rounded,
                      label:
                          l10n?.itemImportTemplateJson ?? 'قالب JSON (.json)',
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: colors.outline),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.download_outlined, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          l10n?.itemImportDownloadTemplateButton ??
                              'تحميل قالب',
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(width: 2),
                        const Icon(Icons.arrow_drop_down, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<ItemImportTemplateType> _buildTemplateMenuItem({
    required ItemImportTemplateType value,
    required IconData icon,
    required String label,
  }) {
    return PopupMenuItem<ItemImportTemplateType>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
