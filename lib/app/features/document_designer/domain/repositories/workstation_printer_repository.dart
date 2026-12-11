import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';

/// Repository contract for workstation-local [PrinterConfiguration] and
/// [WorkstationDocumentBinding] persistence.
abstract class WorkstationPrinterRepository {
  Future<List<PrinterConfiguration>> getPrinterConfigurations();

  Future<PrinterConfiguration> savePrinterConfiguration(
    PrinterConfiguration config,
  );

  Future<void> deletePrinterConfiguration(String configId);

  Future<List<WorkstationDocumentBinding>> getDocumentBindings();

  Future<WorkstationDocumentBinding?> getBindingForType(
    DocumentType documentType,
  );

  Future<void> saveDocumentBinding(WorkstationDocumentBinding binding);
}
