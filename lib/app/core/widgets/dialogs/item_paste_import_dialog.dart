import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';

/// Modal dialog allowing users to paste tabular rows copied from Excel /
/// Google Sheets (TSV), CSV text, or JSON item arrays directly.
class ItemPasteImportDialog extends StatefulWidget {
  const ItemPasteImportDialog({super.key});

  static Future<String?> show(BuildContext context) {
    return showDialog<String>(
      context: context,
      builder: (_) => const ItemPasteImportDialog(),
    );
  }

  @override
  State<ItemPasteImportDialog> createState() => _ItemPasteImportDialogState();
}

class _ItemPasteImportDialogState extends State<ItemPasteImportDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text != null && text.trim().isNotEmpty && mounted) {
      setState(() => _controller.text = text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return AlertDialog(
      key: const ValueKey('item_paste_import_dialog'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      title: Row(
        children: [
          Icon(Icons.content_paste_rounded, color: colors.primary),
          const SizedBox(width: BkSpace.sm),
          Expanded(child: Text(l10n.itemImportPasteTitle)),
          IconButton(
            key: const ValueKey('item_paste_clipboard_button'),
            tooltip: l10n.itemImportPasteButton,
            onPressed: _pasteFromClipboard,
            icon: const Icon(Icons.paste_rounded, size: 20),
          ),
        ],
      ),
      content: SizedBox(
        width: 620,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.itemImportPasteSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: BkSpace.sm),
            TextField(
              key: const ValueKey('item_paste_import_field'),
              controller: _controller,
              maxLines: 10,
              minLines: 6,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: l10n.itemImportPasteHint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(BkRadius.md),
                ),
                alignLabelWithHint: true,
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
        FilledButton.icon(
          key: const ValueKey('item_paste_analyze_button'),
          onPressed: _controller.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(_controller.text),
          icon: const Icon(Icons.analytics_outlined, size: 18),
          label: Text(l10n.itemImportPasteAnalyzeButton),
        ),
      ],
    );
  }
}
