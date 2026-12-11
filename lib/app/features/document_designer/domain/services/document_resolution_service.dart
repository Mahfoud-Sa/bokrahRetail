import 'package:bokrah_retailer/app/features/document_designer/data/models/document_template_model.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/models/printer_configuration_model.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/repositories/document_template_repository.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/repositories/workstation_printer_repository.dart';

/// Resolved active template + workstation printer configuration pair for a
/// document type on the current computer.
class ResolvedDocumentConfig {
  final DocumentTemplate template;
  final PrinterConfiguration printerConfig;

  const ResolvedDocumentConfig({
    required this.template,
    required this.printerConfig,
  });
}

/// Resolves the active [DocumentTemplate] and [PrinterConfiguration] for a
/// given [storeId] and [DocumentType] on the current workstation.
class DocumentResolutionService {
  final DocumentTemplateRepository _templateRepository;
  final WorkstationPrinterRepository _printerRepository;

  const DocumentResolutionService({
    required DocumentTemplateRepository templateRepository,
    required WorkstationPrinterRepository printerRepository,
  }) : _templateRepository = templateRepository,
       _printerRepository = printerRepository;

  Future<ResolvedDocumentConfig> resolve({
    required int storeId,
    required DocumentType documentType,
  }) async {
    final templates = await _templateRepository.getTemplates(
      storeId: storeId,
      documentType: documentType,
    );
    final printerConfigs = await _printerRepository.getPrinterConfigurations();
    final binding = await _printerRepository.getBindingForType(documentType);

    DocumentTemplate? resolvedTemplate;
    if (binding != null) {
      for (final t in templates) {
        if (t.id == binding.templateId) {
          resolvedTemplate = t;
          break;
        }
      }
    }
    resolvedTemplate ??= templates.where((t) => t.isDefault).firstOrNull;
    resolvedTemplate ??= templates.firstOrNull;
    resolvedTemplate ??= documentType == DocumentType.purchaseInvoice
        ? DocumentTemplateModel.defaultPurchaseA4()
        : DocumentTemplateModel.defaultSalesThermal();

    PrinterConfiguration? resolvedPrinter;
    if (binding != null) {
      for (final p in printerConfigs) {
        if (p.id == binding.printerConfigId) {
          resolvedPrinter = p;
          break;
        }
      }
    }
    resolvedPrinter ??= printerConfigs.firstOrNull;
    resolvedPrinter ??= PrinterConfigurationModel.defaultSeeds().first;

    return ResolvedDocumentConfig(
      template: resolvedTemplate,
      printerConfig: resolvedPrinter,
    );
  }
}
