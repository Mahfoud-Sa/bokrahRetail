import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/line_item_product_snapshot.dart';
import 'package:equatable/equatable.dart';

/// Presentation-only read model for a single line item inside a
/// [PrintableDocument].
class PrintableDocumentLine extends Equatable {
  final int index;
  final String fallbackName;
  final LineItemProductSnapshot? productSnapshot;
  final String? barcode;
  final String? unitLabel;
  final int quantity;
  final double unitPrice;
  final double lineTotal;

  const PrintableDocumentLine({
    required this.index,
    required this.fallbackName,
    this.productSnapshot,
    this.barcode,
    this.unitLabel,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  @override
  List<Object?> get props => [
    index,
    fallbackName,
    productSnapshot,
    barcode,
    unitLabel,
    quantity,
    unitPrice,
    lineTotal,
  ];
}

/// Presentation-only read model representing any supported business document.
///
/// Assembled from persisted transaction entities and the active [StoreEntity]
/// without performing or modifying accounting calculations.
class PrintableDocument extends Equatable {
  final DocumentType documentType;
  final String documentNumber;
  final DateTime issuedAt;
  final String currencyCode;

  // Store profile presentation data (sourced from StoreEntity)
  final String storeNameAr;
  final String storeNameEn;
  final String? storeLogo;
  final String? storeAddress;
  final String? storePhone;
  final String? storeEmail;
  final String? storeTaxNumber;
  final String? storeCommercialRegistration;
  final String? storeHeaderNote;
  final String? storeFooterNote;
  final String? storeWarrantyPolicy;
  final String? storeReturnPolicy;

  // Party & operational metadata
  final String? partyLabelAr;
  final String? partyLabelEn;
  final String? partyName;
  final String? partyPhone;
  final String? externalReferenceNumber;
  final String? warehouseName;
  final String? operatorName;

  // Line items
  final List<PrintableDocumentLine> lines;

  // Persisted financial summary fields (nullable when not supported by type)
  final double subtotal;
  final double discount;
  final double taxableAmount;
  final double taxRate;
  final double taxAmount;
  final double total;
  final double? amountReceived;
  final double? changeDue;
  final String? paymentMethodKey;
  final String? paymentStatusKey;
  final String? notes;

  const PrintableDocument({
    required this.documentType,
    required this.documentNumber,
    required this.issuedAt,
    required this.currencyCode,
    required this.storeNameAr,
    required this.storeNameEn,
    this.storeLogo,
    this.storeAddress,
    this.storePhone,
    this.storeEmail,
    this.storeTaxNumber,
    this.storeCommercialRegistration,
    this.storeHeaderNote,
    this.storeFooterNote,
    this.storeWarrantyPolicy,
    this.storeReturnPolicy,
    this.partyLabelAr,
    this.partyLabelEn,
    this.partyName,
    this.partyPhone,
    this.externalReferenceNumber,
    this.warehouseName,
    this.operatorName,
    required this.lines,
    required this.subtotal,
    required this.discount,
    required this.taxableAmount,
    required this.taxRate,
    required this.taxAmount,
    required this.total,
    this.amountReceived,
    this.changeDue,
    this.paymentMethodKey,
    this.paymentStatusKey,
    this.notes,
  });

  @override
  List<Object?> get props => [
    documentType,
    documentNumber,
    issuedAt,
    currencyCode,
    storeNameAr,
    storeNameEn,
    storeLogo,
    storeAddress,
    storePhone,
    storeEmail,
    storeTaxNumber,
    storeCommercialRegistration,
    storeHeaderNote,
    storeFooterNote,
    storeWarrantyPolicy,
    storeReturnPolicy,
    partyLabelAr,
    partyLabelEn,
    partyName,
    partyPhone,
    externalReferenceNumber,
    warehouseName,
    operatorName,
    lines,
    subtotal,
    discount,
    taxableAmount,
    taxRate,
    taxAmount,
    total,
    amountReceived,
    changeDue,
    paymentMethodKey,
    paymentStatusKey,
    notes,
  ];
}
