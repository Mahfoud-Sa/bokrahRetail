import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';

/// Capability descriptor for a [DocumentType].
///
/// Controls which document types are enabled in the UI and which columns,
/// header elements, financial fields, and footer elements are actually backed
/// by real persisted data for that document type.
class DocumentTypeDescriptor {
  final DocumentType type;
  final bool enabled;
  final List<DocumentHeaderElement> supportedHeaderElements;
  final List<DocumentColumnType> supportedColumns;
  final List<DocumentFinancialField> supportedFinancialFields;
  final List<DocumentFooterElement> supportedFooterElements;

  const DocumentTypeDescriptor({
    required this.type,
    required this.enabled,
    required this.supportedHeaderElements,
    required this.supportedColumns,
    required this.supportedFinancialFields,
    required this.supportedFooterElements,
  });
}

/// Central extensible registry of supported business document types.
///
/// Future document types (vouchers, returns, adjustments, transfers,
/// quotations, barcode labels) are registered as `enabled: false` and hidden
/// from users until their underlying domain features are implemented.
class DocumentTypeRegistry {
  const DocumentTypeRegistry._();

  static const List<DocumentTypeDescriptor> _descriptors = [
    DocumentTypeDescriptor(
      type: DocumentType.salesInvoice,
      enabled: true,
      supportedHeaderElements: [
        DocumentHeaderElement.storeLogo,
        DocumentHeaderElement.storeName,
        DocumentHeaderElement.storeAddress,
        DocumentHeaderElement.storeContact,
        DocumentHeaderElement.taxNumber,
        DocumentHeaderElement.commercialRegistration,
        DocumentHeaderElement.documentTitle,
        DocumentHeaderElement.documentNumber,
        DocumentHeaderElement.documentDate,
        DocumentHeaderElement.partyInfo,
        DocumentHeaderElement.cashierOrOperator,
        DocumentHeaderElement.headerNote,
      ],
      supportedColumns: [
        DocumentColumnType.rowIndex,
        DocumentColumnType.itemName,
        DocumentColumnType.barcode,
        // Measurement unit is intentionally omitted until sales lines store
        // unit snapshots.
        DocumentColumnType.quantity,
        DocumentColumnType.unitPrice,
        DocumentColumnType.lineTotal,
      ],
      supportedFinancialFields: [
        DocumentFinancialField.subtotal,
        DocumentFinancialField.discount,
        DocumentFinancialField.taxableAmount,
        DocumentFinancialField.taxRate,
        DocumentFinancialField.taxAmount,
        DocumentFinancialField.total,
        DocumentFinancialField.amountReceived,
        DocumentFinancialField.changeDue,
        DocumentFinancialField.paymentMethod,
      ],
      supportedFooterElements: [
        DocumentFooterElement.receiptFooterNote,
        DocumentFooterElement.warrantyPolicy,
        DocumentFooterElement.returnPolicy,
        DocumentFooterElement.transactionNotes,
        DocumentFooterElement.customFooterNote,
      ],
    ),
    DocumentTypeDescriptor(
      type: DocumentType.purchaseInvoice,
      enabled: true,
      supportedHeaderElements: [
        DocumentHeaderElement.storeLogo,
        DocumentHeaderElement.storeName,
        DocumentHeaderElement.storeAddress,
        DocumentHeaderElement.storeContact,
        DocumentHeaderElement.taxNumber,
        DocumentHeaderElement.commercialRegistration,
        DocumentHeaderElement.documentTitle,
        DocumentHeaderElement.documentNumber,
        DocumentHeaderElement.documentDate,
        DocumentHeaderElement.partyInfo,
        DocumentHeaderElement.warehouseInfo,
        DocumentHeaderElement.cashierOrOperator,
        DocumentHeaderElement.headerNote,
      ],
      supportedColumns: [
        DocumentColumnType.rowIndex,
        DocumentColumnType.itemName,
        DocumentColumnType.barcode,
        DocumentColumnType.unit,
        DocumentColumnType.quantity,
        DocumentColumnType.unitPrice,
        DocumentColumnType.lineTotal,
      ],
      supportedFinancialFields: [
        DocumentFinancialField.subtotal,
        DocumentFinancialField.discount,
        DocumentFinancialField.taxableAmount,
        DocumentFinancialField.taxRate,
        DocumentFinancialField.taxAmount,
        DocumentFinancialField.total,
        DocumentFinancialField.paymentStatus,
      ],
      supportedFooterElements: [
        DocumentFooterElement.receiptFooterNote,
        DocumentFooterElement.transactionNotes,
        DocumentFooterElement.customFooterNote,
      ],
    ),
    // Future document types (disabled until implemented in domain layer).
    DocumentTypeDescriptor(
      type: DocumentType.receiptVoucher,
      enabled: false,
      supportedHeaderElements: [],
      supportedColumns: [],
      supportedFinancialFields: [],
      supportedFooterElements: [],
    ),
    DocumentTypeDescriptor(
      type: DocumentType.paymentVoucher,
      enabled: false,
      supportedHeaderElements: [],
      supportedColumns: [],
      supportedFinancialFields: [],
      supportedFooterElements: [],
    ),
    DocumentTypeDescriptor(
      type: DocumentType.salesReturn,
      enabled: false,
      supportedHeaderElements: [],
      supportedColumns: [],
      supportedFinancialFields: [],
      supportedFooterElements: [],
    ),
    DocumentTypeDescriptor(
      type: DocumentType.purchaseReturn,
      enabled: false,
      supportedHeaderElements: [],
      supportedColumns: [],
      supportedFinancialFields: [],
      supportedFooterElements: [],
    ),
    DocumentTypeDescriptor(
      type: DocumentType.stockAdjustment,
      enabled: false,
      supportedHeaderElements: [],
      supportedColumns: [],
      supportedFinancialFields: [],
      supportedFooterElements: [],
    ),
    DocumentTypeDescriptor(
      type: DocumentType.warehouseTransfer,
      enabled: false,
      supportedHeaderElements: [],
      supportedColumns: [],
      supportedFinancialFields: [],
      supportedFooterElements: [],
    ),
    DocumentTypeDescriptor(
      type: DocumentType.quotation,
      enabled: false,
      supportedHeaderElements: [],
      supportedColumns: [],
      supportedFinancialFields: [],
      supportedFooterElements: [],
    ),
    DocumentTypeDescriptor(
      type: DocumentType.barcodeLabel,
      enabled: false,
      supportedHeaderElements: [],
      supportedColumns: [],
      supportedFinancialFields: [],
      supportedFooterElements: [],
    ),
  ];

  static List<DocumentTypeDescriptor> get enabledDescriptors =>
      _descriptors.where((d) => d.enabled).toList(growable: false);

  static List<DocumentType> get enabledTypes =>
      enabledDescriptors.map((d) => d.type).toList(growable: false);

  static bool isEnabled(DocumentType type) => descriptorFor(type).enabled;

  static DocumentTypeDescriptor descriptorFor(DocumentType type) {
    for (final descriptor in _descriptors) {
      if (descriptor.type == type) return descriptor;
    }
    return _descriptors.first;
  }

  /// Sanitizes a loaded or migrated [DocumentTemplate] so it only retains
  /// elements, columns, and financial fields actually supported by its
  /// [DocumentType], while appending any newly introduced supported defaults.
  static DocumentTemplate sanitizeTemplate(DocumentTemplate template) {
    final desc = descriptorFor(template.documentType);

    final validSections = <DocumentSectionConfig>[];
    final seenSections = <DocumentSectionType>{};
    for (final section in template.sections) {
      if (seenSections.add(section.type)) {
        validSections.add(section);
      }
    }
    for (final sectionType in DocumentSectionType.values) {
      if (seenSections.add(sectionType)) {
        validSections.add(DocumentSectionConfig(type: sectionType));
      }
    }

    final validHeader = <DocumentHeaderElementConfig>[];
    final seenHeader = <DocumentHeaderElement>{};
    for (final item in template.headerElements) {
      if (desc.supportedHeaderElements.contains(item.element) &&
          seenHeader.add(item.element)) {
        validHeader.add(item);
      }
    }
    for (final supported in desc.supportedHeaderElements) {
      if (seenHeader.add(supported)) {
        validHeader.add(
          DocumentHeaderElementConfig(element: supported, visible: false),
        );
      }
    }

    final validColumns = <DocumentColumnConfig>[];
    final seenColumns = <DocumentColumnType>{};
    for (final col in template.columns) {
      if (desc.supportedColumns.contains(col.type) &&
          seenColumns.add(col.type)) {
        validColumns.add(col);
      }
    }
    for (final supported in desc.supportedColumns) {
      if (seenColumns.add(supported)) {
        validColumns.add(
          DocumentColumnConfig(type: supported, visible: false),
        );
      }
    }

    final validFinancial = <DocumentFinancialFieldConfig>[];
    final seenFinancial = <DocumentFinancialField>{};
    for (final field in template.financialFields) {
      if (desc.supportedFinancialFields.contains(field.field) &&
          seenFinancial.add(field.field)) {
        validFinancial.add(field);
      }
    }
    for (final supported in desc.supportedFinancialFields) {
      if (seenFinancial.add(supported)) {
        validFinancial.add(
          DocumentFinancialFieldConfig(field: supported, visible: false),
        );
      }
    }

    final validFooter = <DocumentFooterElementConfig>[];
    final seenFooter = <DocumentFooterElement>{};
    for (final item in template.footerElements) {
      if (desc.supportedFooterElements.contains(item.element) &&
          seenFooter.add(item.element)) {
        validFooter.add(item);
      }
    }
    for (final supported in desc.supportedFooterElements) {
      if (seenFooter.add(supported)) {
        validFooter.add(
          DocumentFooterElementConfig(element: supported, visible: false),
        );
      }
    }

    return template.copyWith(
      sections: validSections,
      headerElements: validHeader,
      columns: validColumns,
      financialFields: validFinancial,
      footerElements: validFooter,
    );
  }
}
