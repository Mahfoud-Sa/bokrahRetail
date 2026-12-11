import 'package:bokrah_retailer/app/features/document_designer/data/datasources/document_template_local_datasource.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/datasources/workstation_printer_local_datasource.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/models/document_template_model.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/models/printer_configuration_model.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/repositories/document_template_repository_impl.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/repositories/workstation_printer_repository_impl.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/services/pdf_document_renderer.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/line_item_product_snapshot.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/product_name_composition.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_resolution_service.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_type_registry.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/product_name_composer.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/sample_document_factory.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/data/models/purchase_invoice_model.dart';
import 'package:bokrah_retailer/app/features/sales/data/models/sale_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('DocumentTypeRegistry', () {
    test('exposes only implemented sales and purchase document types', () {
      expect(
        DocumentTypeRegistry.enabledTypes,
        equals([DocumentType.salesInvoice, DocumentType.purchaseInvoice]),
      );
      expect(DocumentTypeRegistry.isEnabled(DocumentType.receiptVoucher), isFalse);
      expect(DocumentTypeRegistry.isEnabled(DocumentType.paymentVoucher), isFalse);
      expect(DocumentTypeRegistry.isEnabled(DocumentType.barcodeLabel), isFalse);
    });

    test('distinguishes sales vs purchase supported columns and financials', () {
      final sales = DocumentTypeRegistry.descriptorFor(DocumentType.salesInvoice);
      final purchase = DocumentTypeRegistry.descriptorFor(
        DocumentType.purchaseInvoice,
      );

      expect(sales.supportedColumns, isNot(contains(DocumentColumnType.unit)));
      expect(purchase.supportedColumns, contains(DocumentColumnType.unit));

      expect(
        sales.supportedFinancialFields,
        containsAll([
          DocumentFinancialField.amountReceived,
          DocumentFinancialField.changeDue,
          DocumentFinancialField.paymentMethod,
        ]),
      );
      expect(
        sales.supportedFinancialFields,
        isNot(contains(DocumentFinancialField.paymentStatus)),
      );

      expect(
        purchase.supportedFinancialFields,
        contains(DocumentFinancialField.paymentStatus),
      );
      expect(
        purchase.supportedFinancialFields,
        isNot(contains(DocumentFinancialField.amountReceived)),
      );
    });

    test('sanitizeTemplate removes unsupported columns from sales templates', () {
      final dirty = DocumentTemplateModel.defaultSalesA4().copyWith(
        columns: const [
          DocumentColumnConfig(type: DocumentColumnType.itemName),
          DocumentColumnConfig(type: DocumentColumnType.unit),
          DocumentColumnConfig(type: DocumentColumnType.quantity),
        ],
      );

      final cleaned = DocumentTypeRegistry.sanitizeTemplate(dirty);
      expect(
        cleaned.columns.map((c) => c.type),
        isNot(contains(DocumentColumnType.unit)),
      );
    });
  });

  group('ProductNameComposer & Historical Snapshots', () {
    final item = ItemEntity(
      id: 10,
      name: 'Fast Charger 65W',
      popularNames: const ['Wall Charger'],
      company: 'Anker',
      brand: 'PowerPort',
      shortDescription: 'Dual USB-C',
      manufactureYear: 2026,
      colors: const ['Black'],
      barcodes: const ['6281001234567'],
      createdAt: DateTime(2026, 1, 1),
    );

    test('composes product name according to selected fields and order', () {
      final snapshot = LineItemProductSnapshot.fromItem(item);

      final composedA = ProductNameComposer.compose(
        composition: const ProductNameComposition(
          fields: [
            ProductNameField.productName,
            ProductNameField.companyName,
            ProductNameField.shortDescription,
            ProductNameField.manufactureYear,
          ],
          separator: ' - ',
        ),
        fallbackName: item.name,
        snapshot: snapshot,
      );
      expect(composedA, equals('Fast Charger 65W - Anker - Dual USB-C - 2026'));

      final composedB = ProductNameComposer.compose(
        composition: const ProductNameComposition(
          fields: [
            ProductNameField.productName,
            ProductNameField.popularName,
            ProductNameField.brand,
            ProductNameField.color,
          ],
          separator: ' | ',
        ),
        fallbackName: item.name,
        snapshot: snapshot,
      );
      expect(
        composedB,
        equals('Fast Charger 65W | Wall Charger | PowerPort | Black'),
      );
    });

    test('omits empty values cleanly and falls back for legacy lines', () {
      final composed = ProductNameComposer.compose(
        composition: const ProductNameComposition(
          fields: [
            ProductNameField.productName,
            ProductNameField.brand,
            ProductNameField.color,
          ],
          separator: ' / ',
        ),
        fallbackName: 'Legacy Item',
        snapshot: null,
      );
      expect(composed, equals('Legacy Item'));
    });

    test('serializes and restores productSnapshot on sale and purchase lines', () {
      final snapshot = LineItemProductSnapshot.fromItem(item);

      final saleLine = SaleLineItemModel(
        itemId: 10,
        itemName: item.name,
        unitPrice: 120,
        quantity: 2,
        barcode: '6281001234567',
        productSnapshot: snapshot,
      );
      final restoredSale = SaleLineItemModel.fromMap(saleLine.toMap());
      expect(restoredSale.productSnapshot, equals(snapshot));

      final legacySale = SaleLineItemModel.fromMap({
        'itemId': 10,
        'itemName': 'Old Item',
        'unitPrice': 50.0,
        'quantity': 1,
      });
      expect(legacySale.productSnapshot, isNull);
      expect(legacySale.itemName, equals('Old Item'));

      final purchaseLine = PurchaseInvoiceLineModel(
        itemId: 10,
        itemName: item.name,
        quantity: 5,
        unitCost: 80,
        productSnapshot: snapshot,
      );
      final restoredPurchase = PurchaseInvoiceLineModel.fromMap(
        purchaseLine.toMap(),
      );
      expect(restoredPurchase.productSnapshot, equals(snapshot));
    });
  });

  group('Persistence & Workstation Resolution', () {
    test('isolates templates per store and resolves workstation bindings', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final templateRepo = DocumentTemplateRepositoryImpl(
        DocumentTemplateLocalDataSource(prefs),
      );
      final printerRepo = WorkstationPrinterRepositoryImpl(
        WorkstationPrinterLocalDataSource(prefs),
      );
      final resolver = DocumentResolutionService(
        templateRepository: templateRepo,
        printerRepository: printerRepo,
      );

      final store1Templates = await templateRepo.getTemplates(storeId: 1);
      expect(store1Templates.length, greaterThanOrEqualTo(3));

      final duplicated = await templateRepo.duplicateTemplate(
        storeId: 1,
        sourceTemplateId: DocumentTemplateModel.defaultSalesA4Id,
        newName: 'Store 1 Custom A4',
      );

      final store2Templates = await templateRepo.getTemplates(storeId: 2);
      expect(
        store2Templates.any((t) => t.id == duplicated.id),
        isFalse,
      );

      await printerRepo.saveDocumentBinding(
        WorkstationDocumentBinding(
          documentType: DocumentType.salesInvoice,
          templateId: duplicated.id,
          printerConfigId: PrinterConfigurationModel.defaultA4Id,
        ),
      );

      final resolved = await resolver.resolve(
        storeId: 1,
        documentType: DocumentType.salesInvoice,
      );
      expect(resolved.template.id, equals(duplicated.id));
      expect(resolved.printerConfig.paperSize, equals(DocumentPaperSize.a4));
    });
  });

  group('PdfDocumentRenderer', () {
    test('renders valid PDF bytes for A4 and 80mm thermal in AR and EN', () async {
      final renderer = PdfDocumentRenderer();

      final salesDocAr = SampleDocumentFactory.create(
        documentType: DocumentType.salesInvoice,
        isArabic: true,
      );
      final thermalBytes = await renderer.renderPdf(
        document: salesDocAr,
        template: DocumentTemplateModel.defaultSalesThermal(),
        printerConfig: PrinterConfigurationModel.defaultSeeds().first,
        isArabic: true,
      );
      expect(thermalBytes.length, greaterThan(500));
      expect(String.fromCharCodes(thermalBytes.take(5)), equals('%PDF-'));

      final purchaseDocEn = SampleDocumentFactory.create(
        documentType: DocumentType.purchaseInvoice,
        isArabic: false,
      );
      final a4Bytes = await renderer.renderPdf(
        document: purchaseDocEn,
        template: DocumentTemplateModel.defaultPurchaseA4(),
        printerConfig: PrinterConfigurationModel.defaultSeeds().last,
        isArabic: false,
      );
      expect(a4Bytes.length, greaterThan(500));
      expect(String.fromCharCodes(a4Bytes.take(5)), equals('%PDF-'));
    });
  });
}
