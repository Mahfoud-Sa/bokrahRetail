import 'package:bokrah_retailer/app/features/document_designer/data/models/document_template_model.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/models/printer_configuration_model.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_layout_helper.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_resolution_service.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/sample_document_factory.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/document_preview_widget.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/material.dart';

/// Live store receipt preview rendered through the shared Document Designer
/// preview engine so `StoreInfoPage` stays consistent with printed receipts.
class RetailReceiptPreview extends StatelessWidget {
  final StoreEntity store;

  const RetailReceiptPreview({super.key, required this.store});

  Future<ResolvedDocumentConfig> _resolveSalesConfig() async {
    if (singelton.isRegistered<DocumentResolutionService>()) {
      return singelton<DocumentResolutionService>().resolve(
        storeId: DocumentLayoutHelper.resolveStoreId(store),
        documentType: DocumentType.salesInvoice,
      );
    }
    return ResolvedDocumentConfig(
      template: DocumentTemplateModel.defaultSalesThermal(),
      printerConfig: PrinterConfigurationModel.defaultSeeds().first,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final sampleDoc = SampleDocumentFactory.create(
      documentType: DocumentType.salesInvoice,
      store: store,
      isArabic: isArabic,
    );

    return FutureBuilder<ResolvedDocumentConfig>(
      future: _resolveSalesConfig(),
      builder: (context, snapshot) {
        final template =
            snapshot.data?.template ??
            DocumentTemplateModel.defaultSalesThermal();
        final printerConfig =
            snapshot.data?.printerConfig ??
            PrinterConfigurationModel.defaultSeeds().first;

        return DocumentPreviewWidget(
          document: sampleDoc,
          template: template,
          printerConfig: printerConfig,
          forceArabic: isArabic,
        );
      },
    );
  }
}
