import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printable_document.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_layout_helper.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';

/// Maps a persisted [SaleEntity] and active [StoreEntity] into a
/// presentation-only [PrintableDocument].
class SaleDocumentMapper {
  const SaleDocumentMapper._();

  static PrintableDocument fromSale(SaleEntity sale, {StoreEntity? store}) {
    final taxableAmount =
        ((sale.subtotal - sale.discount) * 100).roundToDouble() / 100;
    final lines = <PrintableDocumentLine>[];
    for (var i = 0; i < sale.items.length; i++) {
      final line = sale.items[i];
      lines.add(
        PrintableDocumentLine(
          index: i + 1,
          fallbackName: line.itemName,
          productSnapshot: line.productSnapshot,
          barcode: line.barcode,
          quantity: line.quantity,
          unitPrice: line.unitPrice,
          lineTotal: line.lineTotal,
        ),
      );
    }

    return PrintableDocument(
      documentType: DocumentType.salesInvoice,
      documentNumber: sale.receiptNumber,
      issuedAt: sale.createdAt,
      currencyCode: sale.currencyCode,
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
      partyLabelAr: 'العميل',
      partyLabelEn: 'Customer',
      partyName: _nonEmpty(sale.customerName),
      operatorName: _nonEmpty(sale.cashierName),
      lines: lines,
      subtotal: sale.subtotal,
      discount: sale.discount,
      taxableAmount: taxableAmount < 0 ? 0.0 : taxableAmount,
      taxRate: sale.taxRate,
      taxAmount: sale.taxAmount,
      total: sale.total,
      amountReceived: sale.amountReceived,
      changeDue: sale.changeDue,
      paymentMethodKey: sale.paymentMethod.value,
      notes: _nonEmpty(sale.notes),
    );
  }

  static String? _nonEmpty(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
