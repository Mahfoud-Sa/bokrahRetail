import 'dart:io';
import 'dart:typed_data';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/items/domain/usecases/item_catalog_importer.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_excel_importer.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

typedef ExcelTemplateSaver =
    Future<String?> Function(Uint8List bytes, String fileName);

/// Settings/backstage catalog of Excel workbooks users can download.
///
/// Uses the same import-template generators as the item and purchase flows.
class ExcelDownloadsSection extends StatefulWidget {
  final ExcelTemplateSaver? templateSaver;

  const ExcelDownloadsSection({super.key, this.templateSaver});

  @override
  State<ExcelDownloadsSection> createState() => _ExcelDownloadsSectionState();
}

class _ExcelDownloadsSectionState extends State<ExcelDownloadsSection> {
  bool _isSaving = false;

  Future<void> _downloadItemsTemplate() async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final bytes = const ItemCatalogImporter().generateExcelTemplateBytes(
      isArabic: isArabic,
    );
    await _saveTemplate(bytes, 'items_import_template.xlsx');
  }

  Future<void> _downloadPurchaseTemplate() async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final bytes = const PurchaseExcelImporter().generateTemplateBytes(
      isArabic: isArabic,
    );
    await _saveTemplate(bytes, 'purchase_invoice_template.xlsx');
  }

  Future<void> _saveTemplate(Uint8List bytes, String fileName) async {
    if (_isSaving) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _isSaving = true);

    try {
      String? savedPath;
      if (widget.templateSaver != null) {
        savedPath = await widget.templateSaver!(bytes, fileName);
      } else {
        final outputPath = await FilePicker.platform.saveFile(
          dialogTitle: l10n.settingsExcelDownload,
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: const ['xlsx'],
        );
        if (outputPath != null && outputPath.trim().isNotEmpty) {
          final normalizedPath = outputPath.toLowerCase().endsWith('.xlsx')
              ? outputPath
              : '$outputPath.xlsx';
          await File(normalizedPath).writeAsBytes(bytes, flush: true);
          savedPath = normalizedPath;
        }
      }

      if (!mounted) return;
      if (savedPath != null && savedPath.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.settingsExcelTemplateSaved)),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.settingsExcelTemplateSaveFailed),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.table_view_outlined, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.settingsExcelSectionTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l10n.settingsExcelSectionSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              key: const ValueKey('settings_download_items_excel'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.inventory_2_outlined),
              title: Text(l10n.settingsItemsExcelTemplateTitle),
              subtitle: Text(l10n.settingsItemsExcelTemplateSubtitle),
              trailing: IconButton(
                tooltip: l10n.settingsExcelDownload,
                onPressed: _isSaving ? null : _downloadItemsTemplate,
                icon: const Icon(Icons.download_outlined),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey('settings_download_purchase_excel'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.receipt_long_outlined),
              title: Text(l10n.settingsPurchaseExcelTemplateTitle),
              subtitle: Text(l10n.settingsPurchaseExcelTemplateSubtitle),
              trailing: IconButton(
                tooltip: l10n.settingsExcelDownload,
                onPressed: _isSaving ? null : _downloadPurchaseTemplate,
                icon: const Icon(Icons.download_outlined),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
