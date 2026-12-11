import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/product_name_composition.dart';

/// Bilingual UI label helpers for Document Designer enums.
class DocumentDesignerLabels {
  const DocumentDesignerLabels._();

  static String documentTypeLabel(DocumentType type, AppLocalizations l10n) {
    switch (type) {
      case DocumentType.salesInvoice:
        return l10n.docDesignerSalesInvoice;
      case DocumentType.purchaseInvoice:
        return l10n.docDesignerPurchaseInvoice;
      default:
        return type.key;
    }
  }

  static String sectionLabel(
    DocumentSectionType type, {
    required bool isArabic,
  }) {
    switch (type) {
      case DocumentSectionType.header:
        return isArabic ? 'ترويسة المستند' : 'Document Header';
      case DocumentSectionType.businessAndPartyInfo:
        return isArabic
            ? 'بيانات المستند والأطراف'
            : 'Document & Party Information';
      case DocumentSectionType.itemsTable:
        return isArabic ? 'جدول الأصناف' : 'Document Items Table';
      case DocumentSectionType.financialSummary:
        return isArabic ? 'الملخص المالي' : 'Financial Summary';
      case DocumentSectionType.footer:
        return isArabic ? 'تذييل المستند' : 'Document Footer';
    }
  }

  static String headerElementLabel(
    DocumentHeaderElement element, {
    required bool isArabic,
  }) {
    switch (element) {
      case DocumentHeaderElement.storeLogo:
        return isArabic ? 'شعار المتجر' : 'Store Logo';
      case DocumentHeaderElement.storeName:
        return isArabic ? 'اسم المتجر' : 'Store Name';
      case DocumentHeaderElement.storeAddress:
        return isArabic ? 'عنوان المتجر' : 'Store Address';
      case DocumentHeaderElement.storeContact:
        return isArabic ? 'بيانات التواصل (هاتف / بريد)' : 'Store Contact';
      case DocumentHeaderElement.taxNumber:
        return isArabic ? 'الرقم الضريبي' : 'Tax / VAT Number';
      case DocumentHeaderElement.commercialRegistration:
        return isArabic ? 'السجل التجاري' : 'Commercial Registration';
      case DocumentHeaderElement.documentTitle:
        return isArabic ? 'عنوان المستند' : 'Document Title';
      case DocumentHeaderElement.documentNumber:
        return isArabic ? 'رقم المستند' : 'Document Number';
      case DocumentHeaderElement.documentDate:
        return isArabic ? 'تاريخ ووقت المستند' : 'Document Date';
      case DocumentHeaderElement.partyInfo:
        return isArabic ? 'بيانات العميل / المورد' : 'Customer / Supplier Info';
      case DocumentHeaderElement.warehouseInfo:
        return isArabic ? 'المستودع' : 'Warehouse';
      case DocumentHeaderElement.cashierOrOperator:
        return isArabic ? 'المستخدم / أمين الصندوق' : 'Operator / Cashier';
      case DocumentHeaderElement.headerNote:
        return isArabic ? 'ملاحظة الترويسة' : 'Header Note';
    }
  }

  static String productFieldLabel(
    ProductNameField field, {
    required bool isArabic,
  }) {
    switch (field) {
      case ProductNameField.productName:
        return isArabic ? 'اسم الصنف' : 'Product Name';
      case ProductNameField.subname:
        return isArabic ? 'الاسم الفرعي' : 'Subname';
      case ProductNameField.popularName:
        return isArabic ? 'الاسم الشائع' : 'Popular Name';
      case ProductNameField.companyName:
        return isArabic ? 'الشركة المصنعة' : 'Company Name';
      case ProductNameField.brand:
        return isArabic ? 'العلامة التجارية' : 'Brand';
      case ProductNameField.shortDescription:
        return isArabic ? 'الوصف المختصر' : 'Short Description';
      case ProductNameField.fullDescription:
        return isArabic ? 'الوصف الكامل' : 'Full Description';
      case ProductNameField.manufactureYear:
        return isArabic ? 'سنة الصنع' : 'Manufacturing Year';
      case ProductNameField.color:
        return isArabic ? 'اللون' : 'Color';
      case ProductNameField.size:
        return isArabic ? 'الحجم / المقاس' : 'Size';
      case ProductNameField.barcode:
        return isArabic ? 'الباركود' : 'Barcode';
    }
  }

  static String columnLabel(
    DocumentColumnType type, {
    required bool isArabic,
  }) {
    switch (type) {
      case DocumentColumnType.rowIndex:
        return isArabic ? 'الرقم التسلسلي (#)' : 'Row Index (#)';
      case DocumentColumnType.itemName:
        return isArabic ? 'اسم الصنف' : 'Product Name';
      case DocumentColumnType.barcode:
        return isArabic ? 'الباركود' : 'Barcode';
      case DocumentColumnType.unit:
        return isArabic ? 'وحدة القياس' : 'Measurement Unit';
      case DocumentColumnType.quantity:
        return isArabic ? 'الكمية' : 'Quantity';
      case DocumentColumnType.unitPrice:
        return isArabic ? 'السعر / التكلفة' : 'Unit Price / Cost';
      case DocumentColumnType.lineTotal:
        return isArabic ? 'الإجمالي' : 'Line Total';
    }
  }

  static String financialFieldLabel(
    DocumentFinancialField field, {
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
        return isArabic ? 'نسبة الضريبة' : 'Tax Rate';
      case DocumentFinancialField.taxAmount:
        return isArabic ? 'قيمة الضريبة' : 'Tax Amount';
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

  static String footerElementLabel(
    DocumentFooterElement element, {
    required bool isArabic,
  }) {
    switch (element) {
      case DocumentFooterElement.receiptFooterNote:
        return isArabic ? 'ملاحظة تذييل المتجر' : 'Store Footer Note';
      case DocumentFooterElement.warrantyPolicy:
        return isArabic ? 'سياسة الضمان' : 'Warranty Policy';
      case DocumentFooterElement.returnPolicy:
        return isArabic ? 'سياسة الاسترجاع والاستبدال' : 'Return Policy';
      case DocumentFooterElement.transactionNotes:
        return isArabic ? 'ملاحظات المستند' : 'Transaction Notes';
      case DocumentFooterElement.customFooterNote:
        return isArabic ? 'ملاحظة مخصصة للقالب' : 'Template Custom Footer Note';
    }
  }

  static String paperSizeLabel(
    DocumentPaperSize size, {
    required bool isArabic,
  }) {
    switch (size) {
      case DocumentPaperSize.a4:
        return 'A4 (210 × 297 mm)';
      case DocumentPaperSize.a5:
        return 'A5 (148 × 210 mm)';
      case DocumentPaperSize.thermal80mm:
        return isArabic ? 'حراري 80 مم' : 'Thermal 80mm';
      case DocumentPaperSize.thermal58mm:
        return isArabic ? 'حراري 58 مم' : 'Thermal 58mm';
      case DocumentPaperSize.custom:
        return isArabic ? 'مخصص' : 'Custom';
    }
  }
}
