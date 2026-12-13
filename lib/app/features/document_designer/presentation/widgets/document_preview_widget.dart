import 'dart:io';

import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printable_document.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_layout_helper.dart';
import 'package:flutter/material.dart';

/// Shared Flutter WYSIWYG preview renderer for any [PrintableDocument] using
/// [DocumentTemplate] and [PrinterConfiguration].
///
/// Consumes the same layout and labeling rules as `PdfDocumentRenderer` via
/// [DocumentLayoutHelper] so live previews match exported PDFs and prints.
class DocumentPreviewWidget extends StatelessWidget {
  final PrintableDocument document;
  final DocumentTemplate template;
  final PrinterConfiguration printerConfig;
  final bool? forceArabic;

  const DocumentPreviewWidget({
    super.key,
    required this.document,
    required this.template,
    required this.printerConfig,
    this.forceArabic,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic =
        forceArabic ?? Localizations.localeOf(context).languageCode == 'ar';
    final isCompact =
        template.compactLayout || printerConfig.paperSize.isThermal;
    final paperMaxWidth = _resolvePreviewWidth(printerConfig);
    final paperPadding = _resolvePreviewPadding(printerConfig, isCompact);

    final sections = <Widget>[];
    for (final section in template.sections) {
      if (!section.visible) continue;
      final built = _buildSection(
        context: context,
        sectionType: section.type,
        isArabic: isArabic,
        isCompact: isCompact,
      );
      if (built != null) {
        sections.add(built);
        sections.add(SizedBox(height: isCompact ? BkSpace.sm : BkSpace.md));
      }
    }

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: paperMaxWidth),
          child: Material(
            color: Colors.white,
            elevation: 2,
            borderRadius: BorderRadius.circular(
              isCompact ? BkRadius.sm : BkRadius.md,
            ),
            child: Container(
              width: double.infinity,
              padding: paperPadding,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(
                  isCompact ? BkRadius.sm : BkRadius.md,
                ),
              ),
              child: DefaultTextStyle(
                style: TextStyle(
                  color: Colors.grey.shade900,
                  fontSize: isCompact ? 11.5 : 13,
                  height: 1.35,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: sections,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  double _resolvePreviewWidth(PrinterConfiguration config) {
    final isLandscape =
        !config.paperSize.isThermal &&
        config.orientation == DocumentPageOrientation.landscape;
    switch (config.paperSize) {
      case DocumentPaperSize.thermal58mm:
        return 300;
      case DocumentPaperSize.thermal80mm:
        return 380;
      case DocumentPaperSize.a5:
        return isLandscape ? 640 : 520;
      case DocumentPaperSize.a4:
        return isLandscape ? 860 : 680;
      case DocumentPaperSize.custom:
        final effectiveMm = isLandscape
            ? config.paperHeightMm
            : config.paperWidthMm;
        return (effectiveMm * 3.2).clamp(280.0, 920.0);
    }
  }

  EdgeInsets _resolvePreviewPadding(
    PrinterConfiguration config,
    bool isCompact,
  ) {
    final scale = isCompact ? 2.0 : 1.8;
    return EdgeInsets.fromLTRB(
      (config.margins.leftMm * scale).clamp(8.0, 56.0),
      (config.margins.topMm * scale).clamp(8.0, 56.0),
      (config.margins.rightMm * scale).clamp(8.0, 56.0),
      (config.margins.bottomMm * scale).clamp(8.0, 56.0),
    );
  }

  Widget? _buildSection({
    required BuildContext context,
    required DocumentSectionType sectionType,
    required bool isArabic,
    required bool isCompact,
  }) {
    switch (sectionType) {
      case DocumentSectionType.header:
        return _buildHeaderSection(isArabic: isArabic, isCompact: isCompact);
      case DocumentSectionType.businessAndPartyInfo:
        return _buildPartyInfoSection(isArabic: isArabic, isCompact: isCompact);
      case DocumentSectionType.itemsTable:
        return _buildItemsTableSection(
          isArabic: isArabic,
          isCompact: isCompact,
        );
      case DocumentSectionType.financialSummary:
        return _buildFinancialSummarySection(
          isArabic: isArabic,
          isCompact: isCompact,
        );
      case DocumentSectionType.footer:
        return _buildFooterSection(isArabic: isArabic, isCompact: isCompact);
    }
  }

  Widget? _buildHeaderSection({
    required bool isArabic,
    required bool isCompact,
  }) {
    final children = <Widget>[];
    for (final item in template.headerElements.where((e) => e.visible)) {
      switch (item.element) {
        case DocumentHeaderElement.storeLogo:
          final logoWidget = _buildLogoWidget(isCompact: isCompact);
          if (logoWidget != null) {
            children.add(Center(child: logoWidget));
            children.add(const SizedBox(height: 6));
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
              Text(
                name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isCompact ? 15 : 20,
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                ),
              ),
            );
          }
          break;
        case DocumentHeaderElement.storeAddress:
          if (document.storeAddress != null) {
            children.add(
              Text(
                document.storeAddress!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isCompact ? 10.5 : 12,
                  color: Colors.grey.shade700,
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
              Text(
                contact,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isCompact ? 10.5 : 12,
                  color: Colors.grey.shade700,
                ),
              ),
            );
          }
          break;
        case DocumentHeaderElement.taxNumber:
          if (document.storeTaxNumber != null) {
            children.add(
              Text(
                '${isArabic ? 'الرقم الضريبي' : 'VAT No.'}: ${document.storeTaxNumber}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isCompact ? 10.5 : 12,
                  color: Colors.grey.shade800,
                ),
              ),
            );
          }
          break;
        case DocumentHeaderElement.commercialRegistration:
          if (document.storeCommercialRegistration != null) {
            children.add(
              Text(
                '${isArabic ? 'السجل التجاري' : 'CR No.'}: ${document.storeCommercialRegistration}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isCompact ? 10.5 : 12,
                  color: Colors.grey.shade800,
                ),
              ),
            );
          }
          break;
        case DocumentHeaderElement.documentTitle:
          children.add(const SizedBox(height: 6));
          children.add(
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: isCompact ? 4 : 6,
              ),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                DocumentLayoutHelper.resolveDocumentTitle(
                  template,
                  document.documentType,
                  isArabic: isArabic,
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isCompact ? 12.5 : 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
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
            children.add(const SizedBox(height: 4));
            children.add(
              Text(
                note,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isCompact ? 10.5 : 12,
                  color: Colors.grey.shade700,
                ),
              ),
            );
          }
          break;
        default:
          break;
      }
    }

    if (children.isEmpty) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...children,
        const SizedBox(height: 8),
        Divider(height: 1, color: Colors.grey.shade300),
      ],
    );
  }

  Widget? _buildPartyInfoSection({
    required bool isArabic,
    required bool isCompact,
  }) {
    final rows = <Widget>[];
    for (final item in template.headerElements.where((e) => e.visible)) {
      switch (item.element) {
        case DocumentHeaderElement.documentNumber:
          rows.add(
            _metaRow(
              isArabic ? 'رقم المستند' : 'Document #',
              document.documentNumber,
              boldValue: true,
              isCompact: isCompact,
            ),
          );
          if (document.externalReferenceNumber != null) {
            rows.add(
              _metaRow(
                isArabic ? 'مرجع المورد' : 'Supplier Ref.',
                document.externalReferenceNumber!,
                isCompact: isCompact,
              ),
            );
          }
          break;
        case DocumentHeaderElement.documentDate:
          rows.add(
            _metaRow(
              isArabic ? 'التاريخ' : 'Date',
              DocumentLayoutHelper.formatTimestamp(document.issuedAt),
              isCompact: isCompact,
            ),
          );
          break;
        case DocumentHeaderElement.partyInfo:
          if (document.partyName != null) {
            final label = isArabic
                ? (document.partyLabelAr ?? 'الطرف')
                : (document.partyLabelEn ?? 'Party');
            rows.add(
              _metaRow(label, document.partyName!, isCompact: isCompact),
            );
          }
          if (document.partyPhone != null) {
            rows.add(
              _metaRow(
                isArabic ? 'الهاتف' : 'Phone',
                document.partyPhone!,
                isCompact: isCompact,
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
                isCompact: isCompact,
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
                isCompact: isCompact,
              ),
            );
          }
          break;
        default:
          break;
      }
    }

    if (rows.isEmpty) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  Widget? _buildItemsTableSection({
    required bool isArabic,
    required bool isCompact,
  }) {
    final visibleColumns = template.columns
        .where((c) => c.visible)
        .toList(growable: false);
    if (visibleColumns.isEmpty) return null;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: Colors.grey.shade100,
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 6 : 10,
              vertical: isCompact ? 5 : 8,
            ),
            child: Row(
              children: visibleColumns
                  .map(
                    (col) => Expanded(
                      flex: (col.flex * 10).round().clamp(1, 100),
                      child: Text(
                        DocumentLayoutHelper.resolveColumnLabel(
                          col,
                          documentType: document.documentType,
                          isArabic: isArabic,
                        ),
                        textAlign: _mapTextAlign(col.alignment),
                        style: TextStyle(
                          fontSize: isCompact ? 10.5 : 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
          for (final line in document.lines)
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 6 : 10,
                vertical: isCompact ? 5 : 8,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: visibleColumns
                    .map(
                      (col) => Expanded(
                        flex: (col.flex * 10).round().clamp(1, 100),
                        child: Text(
                          DocumentLayoutHelper.resolveCellValue(
                            columnType: col.type,
                            line: line,
                            template: template,
                          ),
                          textAlign: _mapTextAlign(col.alignment),
                          style: TextStyle(
                            fontSize: isCompact ? 10.5 : 12,
                            color: Colors.grey.shade900,
                          ),
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
        ],
      ),
    );
  }

  Widget? _buildFinancialSummarySection({
    required bool isArabic,
    required bool isCompact,
  }) {
    final rows = <Widget>[];
    for (final config in template.financialFields.where((f) => f.visible)) {
      final value = DocumentLayoutHelper.resolveFinancialValue(
        config.field,
        document: document,
        isArabic: isArabic,
      );
      if (value == null) continue;
      final isGrandTotal = config.field == DocumentFinancialField.total;
      if (isGrandTotal) {
        rows.add(Divider(height: 12, color: Colors.grey.shade400));
      }
      rows.add(
        _metaRow(
          DocumentLayoutHelper.resolveFinancialLabel(
            config.field,
            document: document,
            isArabic: isArabic,
          ),
          value,
          boldLabel: isGrandTotal,
          boldValue: isGrandTotal,
          isCompact: isCompact,
          fontSizeOverride: isGrandTotal ? (isCompact ? 13 : 15) : null,
        ),
      );
    }

    if (rows.isEmpty) return null;
    return Container(
      padding: EdgeInsets.all(isCompact ? 8 : 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }

  Widget? _buildFooterSection({
    required bool isArabic,
    required bool isCompact,
  }) {
    final items = <Widget>[];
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
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '${prefix ?? ''}$text',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isCompact ? 10 : 11.5,
                color: Colors.grey.shade700,
              ),
            ),
          ),
        );
      }
    }

    if (items.isEmpty) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 1, color: Colors.grey.shade300),
        const SizedBox(height: 6),
        ...items,
      ],
    );
  }

  Widget _metaRow(
    String label,
    String value, {
    bool boldLabel = false,
    bool boldValue = false,
    required bool isCompact,
    double? fontSizeOverride,
  }) {
    final size = fontSizeOverride ?? (isCompact ? 11.0 : 12.5);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: size,
              fontWeight: boldLabel ? FontWeight.w700 : FontWeight.w500,
              color: boldLabel ? Colors.black87 : Colors.grey.shade700,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: size,
                fontWeight: boldValue ? FontWeight.w700 : FontWeight.w500,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _buildLogoWidget({required bool isCompact}) {
    final raw = document.storeLogo?.trim();
    if (raw == null || raw.isEmpty) return null;

    final height = isCompact ? 40.0 : 56.0;
    final bytes = DocumentLayoutHelper.tryDecodeBase64Logo(raw);
    if (bytes != null) {
      return Image.memory(bytes, height: height, fit: BoxFit.contain);
    }
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return Image.network(
        raw,
        height: height,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    }
    try {
      final file = File(raw);
      if (file.existsSync()) {
        return Image.file(file, height: height, fit: BoxFit.contain);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  TextAlign _mapTextAlign(DocumentColumnAlignment alignment) {
    switch (alignment) {
      case DocumentColumnAlignment.start:
        return TextAlign.start;
      case DocumentColumnAlignment.center:
        return TextAlign.center;
      case DocumentColumnAlignment.end:
        return TextAlign.end;
    }
  }
}
