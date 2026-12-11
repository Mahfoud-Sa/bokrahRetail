import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/product_name_composition.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_type_registry.dart';

/// JSON-serializable model for [DocumentTemplate] with schema version handling
/// and built-in default template seeds.
class DocumentTemplateModel extends DocumentTemplate {
  static const String defaultSalesThermalId = 'sys_sales_thermal_80mm';
  static const String defaultSalesA4Id = 'sys_sales_a4';
  static const String defaultPurchaseA4Id = 'sys_purchase_a4';

  const DocumentTemplateModel({
    required super.id,
    super.schemaVersion = DocumentTemplate.currentSchemaVersion,
    required super.documentType,
    required super.name,
    super.isDefault = false,
    super.isSystemTemplate = false,
    required super.sections,
    required super.headerElements,
    required super.columns,
    super.productNameComposition = const ProductNameComposition(),
    required super.financialFields,
    required super.footerElements,
    super.customDocumentTitleAr,
    super.customDocumentTitleEn,
    super.customHeaderNote,
    super.customFooterNote,
    super.compactLayout = false,
    required super.updatedAt,
  });

  factory DocumentTemplateModel.fromEntity(DocumentTemplate entity) {
    return DocumentTemplateModel(
      id: entity.id,
      schemaVersion: entity.schemaVersion,
      documentType: entity.documentType,
      name: entity.name,
      isDefault: entity.isDefault,
      isSystemTemplate: entity.isSystemTemplate,
      sections: entity.sections,
      headerElements: entity.headerElements,
      columns: entity.columns,
      productNameComposition: entity.productNameComposition,
      financialFields: entity.financialFields,
      footerElements: entity.footerElements,
      customDocumentTitleAr: entity.customDocumentTitleAr,
      customDocumentTitleEn: entity.customDocumentTitleEn,
      customHeaderNote: entity.customHeaderNote,
      customFooterNote: entity.customFooterNote,
      compactLayout: entity.compactLayout,
      updatedAt: entity.updatedAt,
    );
  }

  /// Parses and migrates a stored template map to
  /// [DocumentTemplate.currentSchemaVersion] and sanitizes capabilities.
  factory DocumentTemplateModel.fromMap(Map<String, dynamic> rawMap) {
    final map = _migrateToLatest(rawMap);
    final docType = DocumentType.fromKey(map['documentType']?.toString());

    final sections = _parseList(
      map['sections'],
      DocumentSectionConfig.tryFromMap,
    );
    final headerElements = _parseList(
      map['headerElements'],
      DocumentHeaderElementConfig.tryFromMap,
    );
    final columns = _parseList(
      map['columns'],
      DocumentColumnConfig.tryFromMap,
    );
    final financialFields = _parseList(
      map['financialFields'],
      DocumentFinancialFieldConfig.tryFromMap,
    );
    final footerElements = _parseList(
      map['footerElements'],
      DocumentFooterElementConfig.tryFromMap,
    );

    final rawComposition = map['productNameComposition'];
    final composition = rawComposition is Map
        ? ProductNameComposition.fromMap(
            Map<String, dynamic>.from(rawComposition),
          )
        : const ProductNameComposition();

    final parsed = DocumentTemplate(
      id: map['id']?.toString() ?? '',
      schemaVersion: DocumentTemplate.currentSchemaVersion,
      documentType: docType,
      name: map['name']?.toString() ?? '',
      isDefault: map['isDefault'] is bool ? map['isDefault'] as bool : false,
      isSystemTemplate: map['isSystemTemplate'] is bool
          ? map['isSystemTemplate'] as bool
          : false,
      sections: sections,
      headerElements: headerElements,
      columns: columns,
      productNameComposition: composition,
      financialFields: financialFields,
      footerElements: footerElements,
      customDocumentTitleAr: map['customDocumentTitleAr']?.toString(),
      customDocumentTitleEn: map['customDocumentTitleEn']?.toString(),
      customHeaderNote: map['customHeaderNote']?.toString(),
      customFooterNote: map['customFooterNote']?.toString(),
      compactLayout: map['compactLayout'] is bool
          ? map['compactLayout'] as bool
          : false,
      updatedAt:
          DateTime.tryParse(map['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );

    return DocumentTemplateModel.fromEntity(
      DocumentTypeRegistry.sanitizeTemplate(parsed),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'schemaVersion': schemaVersion,
      'documentType': documentType.key,
      'name': name,
      'isDefault': isDefault,
      'isSystemTemplate': isSystemTemplate,
      'sections': sections.map((s) => s.toMap()).toList(growable: false),
      'headerElements': headerElements
          .map((h) => h.toMap())
          .toList(growable: false),
      'columns': columns.map((c) => c.toMap()).toList(growable: false),
      'productNameComposition': productNameComposition.toMap(),
      'financialFields': financialFields
          .map((f) => f.toMap())
          .toList(growable: false),
      'footerElements': footerElements
          .map((f) => f.toMap())
          .toList(growable: false),
      if (customDocumentTitleAr != null)
        'customDocumentTitleAr': customDocumentTitleAr,
      if (customDocumentTitleEn != null)
        'customDocumentTitleEn': customDocumentTitleEn,
      if (customHeaderNote != null) 'customHeaderNote': customHeaderNote,
      if (customFooterNote != null) 'customFooterNote': customFooterNote,
      'compactLayout': compactLayout,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Placeholder schema migration hook for future schema versions.
  static Map<String, dynamic> _migrateToLatest(Map<String, dynamic> raw) {
    final version = (raw['schemaVersion'] as num?)?.toInt() ?? 1;
    if (version >= DocumentTemplate.currentSchemaVersion) {
      return raw;
    }
    final migrated = Map<String, dynamic>.from(raw);
    migrated['schemaVersion'] = DocumentTemplate.currentSchemaVersion;
    return migrated;
  }

  static List<T> _parseList<T>(
    dynamic raw,
    T? Function(Map<String, dynamic>) parser,
  ) {
    final result = <T>[];
    if (raw is List) {
      for (final entry in raw) {
        if (entry is Map) {
          final parsed = parser(Map<String, dynamic>.from(entry));
          if (parsed != null) {
            result.add(parsed);
          }
        }
      }
    }
    return result;
  }

  /// Built-in default templates seeded for every store.
  static List<DocumentTemplate> defaultSeeds({DateTime? now}) {
    final timestamp = now ?? DateTime(2026, 1, 1);
    return [
      defaultSalesThermal(now: timestamp),
      defaultSalesA4(now: timestamp),
      defaultPurchaseA4(now: timestamp),
    ];
  }

  static DocumentTemplate defaultSalesThermal({DateTime? now}) {
    return DocumentTypeRegistry.sanitizeTemplate(
      DocumentTemplate(
        id: defaultSalesThermalId,
        documentType: DocumentType.salesInvoice,
        name: '80mm Thermal Receipt / إيصال حراري 80مم',
        isDefault: true,
        isSystemTemplate: true,
        compactLayout: true,
        sections: const [
          DocumentSectionConfig(type: DocumentSectionType.header),
          DocumentSectionConfig(
            type: DocumentSectionType.businessAndPartyInfo,
          ),
          DocumentSectionConfig(type: DocumentSectionType.itemsTable),
          DocumentSectionConfig(type: DocumentSectionType.financialSummary),
          DocumentSectionConfig(type: DocumentSectionType.footer),
        ],
        headerElements: const [
          DocumentHeaderElementConfig(element: DocumentHeaderElement.storeLogo),
          DocumentHeaderElementConfig(element: DocumentHeaderElement.storeName),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.storeAddress,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.storeContact,
          ),
          DocumentHeaderElementConfig(element: DocumentHeaderElement.taxNumber),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.commercialRegistration,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.documentTitle,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.documentNumber,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.documentDate,
          ),
          DocumentHeaderElementConfig(element: DocumentHeaderElement.partyInfo),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.cashierOrOperator,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.headerNote,
          ),
        ],
        columns: const [
          DocumentColumnConfig(
            type: DocumentColumnType.rowIndex,
            visible: false,
            alignment: DocumentColumnAlignment.center,
            flex: 0.6,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.itemName,
            alignment: DocumentColumnAlignment.start,
            flex: 3.0,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.barcode,
            visible: false,
            alignment: DocumentColumnAlignment.center,
            flex: 1.5,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.quantity,
            alignment: DocumentColumnAlignment.center,
            flex: 0.9,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.unitPrice,
            alignment: DocumentColumnAlignment.end,
            flex: 1.3,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.lineTotal,
            alignment: DocumentColumnAlignment.end,
            flex: 1.5,
          ),
        ],
        productNameComposition: const ProductNameComposition(
          fields: [ProductNameField.productName],
          separator: ' - ',
        ),
        financialFields: const [
          DocumentFinancialFieldConfig(field: DocumentFinancialField.subtotal),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.discount),
          DocumentFinancialFieldConfig(
            field: DocumentFinancialField.taxableAmount,
            visible: false,
          ),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.taxRate),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.taxAmount),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.total),
          DocumentFinancialFieldConfig(
            field: DocumentFinancialField.amountReceived,
          ),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.changeDue),
          DocumentFinancialFieldConfig(
            field: DocumentFinancialField.paymentMethod,
          ),
        ],
        footerElements: const [
          DocumentFooterElementConfig(
            element: DocumentFooterElement.warrantyPolicy,
          ),
          DocumentFooterElementConfig(
            element: DocumentFooterElement.returnPolicy,
          ),
          DocumentFooterElementConfig(
            element: DocumentFooterElement.receiptFooterNote,
          ),
          DocumentFooterElementConfig(
            element: DocumentFooterElement.transactionNotes,
          ),
          DocumentFooterElementConfig(
            element: DocumentFooterElement.customFooterNote,
            visible: false,
          ),
        ],
        updatedAt: now ?? DateTime(2026, 1, 1),
      ),
    );
  }

  static DocumentTemplate defaultSalesA4({DateTime? now}) {
    return DocumentTypeRegistry.sanitizeTemplate(
      DocumentTemplate(
        id: defaultSalesA4Id,
        documentType: DocumentType.salesInvoice,
        name: 'A4 Sales Invoice / فاتورة مبيعات A4',
        isDefault: false,
        isSystemTemplate: true,
        compactLayout: false,
        sections: const [
          DocumentSectionConfig(type: DocumentSectionType.header),
          DocumentSectionConfig(
            type: DocumentSectionType.businessAndPartyInfo,
          ),
          DocumentSectionConfig(type: DocumentSectionType.itemsTable),
          DocumentSectionConfig(type: DocumentSectionType.financialSummary),
          DocumentSectionConfig(type: DocumentSectionType.footer),
        ],
        headerElements: const [
          DocumentHeaderElementConfig(element: DocumentHeaderElement.storeLogo),
          DocumentHeaderElementConfig(element: DocumentHeaderElement.storeName),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.storeAddress,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.storeContact,
          ),
          DocumentHeaderElementConfig(element: DocumentHeaderElement.taxNumber),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.commercialRegistration,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.documentTitle,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.documentNumber,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.documentDate,
          ),
          DocumentHeaderElementConfig(element: DocumentHeaderElement.partyInfo),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.cashierOrOperator,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.headerNote,
          ),
        ],
        columns: const [
          DocumentColumnConfig(
            type: DocumentColumnType.rowIndex,
            alignment: DocumentColumnAlignment.center,
            flex: 0.6,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.itemName,
            alignment: DocumentColumnAlignment.start,
            flex: 3.2,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.barcode,
            alignment: DocumentColumnAlignment.center,
            flex: 1.6,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.quantity,
            alignment: DocumentColumnAlignment.center,
            flex: 0.9,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.unitPrice,
            alignment: DocumentColumnAlignment.end,
            flex: 1.3,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.lineTotal,
            alignment: DocumentColumnAlignment.end,
            flex: 1.5,
          ),
        ],
        productNameComposition: const ProductNameComposition(
          fields: [
            ProductNameField.productName,
            ProductNameField.brand,
            ProductNameField.color,
          ],
          separator: ' - ',
        ),
        financialFields: const [
          DocumentFinancialFieldConfig(field: DocumentFinancialField.subtotal),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.discount),
          DocumentFinancialFieldConfig(
            field: DocumentFinancialField.taxableAmount,
          ),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.taxRate),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.taxAmount),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.total),
          DocumentFinancialFieldConfig(
            field: DocumentFinancialField.amountReceived,
          ),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.changeDue),
          DocumentFinancialFieldConfig(
            field: DocumentFinancialField.paymentMethod,
          ),
        ],
        footerElements: const [
          DocumentFooterElementConfig(
            element: DocumentFooterElement.warrantyPolicy,
          ),
          DocumentFooterElementConfig(
            element: DocumentFooterElement.returnPolicy,
          ),
          DocumentFooterElementConfig(
            element: DocumentFooterElement.receiptFooterNote,
          ),
          DocumentFooterElementConfig(
            element: DocumentFooterElement.transactionNotes,
          ),
          DocumentFooterElementConfig(
            element: DocumentFooterElement.customFooterNote,
            visible: false,
          ),
        ],
        updatedAt: now ?? DateTime(2026, 1, 1),
      ),
    );
  }

  static DocumentTemplate defaultPurchaseA4({DateTime? now}) {
    return DocumentTypeRegistry.sanitizeTemplate(
      DocumentTemplate(
        id: defaultPurchaseA4Id,
        documentType: DocumentType.purchaseInvoice,
        name: 'A4 Purchase Invoice / فاتورة شراء A4',
        isDefault: true,
        isSystemTemplate: true,
        compactLayout: false,
        sections: const [
          DocumentSectionConfig(type: DocumentSectionType.header),
          DocumentSectionConfig(
            type: DocumentSectionType.businessAndPartyInfo,
          ),
          DocumentSectionConfig(type: DocumentSectionType.itemsTable),
          DocumentSectionConfig(type: DocumentSectionType.financialSummary),
          DocumentSectionConfig(type: DocumentSectionType.footer),
        ],
        headerElements: const [
          DocumentHeaderElementConfig(element: DocumentHeaderElement.storeLogo),
          DocumentHeaderElementConfig(element: DocumentHeaderElement.storeName),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.storeAddress,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.storeContact,
          ),
          DocumentHeaderElementConfig(element: DocumentHeaderElement.taxNumber),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.commercialRegistration,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.documentTitle,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.documentNumber,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.documentDate,
          ),
          DocumentHeaderElementConfig(element: DocumentHeaderElement.partyInfo),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.warehouseInfo,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.cashierOrOperator,
          ),
          DocumentHeaderElementConfig(
            element: DocumentHeaderElement.headerNote,
            visible: false,
          ),
        ],
        columns: const [
          DocumentColumnConfig(
            type: DocumentColumnType.rowIndex,
            alignment: DocumentColumnAlignment.center,
            flex: 0.6,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.itemName,
            alignment: DocumentColumnAlignment.start,
            flex: 3.0,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.barcode,
            visible: false,
            alignment: DocumentColumnAlignment.center,
            flex: 1.5,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.unit,
            alignment: DocumentColumnAlignment.center,
            flex: 1.3,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.quantity,
            alignment: DocumentColumnAlignment.center,
            flex: 0.9,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.unitPrice,
            alignment: DocumentColumnAlignment.end,
            flex: 1.3,
          ),
          DocumentColumnConfig(
            type: DocumentColumnType.lineTotal,
            alignment: DocumentColumnAlignment.end,
            flex: 1.5,
          ),
        ],
        productNameComposition: const ProductNameComposition(
          fields: [
            ProductNameField.productName,
            ProductNameField.companyName,
          ],
          separator: ' - ',
        ),
        financialFields: const [
          DocumentFinancialFieldConfig(field: DocumentFinancialField.subtotal),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.discount),
          DocumentFinancialFieldConfig(
            field: DocumentFinancialField.taxableAmount,
          ),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.taxRate),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.taxAmount),
          DocumentFinancialFieldConfig(field: DocumentFinancialField.total),
          DocumentFinancialFieldConfig(
            field: DocumentFinancialField.paymentStatus,
          ),
        ],
        footerElements: const [
          DocumentFooterElementConfig(
            element: DocumentFooterElement.transactionNotes,
          ),
          DocumentFooterElementConfig(
            element: DocumentFooterElement.receiptFooterNote,
            visible: false,
          ),
          DocumentFooterElementConfig(
            element: DocumentFooterElement.customFooterNote,
            visible: false,
          ),
        ],
        updatedAt: now ?? DateTime(2026, 1, 1),
      ),
    );
  }
}
