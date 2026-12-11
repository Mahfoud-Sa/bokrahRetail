/// Supported and planned business document types in Bokrah Retail.
///
/// Only document types marked enabled in [DocumentTypeRegistry] are exposed
/// in the Document Designer UI.
enum DocumentType {
  salesInvoice('sales_invoice'),
  purchaseInvoice('purchase_invoice'),
  receiptVoucher('receipt_voucher'),
  paymentVoucher('payment_voucher'),
  salesReturn('sales_return'),
  purchaseReturn('purchase_return'),
  stockAdjustment('stock_adjustment'),
  warehouseTransfer('warehouse_transfer'),
  quotation('quotation'),
  barcodeLabel('barcode_label');

  final String key;
  const DocumentType(this.key);

  static DocumentType? tryFromKey(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return null;
    for (final type in DocumentType.values) {
      if (type.key == normalized || type.name.toLowerCase() == normalized) {
        return type;
      }
    }
    return null;
  }

  static DocumentType fromKey(
    String? raw, {
    DocumentType fallback = DocumentType.salesInvoice,
  }) {
    return tryFromKey(raw) ?? fallback;
  }
}
