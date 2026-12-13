import 'dart:io';

import 'package:bokrah_retailer/app/features/document_designer/data/services/pdf_document_renderer.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printable_document.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';
import 'package:file_picker/file_picker.dart';
import 'package:printing/printing.dart';

/// Handles Windows OS printer enumeration, direct spooler printing with
/// fallback to the system print dialog, and PDF file export.
class WindowsPrintService {
  final PdfDocumentRenderer _pdfRenderer;

  const WindowsPrintService(this._pdfRenderer);

  Future<List<String>> listAvailablePrinters() async {
    try {
      final printers = await Printing.listPrinters();
      return printers
          .where((p) => p.isAvailable)
          .map((p) => p.name)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<bool> printDocument({
    required PrintableDocument document,
    required DocumentTemplate template,
    required PrinterConfiguration printerConfig,
    required bool isArabic,
  }) async {
    final pdfBytes = await _pdfRenderer.renderPdf(
      document: document,
      template: template,
      printerConfig: printerConfig,
      isArabic: isArabic,
    );

    final targetName = printerConfig.selectedPrinterName?.trim();
    if (targetName != null && targetName.isNotEmpty) {
      try {
        final printers = await Printing.listPrinters();
        final match = printers
            .where((p) => p.name == targetName && p.isAvailable)
            .firstOrNull;
        if (match != null) {
          var allOk = true;
          final copies = printerConfig.copies.clamp(1, 20);
          for (var i = 0; i < copies; i++) {
            final ok = await Printing.directPrintPdf(
              printer: match,
              name: document.documentNumber,
              onLayout: (_) async => pdfBytes,
            );
            if (!ok) allOk = false;
          }
          return allOk;
        }
      } catch (_) {
        // Fall through to system print dialog if direct print fails.
      }
    }

    return Printing.layoutPdf(
      name: document.documentNumber,
      onLayout: (_) async => pdfBytes,
    );
  }

  Future<String?> exportPdfToFile({
    required PrintableDocument document,
    required DocumentTemplate template,
    required PrinterConfiguration printerConfig,
    required bool isArabic,
  }) async {
    final pdfBytes = await _pdfRenderer.renderPdf(
      document: document,
      template: template,
      printerConfig: printerConfig,
      isArabic: isArabic,
    );

    final sanitizedName = document.documentNumber.replaceAll(
      RegExp(r'[^\w\-]+'),
      '_',
    );
    final savePath = await FilePicker.platform.saveFile(
      fileName: '$sanitizedName.pdf',
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (savePath == null || savePath.trim().isEmpty) return null;

    final trimmedPath = savePath.trim();
    final finalPath = trimmedPath.toLowerCase().endsWith('.pdf')
        ? trimmedPath
        : '$trimmedPath.pdf';

    final file = File(finalPath);
    await file.writeAsBytes(pdfBytes, flush: true);
    return file.path;
  }
}
