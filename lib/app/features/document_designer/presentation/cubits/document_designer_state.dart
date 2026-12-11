import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';
import 'package:equatable/equatable.dart';

abstract class DocumentDesignerState extends Equatable {
  const DocumentDesignerState();

  @override
  List<Object?> get props => [];
}

class DocumentDesignerInitial extends DocumentDesignerState {
  const DocumentDesignerInitial();
}

class DocumentDesignerLoading extends DocumentDesignerState {
  const DocumentDesignerLoading();
}

class DocumentDesignerError extends DocumentDesignerState {
  final String message;

  const DocumentDesignerError(this.message);

  @override
  List<Object?> get props => [message];
}

class DocumentDesignerLoaded extends DocumentDesignerState {
  final int storeId;
  final DocumentType selectedType;
  final List<DocumentTemplate> allTemplates;
  final DocumentTemplate activeTemplate;
  final List<PrinterConfiguration> printerConfigs;
  final List<WorkstationDocumentBinding> bindings;
  final List<String> availableOsPrinters;
  final bool hasUnsavedChanges;
  final bool isSaving;

  const DocumentDesignerLoaded({
    required this.storeId,
    required this.selectedType,
    required this.allTemplates,
    required this.activeTemplate,
    required this.printerConfigs,
    required this.bindings,
    this.availableOsPrinters = const [],
    this.hasUnsavedChanges = false,
    this.isSaving = false,
  });

  List<DocumentTemplate> get templatesForSelectedType => allTemplates
      .where((t) => t.documentType == selectedType)
      .toList(growable: false);

  WorkstationDocumentBinding? get bindingForSelectedType {
    for (final binding in bindings) {
      if (binding.documentType == selectedType) return binding;
    }
    return null;
  }

  PrinterConfiguration get activePrinterConfig {
    final binding = bindingForSelectedType;
    if (binding != null) {
      for (final config in printerConfigs) {
        if (config.id == binding.printerConfigId) return config;
      }
    }
    return printerConfigs.first;
  }

  DocumentDesignerLoaded copyWith({
    int? storeId,
    DocumentType? selectedType,
    List<DocumentTemplate>? allTemplates,
    DocumentTemplate? activeTemplate,
    List<PrinterConfiguration>? printerConfigs,
    List<WorkstationDocumentBinding>? bindings,
    List<String>? availableOsPrinters,
    bool? hasUnsavedChanges,
    bool? isSaving,
  }) {
    return DocumentDesignerLoaded(
      storeId: storeId ?? this.storeId,
      selectedType: selectedType ?? this.selectedType,
      allTemplates: allTemplates ?? this.allTemplates,
      activeTemplate: activeTemplate ?? this.activeTemplate,
      printerConfigs: printerConfigs ?? this.printerConfigs,
      bindings: bindings ?? this.bindings,
      availableOsPrinters: availableOsPrinters ?? this.availableOsPrinters,
      hasUnsavedChanges: hasUnsavedChanges ?? this.hasUnsavedChanges,
      isSaving: isSaving ?? this.isSaving,
    );
  }

  @override
  List<Object?> get props => [
    storeId,
    selectedType,
    allTemplates,
    activeTemplate,
    printerConfigs,
    bindings,
    availableOsPrinters,
    hasUnsavedChanges,
    isSaving,
  ];
}
