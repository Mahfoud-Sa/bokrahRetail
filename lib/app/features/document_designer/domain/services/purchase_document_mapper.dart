import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printable_document.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_layout_helper.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';

/// Maps a persisted [PurchaseInvoiceEntity] and active [StoreEntity] into a
/// presentation-only [PrintableDocument].
class PurchaseDocumentMapper {
  const PurchaseDocumentMapper._();

  static PrintableDocument fromPurchase(
    PurchaseInvoiceEntity invoice, {
    StoreEntity? store,
  }) {
    final taxableAmount =
        ((invoice.subtotal - invoice.discount) * 100).roundToDouble() / 100;
    final lines = <PrintableDocumentLine>[];
    for (var i = 0; i < invoice.items.length; i++) {
      final line = invoice.items[i];
      final unitLabel = line.unitDisplayLabel.trim();
      lines.add(
        PrintableDocumentLine(
          index: i + 1,
          fallbackName: line.itemName,
          productSnapshot: line.productSnapshot,
          barcode: line.barcode,
          unitLabel: unitLabel.isEmpty ? null : unitLabel,
          quantity: line.quantity,
          unitPrice: line.unitCost,
          lineTotal: line.lineTotal,
        ),
      );
    }

    return PrintableDocument(
      documentType: DocumentType.purchaseInvoice,
      documentNumber: invoice.invoiceNumber,
      issuedAt: invoice.createdAt,
      currencyCode: invoice.currencyCode,
      storeNameAr: store?.nameAr ?? '',
      storeNameEn: store?.nameEn ?? '',
      storeLogo: store?.logo,
      storeAddress: DocumentLayoutHelper.formatStoreAddress(store),
      storePhone: DocumentLayoutHelper.formatStorePhone(store),
      storeEmail: _nonEmpty(store?.email),
      storeTaxNumber: _nonEmpty(store?.taxNumber),
      storeCommercialRegistration: _nonEmpty(store?.commercialRegistration),
      storeHeaderNote: _nonEmpty(store?.receiptHeaderNote),
      storeFooterNote: _nonEmpty(store?.receiptFooterNote),
      storeWarrantyPolicy: _nonEmpty(store?.warrantyPolicy),
      storeReturnPolicy: _nonEmpty(store?.returnPolicy),
      partyLabelAr: 'المورد',
      partyLabelEn: 'Supplier',
      partyName: _nonEmpty(invoice.supplierName),
      partyPhone: _nonEmpty(invoice.supplierPhone),
      externalReferenceNumber: _nonEmpty(invoice.supplierInvoiceNumber),
      warehouseName: _nonEmpty(invoice.warehouseName),
      operatorName: _nonEmpty(invoice.createdBy),
      lines: lines,
      subtotal: invoice.subtotal,
      discount: invoice.discount,
      taxableAmount: taxableAmount < 0 ? 0.0 : taxableAmount,
      taxRate: invoice.taxRate,
      taxAmount: invoice.taxAmount,
      total: invoice.total,
      paymentStatusKey: invoice.paymentStatus.value,
      notes: _nonEmpty(invoice.notes),
    );
  }

  static String? _nonEmpty(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
