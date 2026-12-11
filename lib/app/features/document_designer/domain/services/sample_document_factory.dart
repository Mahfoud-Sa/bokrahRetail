import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/line_item_product_snapshot.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printable_document.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_layout_helper.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';

/// Produces representative [PrintableDocument] previews for the Document
/// Designer when no persisted transaction is selected, grounded in the active
/// [StoreEntity] profile.
class SampleDocumentFactory {
  const SampleDocumentFactory._();

  static PrintableDocument create({
    required DocumentType documentType,
    StoreEntity? store,
    bool isArabic = true,
  }) {
    final activeStore = store ?? StoreEntity.defaultStore();
    final taxRate = activeStore.isTaxEnabled ? activeStore.taxRate : 0.0;

    if (documentType == DocumentType.purchaseInvoice) {
      const subtotal = 4200.0;
      const discount = 200.0;
      const taxable = 4000.0;
      final taxAmount = ((taxable * (taxRate / 100.0)) * 100).roundToDouble() / 100;
      final total = ((taxable + taxAmount) * 100).roundToDouble() / 100;

      return PrintableDocument(
        documentType: DocumentType.purchaseInvoice,
        documentNumber: 'PUR-20261211-0001',
        issuedAt: DateTime(2026, 12, 11, 10, 30),
        currencyCode: activeStore.currencyCode,
        storeNameAr: activeStore.nameAr,
        storeNameEn: activeStore.nameEn,
        storeLogo: activeStore.logo,
        storeAddress: DocumentLayoutHelper.formatStoreAddress(activeStore),
        storePhone: DocumentLayoutHelper.formatStorePhone(activeStore),
        storeEmail: activeStore.email,
        storeTaxNumber: activeStore.taxNumber,
        storeCommercialRegistration: activeStore.commercialRegistration,
        storeHeaderNote: activeStore.receiptHeaderNote,
        storeFooterNote: activeStore.receiptFooterNote,
        storeWarrantyPolicy: activeStore.warrantyPolicy,
        storeReturnPolicy: activeStore.returnPolicy,
        partyLabelAr: 'المورد',
        partyLabelEn: 'Supplier',
        partyName: isArabic ? 'شركة التقنية الحديثة للتوزيع' : 'Modern Tech Distributors',
        partyPhone: '+966 50 123 4567',
        externalReferenceNumber: 'SUP-98412',
        warehouseName: isArabic ? 'المستودع الرئيسي' : 'Main Warehouse',
        operatorName: isArabic ? 'مدير النظام' : 'System Admin',
        lines: [
          PrintableDocumentLine(
            index: 1,
            fallbackName: isArabic ? 'شاحن سريع 65 واط' : '65W Fast Charger',
            productSnapshot: LineItemProductSnapshot(
              name: isArabic ? 'شاحن سريع 65 واط' : '65W Fast Charger',
              subname: 'GaN USB-C',
              popularName: isArabic ? 'شاحن جداري' : 'Wall Charger',
              company: 'Anker',
              brand: 'PowerPort',
              shortDescription: isArabic ? 'منفذين USB-C' : 'Dual USB-C',
              manufactureYear: 2026,
              color: isArabic ? 'أسود' : 'Black',
              size: 'Compact',
              barcode: '6281001234567',
            ),
            barcode: '6281001234567',
            unitLabel: isArabic ? 'كرتون (ctn)' : 'Carton (ctn)',
            quantity: 2,
            unitPrice: 1200.0,
            lineTotal: 2400.0,
          ),
          PrintableDocumentLine(
            index: 2,
            fallbackName: isArabic ? 'سماعة لاسلكية برو' : 'Wireless Earbuds Pro',
            productSnapshot: LineItemProductSnapshot(
              name: isArabic ? 'سماعة لاسلكية برو' : 'Wireless Earbuds Pro',
              subname: 'ANC Edition',
              popularName: isArabic ? 'سماعة بلوتوث' : 'BT Earbuds',
              company: 'Samsung',
              brand: 'Galaxy Buds',
              shortDescription: isArabic ? 'عزل ضوضاء نشط' : 'Active Noise Cancelling',
              manufactureYear: 2025,
              color: isArabic ? 'أبيض' : 'White',
              barcode: '6281007654321',
            ),
            barcode: '6281007654321',
            unitLabel: isArabic ? 'قطعة (pcs)' : 'Piece (pcs)',
            quantity: 6,
            unitPrice: 300.0,
            lineTotal: 1800.0,
          ),
        ],
        subtotal: subtotal,
        discount: discount,
        taxableAmount: taxable,
        taxRate: taxRate,
        taxAmount: taxAmount,
        total: total,
        paymentStatusKey: 'paid',
        notes: isArabic
            ? 'تم الاستلام والفحص بالمستودع الرئيسي'
            : 'Received and inspected at Main Warehouse',
      );
    }

    // Default: Sales Invoice / Retail Tax Receipt
    const subtotal = 850.0;
    const discount = 50.0;
    const taxable = 800.0;
    final taxAmount = ((taxable * (taxRate / 100.0)) * 100).roundToDouble() / 100;
    final total = ((taxable + taxAmount) * 100).roundToDouble() / 100;
    final amountReceived = total + 80.0;

    return PrintableDocument(
      documentType: DocumentType.salesInvoice,
      documentNumber: 'INV-20261211-0001',
      issuedAt: DateTime(2026, 12, 11, 14, 15),
      currencyCode: activeStore.currencyCode,
      storeNameAr: activeStore.nameAr,
      storeNameEn: activeStore.nameEn,
      storeLogo: activeStore.logo,
      storeAddress: DocumentLayoutHelper.formatStoreAddress(activeStore),
      storePhone: DocumentLayoutHelper.formatStorePhone(activeStore),
      storeEmail: activeStore.email,
      storeTaxNumber: activeStore.taxNumber,
      storeCommercialRegistration: activeStore.commercialRegistration,
      storeHeaderNote: activeStore.receiptHeaderNote,
      storeFooterNote: activeStore.receiptFooterNote,
      storeWarrantyPolicy: activeStore.warrantyPolicy,
      storeReturnPolicy: activeStore.returnPolicy,
      partyLabelAr: 'العميل',
      partyLabelEn: 'Customer',
      partyName: isArabic ? 'أحمد السالم' : 'Ahmed Al-Salem',
      operatorName: isArabic ? 'أمين الصندوق' : 'Cashier',
      lines: [
        PrintableDocumentLine(
          index: 1,
          fallbackName: isArabic ? 'سماعة لاسلكية برو' : 'Wireless Earbuds Pro',
          productSnapshot: LineItemProductSnapshot(
            name: isArabic ? 'سماعة لاسلكية برو' : 'Wireless Earbuds Pro',
            subname: 'ANC Edition',
            popularName: isArabic ? 'سماعة بلوتوث' : 'BT Earbuds',
            company: 'Samsung',
            brand: 'Galaxy Buds',
            shortDescription: isArabic ? 'عزل ضوضاء نشط' : 'Active Noise Cancelling',
            manufactureYear: 2025,
            color: isArabic ? 'أبيض' : 'White',
            barcode: '6281007654321',
          ),
          barcode: '6281007654321',
          quantity: 1,
          unitPrice: 550.0,
          lineTotal: 550.0,
        ),
        PrintableDocumentLine(
          index: 2,
          fallbackName: isArabic ? 'شاحن سريع 65 واط' : '65W Fast Charger',
          productSnapshot: LineItemProductSnapshot(
            name: isArabic ? 'شاحن سريع 65 واط' : '65W Fast Charger',
            subname: 'GaN USB-C',
            popularName: isArabic ? 'شاحن جداري' : 'Wall Charger',
            company: 'Anker',
            brand: 'PowerPort',
            shortDescription: isArabic ? 'منفذين USB-C' : 'Dual USB-C',
            manufactureYear: 2026,
            color: isArabic ? 'أسود' : 'Black',
            size: 'Compact',
            barcode: '6281001234567',
          ),
          barcode: '6281001234567',
          quantity: 2,
          unitPrice: 150.0,
          lineTotal: 300.0,
        ),
      ],
      subtotal: subtotal,
      discount: discount,
      taxableAmount: taxable,
      taxRate: taxRate,
      taxAmount: taxAmount,
      total: total,
      amountReceived: amountReceived,
      changeDue: 80.0,
      paymentMethodKey: 'cash',
      notes: isArabic ? 'شكراً لتسوقكم معنا' : 'Thank you for shopping with us',
    );
  }
}
