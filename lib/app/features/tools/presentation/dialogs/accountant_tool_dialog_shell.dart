import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared Fluent / Material 3 modal dialog shell for all accountant tools.
///
/// Renders a consistent header (icon badge, title, subtitle, close button),
/// scrollable body, and footer action bar (Reset, optional Copy Result, Close).
class AccountantToolDialogShell extends StatelessWidget {
  final Key? dialogKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final double maxWidth;
  final double maxHeight;
  final Widget child;
  final VoidCallback? onReset;
  final VoidCallback? onCopyResult;

  const AccountantToolDialogShell({
    super.key,
    this.dialogKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.maxWidth = 560,
    this.maxHeight = 680,
    required this.child,
    this.onReset,
    this.onCopyResult,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Dialog(
      key: dialogKey,
      backgroundColor: tokens['surface']!,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
        side: BorderSide(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                BkSpace.lg,
                BkSpace.md,
                BkSpace.md,
                BkSpace.md,
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      icon,
                      size: BkIconSize.medium,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: BkSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: BkFontSize.body + 1,
                            fontWeight: FontWeight.w700,
                            color: tokens['text']!,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: BkFontSize.caption,
                            color: tokens['muted']!,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.toolClose,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: BkIconSize.medium,
                      color: tokens['muted']!,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: tokens['border']!),

            // Scrollable body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(BkSpace.lg),
                child: child,
              ),
            ),

            Divider(height: 1, color: tokens['border']!),
            // Footer actions
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: BkSpace.lg,
                vertical: BkSpace.md,
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: BkSpace.sm,
                runSpacing: BkSpace.sm,
                children: [
                  if (onReset != null)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(
                          horizontal: BkSpace.md,
                        ),
                      ),
                      onPressed: onReset,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: Text(l10n.toolReset),
                    )
                  else
                    const SizedBox.shrink(),
                  Wrap(
                    spacing: BkSpace.sm,
                    runSpacing: BkSpace.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (onCopyResult != null)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 38),
                            padding: const EdgeInsets.symmetric(
                              horizontal: BkSpace.md,
                            ),
                          ),
                          onPressed: onCopyResult,
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: Text(l10n.toolCopyResult),
                        ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(
                            horizontal: BkSpace.lg,
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(l10n.toolClose),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Numeric text input styled consistently across all accountant tool dialogs.
class ToolNumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? suffixText;
  final bool allowNegative;
  final bool integerOnly;
  final ValueChanged<String>? onChanged;
  final Key? fieldKey;

  const ToolNumberField({
    super.key,
    this.fieldKey,
    required this.controller,
    required this.label,
    this.suffixText,
    this.allowNegative = false,
    this.integerOnly = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final pattern = integerOnly
        ? (allowNegative ? RegExp(r'^-?\d*$') : RegExp(r'^\d*$'))
        : (allowNegative ? RegExp(r'^-?\d*\.?\d*$') : RegExp(r'^\d*\.?\d*$'));

    return TextField(
      key: fieldKey,
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(
        decimal: !integerOnly,
        signed: allowNegative,
      ),
      inputFormatters: [FilteringTextInputFormatter.allow(pattern)],
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffixText,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BkRadius.md),
        ),
      ),
    );
  }
}

/// Highlighted key-value result row inside a tool summary card.
class ToolResultRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasized;
  final Color? valueColor;

  const ToolResultRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasized = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final resolvedValueColor =
        valueColor ?? (emphasized ? colorScheme.primary : tokens['text']!);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: BkSpace.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: emphasized ? BkFontSize.body : BkFontSize.small,
                fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
                color: emphasized ? tokens['text']! : tokens['muted']!,
              ),
            ),
          ),
          const SizedBox(width: BkSpace.md),
          SelectableText(
            value,
            style: TextStyle(
              fontSize: emphasized ? BkFontSize.body + 2 : BkFontSize.body,
              fontWeight: emphasized ? FontWeight.w800 : FontWeight.w600,
              color: resolvedValueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded summary surface box for displaying calculated outputs.
class ToolSummaryCard extends StatelessWidget {
  final Widget child;

  const ToolSummaryCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final tokens = BkThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(BkSpace.md),
      decoration: BoxDecoration(
        color: tokens['surfaceAlt']!,
        borderRadius: BorderRadius.circular(BkRadius.md),
        border: Border.all(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      child: child,
    );
  }
}

/// Copies [text] to the system clipboard and displays a brief confirmation.
Future<void> copyToolResult(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context)!;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.toolCopiedToClipboard),
        duration: const Duration(seconds: 2),
      ),
    );
}

/// Parses a numeric field string safely, returning [fallback] if empty/invalid.
double parseToolDouble(String raw, {double fallback = 0.0}) {
  return double.tryParse(raw.trim()) ?? fallback;
}

/// Formats a decimal number with fixed 2-decimal precision for display.
String formatToolAmount(double value) => value.toStringAsFixed(2);
