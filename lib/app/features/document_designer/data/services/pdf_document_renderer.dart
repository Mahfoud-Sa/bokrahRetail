import 'dart:io';

import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printable_document.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_layout_helper.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Shared PDF document generator driven by [DocumentTemplate],
/// [PrintableDocument], and [PrinterConfiguration].
///
/// Supports A4, A5, 80mm/58mm thermal roll widths, configurable margins,
/// orientation, Arabic RTL / English LTR layouts, and bundled offline
/// IBM Plex Sans Arabic fonts.
class PdfDocumentRenderer {
  static const String _regularFontAsset =
      'assets/fonts/IBMPlexSansArabic-Regular.ttf';
  static const String _boldFontAsset =
      'assets/fonts/IBMPlexSansArabic-Bold.ttf';

  pw.Font? _cachedRegular;
  pw.Font? _cachedBold;

  Future<Uint8List> renderPdf({
    required PrintableDocument document,
    required DocumentTemplate template,
    required PrinterConfiguration printerConfig,
    required bool isArabic,
  }) async {
    final fonts = await _loadFonts();
    final pageFormat = _buildPageFormat(printerConfig);
    final isCompact =
        template.compactLayout || printerConfig.paperSize.isThermal;
    final textDirection = isArabic
        ? pw.TextDirection.rtl
        : pw.TextDirection.ltr;

    final baseFontSize = isCompact ? 8.0 : 10.0;
    final titleFontSize = isCompact ? 11.0 : 16.0;
    final subFontSize = isCompact ? 7.0 : 8.5;

    final theme = pw.ThemeData.withFont(base: fonts.regular, bold: fonts.bold);

    final logoImage = await _loadLogoImage(document.storeLogo);
    final pdf = pw.Document(theme: theme);

    final sectionWidgets = <pw.Widget>[];
    for (final section in template.sections) {
      if (!section.visible) continue;
      final built = _buildSection(
        sectionType: section.type,
        document: document,
        template: template,
        isArabic: isArabic,
        isCompact: isCompact,
        baseFontSize: baseFontSize,
        titleFontSize: titleFontSize,
        subFontSize: subFontSize,
        logoImage: logoImage,
      );
      if (built != null) {
        sectionWidgets.add(built);
        sectionWidgets.add(pw.SizedBox(height: isCompact ? 6 : 12));
      }
    }

    if (printerConfig.paperSize.isThermal) {
      pdf.addPage(
        pw.Page(
          pageFormat: pageFormat,
          textDirection: textDirection,
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: sectionWidgets,
          ),
        ),
      );
    } else {
      pdf.addPage(
        pw.MultiPage(
          pageFormat: pageFormat,
          textDirection: textDirection,
          build: (_) => sectionWidgets,
        ),
      );
    }

    return pdf.save();
  }

  PdfPageFormat _buildPageFormat(PrinterConfiguration config) {
    final widthPt = config.paperWidthMm * PdfPageFormat.mm;
    final heightPt = config.paperSize.isThermal
        ? double.infinity
        : config.paperHeightMm * PdfPageFormat.mm;

    final base = PdfPageFormat(
      widthPt,
      heightPt,
      marginTop: config.margins.topMm * PdfPageFormat.mm,
      marginBottom: config.margins.bottomMm * PdfPageFormat.mm,
      marginLeft: config.margins.leftMm * PdfPageFormat.mm,
      marginRight: config.margins.rightMm * PdfPageFormat.mm,
    );

    if (!config.paperSize.isThermal &&
        config.orientation == DocumentPageOrientation.landscape) {
      return base.landscape;
    }
    return base;
  }

  pw.Widget? _buildSection({
    required DocumentSectionType sectionType,
    required PrintableDocument document,
    required DocumentTemplate template,
    required bool isArabic,
    required bool isCompact,
    required double baseFontSize,
    required double titleFontSize,
    required double subFontSize,
    required pw.MemoryImage? logoImage,
  }) {
    switch (sectionType) {
      case DocumentSectionType.header:
        return _buildHeaderSection(
          document: document,
          template: template,
          isArabic: isArabic,
          isCompact: isCompact,
          baseFontSize: baseFontSize,
          titleFontSize: titleFontSize,
          subFontSize: subFontSize,
          logoImage: logoImage,
        );
      case DocumentSectionType.businessAndPartyInfo:
        return _buildPartyInfoSection(
          document: document,
          template: template,
          isArabic: isArabic,
          isCompact: isCompact,
          baseFontSize: baseFontSize,
          subFontSize: subFontSize,
        );
      case DocumentSectionType.itemsTable:
        return _buildItemsTableSection(
          document: document,
          template: template,
          isArabic: isArabic,
          isCompact: isCompact,
          baseFontSize: baseFontSize,
          subFontSize: subFontSize,
        );
      case DocumentSectionType.financialSummary:
        return _buildFinancialSummarySection(
          document: document,
          template: template,
          isArabic: isArabic,
          isCompact: isCompact,
          baseFontSize: baseFontSize,
        );
      case DocumentSectionType.footer:
        return _buildFooterSection(
          document: document,
          template: template,
          isArabic: isArabic,
          isCompact: isCompact,
          subFontSize: subFontSize,
        );
    }
  }

  pw.Widget? _buildHeaderSection({
    required PrintableDocument document,
    required DocumentTemplate template,
    required bool isArabic,
    required bool isCompact,
    required double baseFontSize,
    required double titleFontSize,
    required double subFontSize,
    required pw.MemoryImage? logoImage,
  }) {
    final children = <pw.Widget>[];
    final headerOrder = template.headerElements.where((e) => e.visible);

    for (final item in headerOrder) {
      switch (item.element) {
        case DocumentHeaderElement.storeLogo:
          if (logoImage != null) {
            children.add(
              pw.Center(
                child: pw.Image(
                  logoImage,
                  height: isCompact ? 32 : 48,
                  fit: pw.BoxFit.contain,
                ),
              ),
            );
            children.add(pw.SizedBox(height: 4));
          }
          break;
        case DocumentHeaderElement.storeName:
          final name = isArabic
              ? (document.storeNameAr.isNotEmpty
                    ? document.storeNameAr
                    : document.storeNameEn)
              : (document.storeNameEn.isNotEmpty
                    ? document.storeNameEn
                    : document.storeNameAr);
          if (name.isNotEmpty) {
            children.add(
              pw.Text(
                name,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: titleFontSize,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            );
          }
          break;
        case DocumentHeaderElement.storeAddress:
          if (document.storeAddress != null) {
            children.add(
              pw.Text(
                document.storeAddress!,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: subFontSize,
                  color: PdfColors.grey700,
                ),
              ),
            );
          }
          break;
        case DocumentHeaderElement.storeContact:
          final contact = [
            if (document.storePhone != null) document.storePhone!,
            if (document.storeEmail != null) document.storeEmail!,
          ].join('  •  ');
          if (contact.isNotEmpty) {
            children.add(
              pw.Text(
                contact,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: subFontSize,
                  color: PdfColors.grey700,
                ),
              ),
            );
          }
          break;
        case DocumentHeaderElement.taxNumber:
          if (document.storeTaxNumber != null) {
            children.add(
              pw.Text(
                '${isArabic ? 'الرقم الضريبي' : 'VAT No.'}: ${document.storeTaxNumber}',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: subFontSize),
              ),
            );
          }
          break;
        case DocumentHeaderElement.commercialRegistration:
          if (document.storeCommercialRegistration != null) {
            children.add(
              pw.Text(
                '${isArabic ? 'السجل التجاري' : 'CR No.'}: ${document.storeCommercialRegistration}',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: subFontSize),
              ),
            );
          }
          break;
        case DocumentHeaderElement.documentTitle:
          children.add(pw.SizedBox(height: 4));
          children.add(
            pw.Container(
              padding: pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: isCompact ? 3 : 5,
              ),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey200,
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(
                DocumentLayoutHelper.resolveDocumentTitle(
                  template,
                  document.documentType,
                  isArabic: isArabic,
                ),
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: baseFontSize + 1,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          );
          break;
        case DocumentHeaderElement.headerNote:
          final note = template.customHeaderNote?.trim().isNotEmpty == true
              ? template.customHeaderNote!.trim()
              : document.storeHeaderNote;
          if (note != null && note.isNotEmpty) {
            children.add(pw.SizedBox(height: 3));
            children.add(
              pw.Text(
                note,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: subFontSize,
                  color: PdfColors.grey800,
                ),
              ),
            );
          }
          break;
        case DocumentHeaderElement.documentNumber:
        case DocumentHeaderElement.documentDate:
        case DocumentHeaderElement.partyInfo:
        case DocumentHeaderElement.warehouseInfo:
        case DocumentHeaderElement.cashierOrOperator:
          // Rendered in Business & Party Info section below.
          break;
      }
    }

    if (children.isEmpty) return null;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        ...children,
        pw.SizedBox(height: 4),
        pw.Divider(color: PdfColors.grey400, thickness: 0.5),
      ],
    );
  }

  pw.Widget? _buildPartyInfoSection({
    required PrintableDocument document,
    required DocumentTemplate template,
    required bool isArabic,
    required bool isCompact,
    required double baseFontSize,
    required double subFontSize,
  }) {
    final rows = <pw.Widget>[];
    for (final item in template.headerElements.where((e) => e.visible)) {
      switch (item.element) {
        case DocumentHeaderElement.documentNumber:
          rows.add(
            _metaRow(
              isArabic ? 'رقم المستند' : 'Document #',
              document.documentNumber,
              subFontSize,
              boldValue: true,
            ),
          );
          if (document.externalReferenceNumber != null) {
            rows.add(
              _metaRow(
                isArabic ? 'مرجع المورد' : 'Supplier Ref.',
                document.externalReferenceNumber!,
                subFontSize,
              ),
            );
          }
          break;
        case DocumentHeaderElement.documentDate:
          rows.add(
            _metaRow(
              isArabic ? 'التاريخ' : 'Date',
              DocumentLayoutHelper.formatTimestamp(document.issuedAt),
              subFontSize,
            ),
          );
          break;
        case DocumentHeaderElement.partyInfo:
          if (document.partyName != null) {
            final label = isArabic
                ? (document.partyLabelAr ?? 'الطرف')
                : (document.partyLabelEn ?? 'Party');
            rows.add(_metaRow(label, document.partyName!, subFontSize));
          }
          if (document.partyPhone != null) {
            rows.add(
              _metaRow(
                isArabic ? 'الهاتف' : 'Phone',
                document.partyPhone!,
                subFontSize,
              ),
            );
          }
          break;
        case DocumentHeaderElement.warehouseInfo:
          if (document.warehouseName != null) {
            rows.add(
              _metaRow(
                isArabic ? 'المستودع' : 'Warehouse',
                document.warehouseName!,
                subFontSize,
              ),
            );
          }
          break;
        case DocumentHeaderElement.cashierOrOperator:
          if (document.operatorName != null) {
            rows.add(
              _metaRow(
                isArabic ? 'المستخدم' : 'Operator',
                document.operatorName!,
                subFontSize,
              ),
            );
          }
          break;
        default:
          break;
      }
    }

    if (rows.isEmpty) return null;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  pw.Widget? _buildItemsTableSection({
    required PrintableDocument document,
    required DocumentTemplate template,
    required bool isArabic,
    required bool isCompact,
    required double baseFontSize,
    required double subFontSize,
  }) {
    final visibleColumns = template.columns
        .where((c) => c.visible)
        .toList(growable: false);
    if (visibleColumns.isEmpty) return null;

    // Reverse visual column order in RTL so start-aligned columns appear on the
    // right side in pdf's Table widget.
    final orderedColumns = isArabic
        ? visibleColumns.reversed.toList(growable: false)
        : visibleColumns;

    final columnWidths = <int, pw.TableColumnWidth>{};
    for (var i = 0; i < orderedColumns.length; i++) {
      columnWidths[i] = pw.FlexColumnWidth(orderedColumns[i].flex);
    }

    final tableRows = <pw.TableRow>[
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: orderedColumns
            .map(
              (col) => pw.Padding(
                padding: pw.EdgeInsets.symmetric(
                  horizontal: isCompact ? 2 : 5,
                  vertical: isCompact ? 3 : 5,
                ),
                child: pw.Text(
                  DocumentLayoutHelper.resolveColumnLabel(
                    col,
                    documentType: document.documentType,
                    isArabic: isArabic,
                  ),
                  textAlign: _mapAlignment(col.alignment, isArabic),
                  style: pw.TextStyle(
                    fontSize: subFontSize,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            )
            .toList(growable: false),
      ),
    ];

    for (final line in document.lines) {
      tableRows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.4),
            ),
          ),
          children: orderedColumns
              .map(
                (col) => pw.Padding(
                  padding: pw.EdgeInsets.symmetric(
                    horizontal: isCompact ? 2 : 5,
                    vertical: isCompact ? 3 : 5,
                  ),
                  child: pw.Text(
                    DocumentLayoutHelper.resolveCellValue(
                      columnType: col.type,
                      line: line,
                      template: template,
                    ),
                    textAlign: _mapAlignment(col.alignment, isArabic),
                    style: pw.TextStyle(fontSize: subFontSize),
                  ),
                ),
              )
              .toList(growable: false),
        ),
      );
    }

    return pw.Table(
      columnWidths: columnWidths,
      border: pw.TableBorder.symmetric(
        outside: const pw.BorderSide(color: PdfColors.grey400, width: 0.5),
      ),
      children: tableRows,
    );
  }

  pw.Widget? _buildFinancialSummarySection({
    required PrintableDocument document,
    required DocumentTemplate template,
    required bool isArabic,
    required bool isCompact,
    required double baseFontSize,
  }) {
    final rows = <pw.Widget>[];
    for (final config in template.financialFields.where((f) => f.visible)) {
      final value = DocumentLayoutHelper.resolveFinancialValue(
        config.field,
        document: document,
        isArabic: isArabic,
      );
      if (value == null) continue;
      final isGrandTotal = config.field == DocumentFinancialField.total;
      if (isGrandTotal) {
        rows.add(pw.Divider(color: PdfColors.grey500, thickness: 0.7));
      }
      rows.add(
        _metaRow(
          DocumentLayoutHelper.resolveFinancialLabel(
            config.field,
            document: document,
            isArabic: isArabic,
          ),
          value,
          isGrandTotal ? baseFontSize + 1 : baseFontSize - 0.5,
          boldLabel: isGrandTotal,
          boldValue: isGrandTotal,
        ),
      );
    }

    if (rows.isEmpty) return null;
    return pw.Container(
      padding: pw.EdgeInsets.all(isCompact ? 4 : 8),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }

  pw.Widget? _buildFooterSection({
    required PrintableDocument document,
    required DocumentTemplate template,
    required bool isArabic,
    required bool isCompact,
    required double subFontSize,
  }) {
    final items = <pw.Widget>[];
    for (final config in template.footerElements.where((f) => f.visible)) {
      String? text;
      String? prefix;
      switch (config.element) {
        case DocumentFooterElement.receiptFooterNote:
          text = document.storeFooterNote;
          break;
        case DocumentFooterElement.warrantyPolicy:
          prefix = isArabic ? 'سياسة الضمان: ' : 'Warranty: ';
          text = document.storeWarrantyPolicy;
          break;
        case DocumentFooterElement.returnPolicy:
          prefix = isArabic ? 'سياسة الاسترجاع: ' : 'Return Policy: ';
          text = document.storeReturnPolicy;
          break;
        case DocumentFooterElement.transactionNotes:
          prefix = isArabic ? 'ملاحظات: ' : 'Notes: ';
          text = document.notes;
          break;
        case DocumentFooterElement.customFooterNote:
          text = template.customFooterNote?.trim();
          break;
      }
      if (text != null && text.isNotEmpty) {
        items.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 3),
            child: pw.Text(
              '${prefix ?? ''}$text',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: subFontSize,
                color: PdfColors.grey700,
              ),
            ),
          ),
        );
      }
    }

    if (items.isEmpty) return null;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Divider(color: PdfColors.grey400, thickness: 0.5),
        pw.SizedBox(height: 3),
        ...items,
      ],
    );
  }

  pw.Widget _metaRow(
    String label,
    String value,
    double fontSize, {
    bool boldLabel = false,
    bool boldValue = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: boldLabel ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: boldLabel ? PdfColors.black : PdfColors.grey700,
            ),
          ),
          pw.SizedBox(width: 8),
          pw.Flexible(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: fontSize,
                fontWeight: boldValue
                    ? pw.FontWeight.bold
                    : pw.FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.TextAlign _mapAlignment(DocumentColumnAlignment alignment, bool isArabic) {
    switch (alignment) {
      case DocumentColumnAlignment.start:
        return isArabic ? pw.TextAlign.right : pw.TextAlign.left;
      case DocumentColumnAlignment.center:
        return pw.TextAlign.center;
      case DocumentColumnAlignment.end:
        return isArabic ? pw.TextAlign.left : pw.TextAlign.right;
    }
  }

  Future<pw.MemoryImage?> _loadLogoImage(String? rawLogo) async {
    final decoded = DocumentLayoutHelper.tryDecodeBase64Logo(rawLogo);
    if (decoded != null) {
      return pw.MemoryImage(decoded);
    }
    final trimmed = rawLogo?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      try {
        final uri = Uri.tryParse(trimmed);
        if (uri != null) {
          final response = await http
              .get(uri)
              .timeout(const Duration(seconds: 5));
          if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
            return pw.MemoryImage(response.bodyBytes);
          }
        }
      } catch (_) {
        return null;
      }
      return null;
    }

    try {
      final file = File(trimmed);
      if (file.existsSync()) {
        return pw.MemoryImage(file.readAsBytesSync());
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<({pw.Font regular, pw.Font bold})> _loadFonts() async {
    if (_cachedRegular != null && _cachedBold != null) {
      return (regular: _cachedRegular!, bold: _cachedBold!);
    }

    try {
      final regularData = await rootBundle.load(_regularFontAsset);
      final boldData = await rootBundle.load(_boldFontAsset);
      _cachedRegular = pw.Font.ttf(regularData);
      _cachedBold = pw.Font.ttf(boldData);
      return (regular: _cachedRegular!, bold: _cachedBold!);
    } catch (_) {
      // Fallback for unit tests where Flutter asset bundle may not load files.
      final regularFile = File(_regularFontAsset);
      final boldFile = File(_boldFontAsset);
      if (regularFile.existsSync() && boldFile.existsSync()) {
        _cachedRegular = pw.Font.ttf(
          ByteData.sublistView(regularFile.readAsBytesSync()),
        );
        _cachedBold = pw.Font.ttf(
          ByteData.sublistView(boldFile.readAsBytesSync()),
        );
        return (regular: _cachedRegular!, bold: _cachedBold!);
      }
      return (regular: pw.Font.helvetica(), bold: pw.Font.helveticaBold());
    }
  }
}
