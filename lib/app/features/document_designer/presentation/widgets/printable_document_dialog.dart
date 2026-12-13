import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/models/document_template_model.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/models/printer_configuration_model.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/services/windows_print_service.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printable_document.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_resolution_service.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/document_preview_widget.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/material.dart';

/// Unified modal viewer for any [PrintableDocument] using the active
/// workstation [DocumentTemplate] and [PrinterConfiguration], with Print and
/// Export PDF actions.
class PrintableDocumentDialog extends StatefulWidget {
  final PrintableDocument document;
  final int storeId;
  final String dialogTitle;
  final IconData titleIcon;
  final String primaryCloseLabel;
  final DocumentResolutionService? resolutionService;
  final WindowsPrintService? printService;

  const PrintableDocumentDialog({
    super.key,
    required this.document,
    required this.storeId,
    required this.dialogTitle,
    required this.titleIcon,
    required this.primaryCloseLabel,
    this.resolutionService,
    this.printService,
  });

  @override
  State<PrintableDocumentDialog> createState() =>
      _PrintableDocumentDialogState();
}

class _PrintableDocumentDialogState extends State<PrintableDocumentDialog> {
  late Future<ResolvedDocumentConfig> _configFuture;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _configFuture = _resolveConfig();
  }

  Future<ResolvedDocumentConfig> _resolveConfig() async {
    final resolver =
        widget.resolutionService ??
        (singelton.isRegistered<DocumentResolutionService>()
            ? singelton<DocumentResolutionService>()
            : null);

    if (resolver != null) {
      return resolver.resolve(
        storeId: widget.storeId,
        documentType: widget.document.documentType,
      );
    }

    final isPurchase =
        widget.document.documentType == DocumentType.purchaseInvoice;
    return ResolvedDocumentConfig(
      template: isPurchase
          ? DocumentTemplateModel.defaultPurchaseA4()
          : DocumentTemplateModel.defaultSalesThermal(),
      printerConfig: isPurchase
          ? PrinterConfigurationModel.defaultSeeds().last
          : PrinterConfigurationModel.defaultSeeds().first,
    );
  }

  WindowsPrintService? _resolvePrintService() {
    if (widget.printService != null) return widget.printService;
    if (singelton.isRegistered<WindowsPrintService>()) {
      return singelton<WindowsPrintService>();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final printService = _resolvePrintService();

    return FutureBuilder<ResolvedDocumentConfig>(
      future: _configFuture,
      builder: (context, snapshot) {
        final config = snapshot.data;
        final dialogWidth =
            config != null && config.printerConfig.paperSize.isThermal
            ? 440.0
            : 720.0;

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BkRadius.lg),
          ),
          titlePadding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 8),
          title: Row(
            children: [
              Icon(widget.titleIcon, color: theme.colorScheme.primary),
              const SizedBox(width: BkSpace.sm),
              Expanded(
                child: Text(
                  widget.dialogTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: dialogWidth,
            child: config == null
                ? const SizedBox(
                    height: 220,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : SingleChildScrollView(
                    child: DocumentPreviewWidget(
                      document: widget.document,
                      template: config.template,
                      printerConfig: config.printerConfig,
                      forceArabic: isArabic,
                    ),
                  ),
          ),
          actions: [
            if (config != null && printService != null) ...[
              TextButton.icon(
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        try {
                          final path = await printService.exportPdfToFile(
                            document: widget.document,
                            template: config.template,
                            printerConfig: config.printerConfig,
                            isArabic: isArabic,
                          );
                          if (path != null && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.docDesignerPdfExported),
                              ),
                            );
                          }
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.docDesignerPrintFailed),
                              ),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: Text(l10n.docDesignerExportPdf),
              ),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        try {
                          await printService.printDocument(
                            document: widget.document,
                            template: config.template,
                            printerConfig: config.printerConfig,
                            isArabic: isArabic,
                          );
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.docDesignerPrintFailed),
                              ),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
                icon: const Icon(Icons.print_outlined, size: 18),
                label: Text(l10n.docDesignerPrint),
              ),
            ],
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(widget.primaryCloseLabel),
            ),
          ],
        );
      },
    );
  }
}
