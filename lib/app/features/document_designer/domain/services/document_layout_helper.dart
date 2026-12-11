import 'dart:convert';
import 'dart:typed_data';

import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printable_document.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/product_name_composer.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';

/// Shared presentation helper used by both `DocumentPreviewWidget` and
/// `PdfDocumentRenderer` so on-screen preview and PDF/printed output follow
/// identical formatting and labeling rules.
class DocumentLayoutHelper {
  const DocumentLayoutHelper._();

  static String resolveDocumentTitle(
    DocumentTemplate template,
    DocumentType type, {
    required bool isArabic,
  }) {
    final custom = isArabic
        ? template.customDocumentTitleAr?.trim()
        : template.customDocumentTitleEn?.trim();
    if (custom != null && custom.isNotEmpty) return custom;

    switch (type) {
      case DocumentType.salesInvoice:
        return isArabic ? 'فاتورة ضريبية مبسطة' : 'Simplified Tax Receipt';
      case DocumentType.purchaseInvoice:
        return isArabic ? 'فاتورة شراء' : 'Purchase Invoice';
      case DocumentType.receiptVoucher:
        return isArabic ? 'سند قبض' : 'Receipt Voucher';
      case DocumentType.paymentVoucher:
        return isArabic ? 'سند صرف' : 'Payment Voucher';
      case DocumentType.salesReturn:
        return isArabic ? 'مرتجع مبيعات' : 'Sales Return';
      case DocumentType.purchaseReturn:
        return isArabic ? 'مرتجع مشتريات' : 'Purchase Return';
      case DocumentType.stockAdjustment:
        return isArabic ? 'تسوية جردية' : 'Stock Adjustment';
      case DocumentType.warehouseTransfer:
        return isArabic ? 'تحويل بين المستودعات' : 'Warehouse Transfer';
      case DocumentType.quotation:
        return isArabic ? 'عرض سعر' : 'Quotation';
      case DocumentType.barcodeLabel:
        return isArabic ? 'ملصق باركود' : 'Barcode Label';
    }
  }

  static String resolveColumnLabel(
    DocumentColumnConfig column, {
    required DocumentType documentType,
    required bool isArabic,
  }) {
    final custom = isArabic
        ? column.customLabelAr?.trim()
        : column.customLabelEn?.trim();
    if (custom != null && custom.isNotEmpty) return custom;

    switch (column.type) {
      case DocumentColumnType.rowIndex:
        return '#';
      case DocumentColumnType.itemName:
        return isArabic ? 'الصنف' : 'Item';
      case DocumentColumnType.barcode:
        return isArabic ? 'الباركود' : 'Barcode';
      case DocumentColumnType.unit:
        return isArabic ? 'الوحدة' : 'Unit';
      case DocumentColumnType.quantity:
        return isArabic ? 'الكمية' : 'Qty';
      case DocumentColumnType.unitPrice:
        if (documentType == DocumentType.purchaseInvoice) {
          return isArabic ? 'التكلفة' : 'Cost';
        }
        return isArabic ? 'السعر' : 'Price';
      case DocumentColumnType.lineTotal:
        return isArabic ? 'الإجمالي' : 'Total';
    }
  }

  static String resolveCellValue({
    required DocumentColumnType columnType,
    required PrintableDocumentLine line,
    required DocumentTemplate template,
  }) {
    switch (columnType) {
      case DocumentColumnType.rowIndex:
        return '${line.index}';
      case DocumentColumnType.itemName:
        return ProductNameComposer.compose(
          composition: template.productNameComposition,
          fallbackName: line.fallbackName,
          snapshot: line.productSnapshot,
          fallbackBarcode: line.barcode,
        );
      case DocumentColumnType.barcode:
        return line.barcode?.trim().isNotEmpty == true
            ? line.barcode!.trim()
            : '—';
      case DocumentColumnType.unit:
        return line.unitLabel?.trim().isNotEmpty == true
            ? line.unitLabel!.trim()
            : '—';
      case DocumentColumnType.quantity:
        return '${line.quantity}';
      case DocumentColumnType.unitPrice:
        return formatMoney(line.unitPrice);
      case DocumentColumnType.lineTotal:
        return formatMoney(line.lineTotal);
    }
  }

  static String resolveFinancialLabel(
    DocumentFinancialField field, {
    required PrintableDocument document,
    required bool isArabic,
  }) {
    switch (field) {
      case DocumentFinancialField.subtotal:
        return isArabic ? 'المجموع الفرعي' : 'Subtotal';
      case DocumentFinancialField.discount:
        return isArabic ? 'الخصم' : 'Discount';
      case DocumentFinancialField.taxableAmount:
        return isArabic ? 'المبلغ الخاضع للضريبة' : 'Taxable Amount';
      case DocumentFinancialField.taxRate:
        return isArabic ? 'نسبة الضريبة' : 'VAT Rate';
      case DocumentFinancialField.taxAmount:
        return isArabic
            ? 'ضريبة القيمة المضافة (${document.taxRate.toStringAsFixed(0)}%)'
            : 'VAT (${document.taxRate.toStringAsFixed(0)}%)';
      case DocumentFinancialField.total:
        return isArabic ? 'الإجمالي النهائي' : 'Grand Total';
      case DocumentFinancialField.amountReceived:
        return isArabic ? 'المبلغ المستلم' : 'Amount Received';
      case DocumentFinancialField.changeDue:
        return isArabic ? 'المتبقي للعميل' : 'Change Due';
      case DocumentFinancialField.paymentMethod:
        return isArabic ? 'طريقة الدفع' : 'Payment Method';
      case DocumentFinancialField.paymentStatus:
        return isArabic ? 'حالة الدفع' : 'Payment Status';
    }
  }

  static String? resolveFinancialValue(
    DocumentFinancialField field, {
    required PrintableDocument document,
    required bool isArabic,
  }) {
    final currency = document.currencyCode;
    switch (field) {
      case DocumentFinancialField.subtotal:
        return '${formatMoney(document.subtotal)} $currency';
      case DocumentFinancialField.discount:
        if (document.discount <= 0) return null;
        return '-${formatMoney(document.discount)} $currency';
      case DocumentFinancialField.taxableAmount:
        return '${formatMoney(document.taxableAmount)} $currency';
      case DocumentFinancialField.taxRate:
        if (document.taxRate <= 0) return null;
        return '${document.taxRate.toStringAsFixed(1)}%';
      case DocumentFinancialField.taxAmount:
        if (document.taxAmount <= 0 && document.taxRate <= 0) return null;
        return '${formatMoney(document.taxAmount)} $currency';
      case DocumentFinancialField.total:
        return '${formatMoney(document.total)} $currency';
      case DocumentFinancialField.amountReceived:
        if (document.amountReceived == null) return null;
        return '${formatMoney(document.amountReceived!)} $currency';
      case DocumentFinancialField.changeDue:
        if (document.changeDue == null) return null;
        return '${formatMoney(document.changeDue!)} $currency';
      case DocumentFinancialField.paymentMethod:
        final key = document.paymentMethodKey;
        if (key == null || key.isEmpty) return null;
        if (key == 'cash') return isArabic ? 'نقداً' : 'Cash';
        return key;
      case DocumentFinancialField.paymentStatus:
        final key = document.paymentStatusKey;
        if (key == null || key.isEmpty) return null;
        switch (key) {
          case 'paid':
            return isArabic ? 'مدفوعة' : 'Paid';
          case 'unpaid':
            return isArabic ? 'غير مدفوعة' : 'Unpaid';
          case 'partial':
            return isArabic ? 'مدفوعة جزئياً' : 'Partial';
          default:
            return key;
        }
    }
  }

  static String formatMoney(double value) => value.toStringAsFixed(2);

  static String formatTimestamp(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  static int resolveStoreId(StoreEntity? store) {
    if (store == null) return 0;
    return int.tryParse(store.id.trim()) ?? 0;
  }

  static String? formatStoreAddress(StoreEntity? store) {
    if (store == null) return null;
    final parts = [
      store.shortAddress.trim(),
      store.street.trim(),
      store.district.trim(),
      store.city.trim(),
      store.country.trim(),
    ].where((p) => p.isNotEmpty).toList(growable: false);
    return parts.isEmpty ? null : parts.join(', ');
  }

  static String? formatStorePhone(StoreEntity? store) {
    if (store == null) return null;
    if (store.phoneNumber.trim().isNotEmpty) return store.phoneNumber.trim();
    if (store.mobileNumber.trim().isNotEmpty) return store.mobileNumber.trim();
    return null;
  }

  /// Decodes a base64 data URI logo string into raw image bytes if present.
  static Uint8List? tryDecodeBase64Logo(String? rawLogo) {
    if (rawLogo == null) return null;
    final trimmed = rawLogo.trim();
    if (trimmed.isEmpty) return null;
    try {
      if (trimmed.startsWith('data:image')) {
        final commaIndex = trimmed.indexOf(',');
        if (commaIndex > 0 && commaIndex < trimmed.length - 1) {
          return base64Decode(trimmed.substring(commaIndex + 1));
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}
