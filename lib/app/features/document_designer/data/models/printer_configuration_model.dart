import 'package:bokrah_retailer/app/features/document_designer/data/models/document_template_model.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';

class PrinterConfigurationModel extends PrinterConfiguration {
  static const String defaultThermal80Id = 'ws_printer_thermal_80mm';
  static const String defaultA4Id = 'ws_printer_a4';

  const PrinterConfigurationModel({
    required super.id,
    required super.name,
    super.selectedPrinterName,
    super.paperSize = DocumentPaperSize.a4,
    super.paperWidthMm = 210.0,
    super.paperHeightMm = 297.0,
    super.orientation = DocumentPageOrientation.portrait,
    super.margins = const DocumentPageMargins(),
    super.copies = 1,
  });

  factory PrinterConfigurationModel.fromEntity(PrinterConfiguration entity) {
    return PrinterConfigurationModel(
      id: entity.id,
      name: entity.name,
      selectedPrinterName: entity.selectedPrinterName,
      paperSize: entity.paperSize,
      paperWidthMm: entity.paperWidthMm,
      paperHeightMm: entity.paperHeightMm,
      orientation: entity.orientation,
      margins: entity.margins,
      copies: entity.copies,
    );
  }

  factory PrinterConfigurationModel.fromMap(Map<String, dynamic> map) {
    final paperSize = DocumentPaperSize.fromKey(map['paperSize']?.toString());
    final rawMargins = map['margins'];
    return PrinterConfigurationModel(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      selectedPrinterName: map['selectedPrinterName']?.toString(),
      paperSize: paperSize,
      paperWidthMm:
          (map['paperWidthMm'] as num?)?.toDouble() ??
          paperSize.defaultWidthMm,
      paperHeightMm:
          (map['paperHeightMm'] as num?)?.toDouble() ??
          paperSize.defaultHeightMm,
      orientation: DocumentPageOrientation.fromKey(
        map['orientation']?.toString(),
      ),
      margins: rawMargins is Map
          ? DocumentPageMargins.fromMap(Map<String, dynamic>.from(rawMargins))
          : (paperSize.isThermal
                ? const DocumentPageMargins.thermal()
                : const DocumentPageMargins()),
      copies: ((map['copies'] as num?)?.toInt() ?? 1).clamp(1, 20),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      if (selectedPrinterName != null)
        'selectedPrinterName': selectedPrinterName,
      'paperSize': paperSize.key,
      'paperWidthMm': paperWidthMm,
      'paperHeightMm': paperHeightMm,
      'orientation': orientation.key,
      'margins': margins.toMap(),
      'copies': copies,
    };
  }

  static List<PrinterConfiguration> defaultSeeds() {
    return const [
      PrinterConfiguration(
        id: defaultThermal80Id,
        name: 'Thermal 80mm / حراري 80مم',
        paperSize: DocumentPaperSize.thermal80mm,
        paperWidthMm: 80.0,
        paperHeightMm: 297.0,
        orientation: DocumentPageOrientation.portrait,
        margins: DocumentPageMargins.thermal(),
        copies: 1,
      ),
      PrinterConfiguration(
        id: defaultA4Id,
        name: 'Office A4 / طابعة مكتبية A4',
        paperSize: DocumentPaperSize.a4,
        paperWidthMm: 210.0,
        paperHeightMm: 297.0,
        orientation: DocumentPageOrientation.portrait,
        margins: DocumentPageMargins(),
        copies: 1,
      ),
    ];
  }
}

class WorkstationDocumentBindingModel extends WorkstationDocumentBinding {
  const WorkstationDocumentBindingModel({
    required super.documentType,
    required super.templateId,
    required super.printerConfigId,
  });

  factory WorkstationDocumentBindingModel.fromEntity(
    WorkstationDocumentBinding entity,
  ) {
    return WorkstationDocumentBindingModel(
      documentType: entity.documentType,
      templateId: entity.templateId,
      printerConfigId: entity.printerConfigId,
    );
  }

  factory WorkstationDocumentBindingModel.fromMap(Map<String, dynamic> map) {
    return WorkstationDocumentBindingModel(
      documentType: DocumentType.fromKey(map['documentType']?.toString()),
      templateId: map['templateId']?.toString() ?? '',
      printerConfigId: map['printerConfigId']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'documentType': documentType.key,
      'templateId': templateId,
      'printerConfigId': printerConfigId,
    };
  }

  static List<WorkstationDocumentBinding> defaultBindings() {
    return const [
      WorkstationDocumentBinding(
        documentType: DocumentType.salesInvoice,
        templateId: DocumentTemplateModel.defaultSalesThermalId,
        printerConfigId: PrinterConfigurationModel.defaultThermal80Id,
      ),
      WorkstationDocumentBinding(
        documentType: DocumentType.purchaseInvoice,
        templateId: DocumentTemplateModel.defaultPurchaseA4Id,
        printerConfigId: PrinterConfigurationModel.defaultA4Id,
      ),
    ];
  }
}
