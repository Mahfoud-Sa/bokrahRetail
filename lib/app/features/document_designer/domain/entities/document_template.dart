import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/product_name_composition.dart';
import 'package:equatable/equatable.dart';

/// Top-level reorderable sections inside a document template.
enum DocumentSectionType {
  header('header'),
  businessAndPartyInfo('business_and_party_info'),
  itemsTable('items_table'),
  financialSummary('financial_summary'),
  footer('footer');

  final String key;
  const DocumentSectionType(this.key);

  static DocumentSectionType? tryFromKey(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return null;
    for (final value in DocumentSectionType.values) {
      if (value.key == normalized || value.name.toLowerCase() == normalized) {
        return value;
      }
    }
    return null;
  }
}

/// Configurable elements inside the Document Header & Party sections.
enum DocumentHeaderElement {
  storeLogo('store_logo'),
  storeName('store_name'),
  storeAddress('store_address'),
  storeContact('store_contact'),
  taxNumber('tax_number'),
  commercialRegistration('commercial_registration'),
  documentTitle('document_title'),
  documentNumber('document_number'),
  documentDate('document_date'),
  partyInfo('party_info'),
  warehouseInfo('warehouse_info'),
  cashierOrOperator('cashier_or_operator'),
  headerNote('header_note');

  final String key;
  const DocumentHeaderElement(this.key);

  static DocumentHeaderElement? tryFromKey(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return null;
    for (final value in DocumentHeaderElement.values) {
      if (value.key == normalized || value.name.toLowerCase() == normalized) {
        return value;
      }
    }
    return null;
  }
}

/// Supported columns in the Document Items table.
/// Availability is filtered per [DocumentType] by [DocumentTypeRegistry].
enum DocumentColumnType {
  rowIndex('row_index'),
  itemName('item_name'),
  barcode('barcode'),
  unit('unit'),
  quantity('quantity'),
  unitPrice('unit_price'),
  lineTotal('line_total');

  final String key;
  const DocumentColumnType(this.key);

  static DocumentColumnType? tryFromKey(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return null;
    for (final value in DocumentColumnType.values) {
      if (value.key == normalized || value.name.toLowerCase() == normalized) {
        return value;
      }
    }
    return null;
  }
}

/// Logical alignment for table columns (RTL/LTR aware).
enum DocumentColumnAlignment {
  start('start'),
  center('center'),
  end('end');

  final String key;
  const DocumentColumnAlignment(this.key);

  static DocumentColumnAlignment fromKey(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final value in DocumentColumnAlignment.values) {
      if (value.key == normalized || value.name.toLowerCase() == normalized) {
        return value;
      }
    }
    return DocumentColumnAlignment.start;
  }
}

/// Financial summary rows whose visibility and order can be configured.
/// Availability is filtered per [DocumentType] by [DocumentTypeRegistry].
enum DocumentFinancialField {
  subtotal('subtotal'),
  discount('discount'),
  taxableAmount('taxable_amount'),
  taxRate('tax_rate'),
  taxAmount('tax_amount'),
  total('total'),
  amountReceived('amount_received'),
  changeDue('change_due'),
  paymentMethod('payment_method'),
  paymentStatus('payment_status');

  final String key;
  const DocumentFinancialField(this.key);

  static DocumentFinancialField? tryFromKey(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return null;
    for (final value in DocumentFinancialField.values) {
      if (value.key == normalized || value.name.toLowerCase() == normalized) {
        return value;
      }
    }
    return null;
  }
}

/// Configurable elements inside the Document Footer section.
enum DocumentFooterElement {
  receiptFooterNote('receipt_footer_note'),
  warrantyPolicy('warranty_policy'),
  returnPolicy('return_policy'),
  transactionNotes('transaction_notes'),
  customFooterNote('custom_footer_note');

  final String key;
  const DocumentFooterElement(this.key);

  static DocumentFooterElement? tryFromKey(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return null;
    for (final value in DocumentFooterElement.values) {
      if (value.key == normalized || value.name.toLowerCase() == normalized) {
        return value;
      }
    }
    return null;
  }
}

/// Configuration for a single top-level section in a [DocumentTemplate].
class DocumentSectionConfig extends Equatable {
  final DocumentSectionType type;
  final bool visible;

  const DocumentSectionConfig({required this.type, this.visible = true});

  DocumentSectionConfig copyWith({bool? visible}) {
    return DocumentSectionConfig(type: type, visible: visible ?? this.visible);
  }

  Map<String, dynamic> toMap() => {'type': type.key, 'visible': visible};

  static DocumentSectionConfig? tryFromMap(Map<String, dynamic> map) {
    final type = DocumentSectionType.tryFromKey(map['type']?.toString());
    if (type == null) return null;
    return DocumentSectionConfig(
      type: type,
      visible: map['visible'] is bool ? map['visible'] as bool : true,
    );
  }

  @override
  List<Object?> get props => [type, visible];
}

/// Configuration for a single header/party element.
class DocumentHeaderElementConfig extends Equatable {
  final DocumentHeaderElement element;
  final bool visible;

  const DocumentHeaderElementConfig({
    required this.element,
    this.visible = true,
  });

  DocumentHeaderElementConfig copyWith({bool? visible}) {
    return DocumentHeaderElementConfig(
      element: element,
      visible: visible ?? this.visible,
    );
  }

  Map<String, dynamic> toMap() => {'element': element.key, 'visible': visible};

  static DocumentHeaderElementConfig? tryFromMap(Map<String, dynamic> map) {
    final element = DocumentHeaderElement.tryFromKey(
      map['element']?.toString(),
    );
    if (element == null) return null;
    return DocumentHeaderElementConfig(
      element: element,
      visible: map['visible'] is bool ? map['visible'] as bool : true,
    );
  }

  @override
  List<Object?> get props => [element, visible];
}

/// Configuration for a single column in the Document Items table.
class DocumentColumnConfig extends Equatable {
  final DocumentColumnType type;
  final bool visible;
  final DocumentColumnAlignment alignment;
  final String? customLabelAr;
  final String? customLabelEn;
  final double flex;

  const DocumentColumnConfig({
    required this.type,
    this.visible = true,
    this.alignment = DocumentColumnAlignment.start,
    this.customLabelAr,
    this.customLabelEn,
    this.flex = 1.0,
  });

  DocumentColumnConfig copyWith({
    bool? visible,
    DocumentColumnAlignment? alignment,
    String? customLabelAr,
    bool clearCustomLabelAr = false,
    String? customLabelEn,
    bool clearCustomLabelEn = false,
    double? flex,
  }) {
    return DocumentColumnConfig(
      type: type,
      visible: visible ?? this.visible,
      alignment: alignment ?? this.alignment,
      customLabelAr: clearCustomLabelAr
          ? null
          : (customLabelAr ?? this.customLabelAr),
      customLabelEn: clearCustomLabelEn
          ? null
          : (customLabelEn ?? this.customLabelEn),
      flex: flex ?? this.flex,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type.key,
      'visible': visible,
      'alignment': alignment.key,
      if (customLabelAr != null) 'customLabelAr': customLabelAr,
      if (customLabelEn != null) 'customLabelEn': customLabelEn,
      'flex': flex,
    };
  }

  static DocumentColumnConfig? tryFromMap(Map<String, dynamic> map) {
    final type = DocumentColumnType.tryFromKey(map['type']?.toString());
    if (type == null) return null;
    return DocumentColumnConfig(
      type: type,
      visible: map['visible'] is bool ? map['visible'] as bool : true,
      alignment: DocumentColumnAlignment.fromKey(map['alignment']?.toString()),
      customLabelAr: map['customLabelAr']?.toString(),
      customLabelEn: map['customLabelEn']?.toString(),
      flex: (map['flex'] as num?)?.toDouble() ?? 1.0,
    );
  }

  @override
  List<Object?> get props => [
    type,
    visible,
    alignment,
    customLabelAr,
    customLabelEn,
    flex,
  ];
}

/// Configuration for a single Financial Summary row.
class DocumentFinancialFieldConfig extends Equatable {
  final DocumentFinancialField field;
  final bool visible;

  const DocumentFinancialFieldConfig({
    required this.field,
    this.visible = true,
  });

  DocumentFinancialFieldConfig copyWith({bool? visible}) {
    return DocumentFinancialFieldConfig(
      field: field,
      visible: visible ?? this.visible,
    );
  }

  Map<String, dynamic> toMap() => {'field': field.key, 'visible': visible};

  static DocumentFinancialFieldConfig? tryFromMap(Map<String, dynamic> map) {
    final field = DocumentFinancialField.tryFromKey(map['field']?.toString());
    if (field == null) return null;
    return DocumentFinancialFieldConfig(
      field: field,
      visible: map['visible'] is bool ? map['visible'] as bool : true,
    );
  }

  @override
  List<Object?> get props => [field, visible];
}

/// Configuration for a single Document Footer element.
class DocumentFooterElementConfig extends Equatable {
  final DocumentFooterElement element;
  final bool visible;

  const DocumentFooterElementConfig({
    required this.element,
    this.visible = true,
  });

  DocumentFooterElementConfig copyWith({bool? visible}) {
    return DocumentFooterElementConfig(
      element: element,
      visible: visible ?? this.visible,
    );
  }

  Map<String, dynamic> toMap() => {'element': element.key, 'visible': visible};

  static DocumentFooterElementConfig? tryFromMap(Map<String, dynamic> map) {
    final element = DocumentFooterElement.tryFromKey(
      map['element']?.toString(),
    );
    if (element == null) return null;
    return DocumentFooterElementConfig(
      element: element,
      visible: map['visible'] is bool ? map['visible'] as bool : true,
    );
  }

  @override
  List<Object?> get props => [element, visible];
}

/// Versioned, store-scoped visual presentation template for a business document.
///
/// Strictly controls layout and presentation without altering transaction
/// calculations or persisted financial records.
class DocumentTemplate extends Equatable {
  static const int currentSchemaVersion = 1;

  final String id;
  final int schemaVersion;
  final DocumentType documentType;
  final String name;
  final bool isDefault;
  final bool isSystemTemplate;
  final List<DocumentSectionConfig> sections;
  final List<DocumentHeaderElementConfig> headerElements;
  final List<DocumentColumnConfig> columns;
  final ProductNameComposition productNameComposition;
  final List<DocumentFinancialFieldConfig> financialFields;
  final List<DocumentFooterElementConfig> footerElements;
  final String? customDocumentTitleAr;
  final String? customDocumentTitleEn;
  final String? customHeaderNote;
  final String? customFooterNote;
  final bool compactLayout;
  final DateTime updatedAt;

  const DocumentTemplate({
    required this.id,
    this.schemaVersion = currentSchemaVersion,
    required this.documentType,
    required this.name,
    this.isDefault = false,
    this.isSystemTemplate = false,
    required this.sections,
    required this.headerElements,
    required this.columns,
    this.productNameComposition = const ProductNameComposition(),
    required this.financialFields,
    required this.footerElements,
    this.customDocumentTitleAr,
    this.customDocumentTitleEn,
    this.customHeaderNote,
    this.customFooterNote,
    this.compactLayout = false,
    required this.updatedAt,
  });

  DocumentTemplate copyWith({
    String? id,
    int? schemaVersion,
    DocumentType? documentType,
    String? name,
    bool? isDefault,
    bool? isSystemTemplate,
    List<DocumentSectionConfig>? sections,
    List<DocumentHeaderElementConfig>? headerElements,
    List<DocumentColumnConfig>? columns,
    ProductNameComposition? productNameComposition,
    List<DocumentFinancialFieldConfig>? financialFields,
    List<DocumentFooterElementConfig>? footerElements,
    String? customDocumentTitleAr,
    bool clearCustomDocumentTitleAr = false,
    String? customDocumentTitleEn,
    bool clearCustomDocumentTitleEn = false,
    String? customHeaderNote,
    bool clearCustomHeaderNote = false,
    String? customFooterNote,
    bool clearCustomFooterNote = false,
    bool? compactLayout,
    DateTime? updatedAt,
  }) {
    return DocumentTemplate(
      id: id ?? this.id,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      documentType: documentType ?? this.documentType,
      name: name ?? this.name,
      isDefault: isDefault ?? this.isDefault,
      isSystemTemplate: isSystemTemplate ?? this.isSystemTemplate,
      sections: sections ?? this.sections,
      headerElements: headerElements ?? this.headerElements,
      columns: columns ?? this.columns,
      productNameComposition:
          productNameComposition ?? this.productNameComposition,
      financialFields: financialFields ?? this.financialFields,
      footerElements: footerElements ?? this.footerElements,
      customDocumentTitleAr: clearCustomDocumentTitleAr
          ? null
          : (customDocumentTitleAr ?? this.customDocumentTitleAr),
      customDocumentTitleEn: clearCustomDocumentTitleEn
          ? null
          : (customDocumentTitleEn ?? this.customDocumentTitleEn),
      customHeaderNote: clearCustomHeaderNote
          ? null
          : (customHeaderNote ?? this.customHeaderNote),
      customFooterNote: clearCustomFooterNote
          ? null
          : (customFooterNote ?? this.customFooterNote),
      compactLayout: compactLayout ?? this.compactLayout,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    schemaVersion,
    documentType,
    name,
    isDefault,
    isSystemTemplate,
    sections,
    headerElements,
    columns,
    productNameComposition,
    financialFields,
    footerElements,
    customDocumentTitleAr,
    customDocumentTitleEn,
    customHeaderNote,
    customFooterNote,
    compactLayout,
    updatedAt,
  ];
}
