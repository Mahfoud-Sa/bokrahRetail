import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/product_name_composition.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/repositories/document_template_repository.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/repositories/workstation_printer_repository.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_type_registry.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/cubits/document_designer_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef OsPrintersLoader = Future<List<String>> Function();

/// Manages Document Designer template editing, workstation printer settings,
/// and live draft updates.
class DocumentDesignerCubit extends Cubit<DocumentDesignerState> {
  final DocumentTemplateRepository _templateRepository;
  final WorkstationPrinterRepository _printerRepository;
  final OsPrintersLoader? _loadOsPrinters;

  DocumentDesignerCubit({
    required DocumentTemplateRepository templateRepository,
    required WorkstationPrinterRepository printerRepository,
    OsPrintersLoader? loadOsPrinters,
  }) : _templateRepository = templateRepository,
       _printerRepository = printerRepository,
       _loadOsPrinters = loadOsPrinters,
       super(const DocumentDesignerInitial());

  Future<void> load({
    required int storeId,
    DocumentType initialType = DocumentType.salesInvoice,
  }) async {
    emit(const DocumentDesignerLoading());
    try {
      final enabledType = DocumentTypeRegistry.isEnabled(initialType)
          ? initialType
          : DocumentTypeRegistry.enabledTypes.first;

      final allTemplates = await _templateRepository.getTemplates(
        storeId: storeId,
      );
      final printerConfigs = await _printerRepository
          .getPrinterConfigurations();
      final bindings = await _printerRepository.getDocumentBindings();

      List<String> osPrinters = const [];
      if (_loadOsPrinters != null) {
        try {
          osPrinters = await _loadOsPrinters();
        } catch (_) {
          osPrinters = const [];
        }
      }

      final active = _pickActiveTemplate(
        templates: allTemplates,
        type: enabledType,
        bindings: bindings,
      );

      emit(
        DocumentDesignerLoaded(
          storeId: storeId,
          selectedType: enabledType,
          allTemplates: allTemplates,
          activeTemplate: active,
          printerConfigs: printerConfigs,
          bindings: bindings,
          availableOsPrinters: osPrinters,
          formSyncRevision: 1,
        ),
      );
    } catch (e) {
      emit(DocumentDesignerError(e.toString()));
    }
  }

  void selectDocumentType(DocumentType type) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    if (!DocumentTypeRegistry.isEnabled(type)) return;

    final active = _pickActiveTemplate(
      templates: current.allTemplates,
      type: type,
      bindings: current.bindings,
    );
    emit(
      current.copyWith(
        selectedType: type,
        activeTemplate: active,
        clearPreviewPrinterOverride: true,
        clearActionError: true,
        hasUnsavedChanges: false,
        formSyncRevision: current.formSyncRevision + 1,
      ),
    );
  }

  void selectTemplate(String templateId) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;

    for (final template in current.templatesForSelectedType) {
      if (template.id == templateId) {
        emit(
          current.copyWith(
            activeTemplate: template,
            clearActionError: true,
            hasUnsavedChanges: false,
            formSyncRevision: current.formSyncRevision + 1,
          ),
        );
        return;
      }
    }
  }

  void clearActionError() {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    emit(current.copyWith(clearActionError: true));
  }

  void setPreviewPrinterDraft(PrinterConfiguration? config) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    emit(
      config == null
          ? current.copyWith(clearPreviewPrinterOverride: true)
          : current.copyWith(previewPrinterOverride: config),
    );
  }

  void updateDraft(DocumentTemplate updated) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    emit(
      current.copyWith(
        activeTemplate: DocumentTypeRegistry.sanitizeTemplate(updated),
        hasUnsavedChanges: true,
      ),
    );
  }

  void toggleSectionVisibility(DocumentSectionType type, bool visible) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    final updated = current.activeTemplate.sections
        .map((s) => s.type == type ? s.copyWith(visible: visible) : s)
        .toList(growable: false);
    updateDraft(current.activeTemplate.copyWith(sections: updated));
  }

  void reorderSections(int oldIndex, int newIndex) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    final list = List<DocumentSectionConfig>.from(
      current.activeTemplate.sections,
    );
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);
    updateDraft(current.activeTemplate.copyWith(sections: list));
  }

  void toggleHeaderElement(DocumentHeaderElement element, bool visible) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    final updated = current.activeTemplate.headerElements
        .map((e) => e.element == element ? e.copyWith(visible: visible) : e)
        .toList(growable: false);
    updateDraft(current.activeTemplate.copyWith(headerElements: updated));
  }

  void reorderHeaderElements(int oldIndex, int newIndex) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    final list = List<DocumentHeaderElementConfig>.from(
      current.activeTemplate.headerElements,
    );
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);
    updateDraft(current.activeTemplate.copyWith(headerElements: list));
  }

  void updateColumn(DocumentColumnConfig updatedColumn) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    final updated = current.activeTemplate.columns
        .map((c) => c.type == updatedColumn.type ? updatedColumn : c)
        .toList(growable: false);
    updateDraft(current.activeTemplate.copyWith(columns: updated));
  }

  void reorderColumns(int oldIndex, int newIndex) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    final list = List<DocumentColumnConfig>.from(
      current.activeTemplate.columns,
    );
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);
    updateDraft(current.activeTemplate.copyWith(columns: list));
  }

  void updateProductNameComposition(ProductNameComposition composition) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    updateDraft(
      current.activeTemplate.copyWith(productNameComposition: composition),
    );
  }

  void toggleFinancialField(DocumentFinancialField field, bool visible) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    final updated = current.activeTemplate.financialFields
        .map((f) => f.field == field ? f.copyWith(visible: visible) : f)
        .toList(growable: false);
    updateDraft(current.activeTemplate.copyWith(financialFields: updated));
  }

  void reorderFinancialFields(int oldIndex, int newIndex) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    final list = List<DocumentFinancialFieldConfig>.from(
      current.activeTemplate.financialFields,
    );
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);
    updateDraft(current.activeTemplate.copyWith(financialFields: list));
  }

  void toggleFooterElement(DocumentFooterElement element, bool visible) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    final updated = current.activeTemplate.footerElements
        .map((e) => e.element == element ? e.copyWith(visible: visible) : e)
        .toList(growable: false);
    updateDraft(current.activeTemplate.copyWith(footerElements: updated));
  }

  void reorderFooterElements(int oldIndex, int newIndex) {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    final list = List<DocumentFooterElementConfig>.from(
      current.activeTemplate.footerElements,
    );
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);
    updateDraft(current.activeTemplate.copyWith(footerElements: list));
  }

  Future<bool> saveActiveTemplate() async {
    final current = state;
    if (current is! DocumentDesignerLoaded) return false;
    emit(current.copyWith(isSaving: true, clearActionError: true));
    try {
      final saved = await _templateRepository.saveTemplate(
        storeId: current.storeId,
        template: current.activeTemplate,
      );
      final refreshed = await _templateRepository.getTemplates(
        storeId: current.storeId,
      );
      emit(
        current.copyWith(
          allTemplates: refreshed,
          activeTemplate: saved,
          hasUnsavedChanges: false,
          isSaving: false,
          clearActionError: true,
        ),
      );
      return true;
    } catch (e) {
      emit(current.copyWith(isSaving: false, actionError: e.toString()));
      return false;
    }
  }

  Future<bool> duplicateActiveTemplate(String newName) async {
    final current = state;
    if (current is! DocumentDesignerLoaded) return false;
    emit(current.copyWith(isSaving: true, clearActionError: true));
    try {
      final trimmedName = newName.trim().isEmpty
          ? '${current.activeTemplate.name} (2)'
          : newName.trim();
      final draftCopy = current.activeTemplate.copyWith(
        id: 'tpl_${DateTime.now().microsecondsSinceEpoch}',
        name: trimmedName,
        isDefault: false,
        isSystemTemplate: false,
        updatedAt: DateTime.now(),
      );
      final duplicated = await _templateRepository.saveTemplate(
        storeId: current.storeId,
        template: draftCopy,
      );
      final refreshed = await _templateRepository.getTemplates(
        storeId: current.storeId,
      );
      emit(
        current.copyWith(
          allTemplates: refreshed,
          activeTemplate: duplicated,
          hasUnsavedChanges: false,
          isSaving: false,
          clearActionError: true,
          formSyncRevision: current.formSyncRevision + 1,
        ),
      );
      return true;
    } catch (e) {
      emit(current.copyWith(isSaving: false, actionError: e.toString()));
      return false;
    }
  }

  Future<bool> deleteActiveTemplate() async {
    final current = state;
    if (current is! DocumentDesignerLoaded) return false;
    if (current.activeTemplate.isSystemTemplate) return false;
    emit(current.copyWith(isSaving: true, clearActionError: true));
    try {
      await _templateRepository.deleteTemplate(
        storeId: current.storeId,
        templateId: current.activeTemplate.id,
      );
      final refreshed = await _templateRepository.getTemplates(
        storeId: current.storeId,
      );
      final nextActive = _pickActiveTemplate(
        templates: refreshed,
        type: current.selectedType,
        bindings: current.bindings,
      );
      emit(
        current.copyWith(
          allTemplates: refreshed,
          activeTemplate: nextActive,
          hasUnsavedChanges: false,
          isSaving: false,
          clearActionError: true,
          formSyncRevision: current.formSyncRevision + 1,
        ),
      );
      return true;
    } catch (e) {
      emit(current.copyWith(isSaving: false, actionError: e.toString()));
      return false;
    }
  }

  Future<void> setActiveAsStoreDefault() async {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    emit(current.copyWith(isSaving: true, clearActionError: true));
    try {
      await _templateRepository.setDefaultTemplate(
        storeId: current.storeId,
        documentType: current.selectedType,
        templateId: current.activeTemplate.id,
      );
      final refreshed = await _templateRepository.getTemplates(
        storeId: current.storeId,
      );
      final updatedActive = current.activeTemplate.copyWith(isDefault: true);
      emit(
        current.copyWith(
          allTemplates: refreshed,
          activeTemplate: updatedActive,
          isSaving: false,
          clearActionError: true,
        ),
      );
    } catch (e) {
      emit(current.copyWith(isSaving: false, actionError: e.toString()));
    }
  }

  Future<void> resetSelectedTypeDefaults() async {
    final current = state;
    if (current is! DocumentDesignerLoaded) return;
    emit(current.copyWith(isSaving: true, clearActionError: true));
    try {
      await _templateRepository.resetDefaults(
        storeId: current.storeId,
        documentType: current.selectedType,
      );
      final refreshed = await _templateRepository.getTemplates(
        storeId: current.storeId,
      );
      final nextActive = _pickActiveTemplate(
        templates: refreshed,
        type: current.selectedType,
        bindings: current.bindings,
      );
      emit(
        current.copyWith(
          allTemplates: refreshed,
          activeTemplate: nextActive,
          hasUnsavedChanges: false,
          isSaving: false,
          clearActionError: true,
          formSyncRevision: current.formSyncRevision + 1,
        ),
      );
    } catch (e) {
      emit(current.copyWith(isSaving: false, actionError: e.toString()));
    }
  }

  Future<bool> savePrinterConfiguration(PrinterConfiguration config) async {
    final current = state;
    if (current is! DocumentDesignerLoaded) return false;
    try {
      await _printerRepository.savePrinterConfiguration(config);
      final refreshedConfigs = await _printerRepository
          .getPrinterConfigurations();
      emit(
        current.copyWith(
          printerConfigs: refreshedConfigs,
          clearPreviewPrinterOverride: true,
          clearActionError: true,
        ),
      );
      return true;
    } catch (e) {
      emit(current.copyWith(actionError: e.toString()));
      return false;
    }
  }

  Future<bool> bindWorkstation({
    required String templateId,
    required String printerConfigId,
  }) async {
    final current = state;
    if (current is! DocumentDesignerLoaded) return false;
    try {
      final binding = WorkstationDocumentBinding(
        documentType: current.selectedType,
        templateId: templateId,
        printerConfigId: printerConfigId,
      );
      await _printerRepository.saveDocumentBinding(binding);
      final refreshedBindings = await _printerRepository.getDocumentBindings();
      emit(
        current.copyWith(
          bindings: refreshedBindings,
          clearPreviewPrinterOverride: true,
          clearActionError: true,
        ),
      );
      return true;
    } catch (e) {
      emit(current.copyWith(actionError: e.toString()));
      return false;
    }
  }

  DocumentTemplate _pickActiveTemplate({
    required List<DocumentTemplate> templates,
    required DocumentType type,
    required List<WorkstationDocumentBinding> bindings,
  }) {
    final matching = templates.where((t) => t.documentType == type).toList();
    final binding = bindings.where((b) => b.documentType == type).firstOrNull;
    if (binding != null) {
      for (final t in matching) {
        if (t.id == binding.templateId) return t;
      }
    }
    return matching.where((t) => t.isDefault).firstOrNull ?? matching.first;
  }
}
