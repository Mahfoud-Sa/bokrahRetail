import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/services/windows_print_service.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_layout_helper.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_type_registry.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/sample_document_factory.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/cubits/document_designer_cubit.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/cubits/document_designer_state.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/columns_editor_panel.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/document_designer_labels.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/document_preview_widget.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/product_name_composer_panel.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/workstation_printer_panel.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/features/users/presentation/cubits/session_cubit.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DocumentDesignerPage extends StatelessWidget {
  final DocumentDesignerCubit? cubit;
  final WindowsPrintService? printService;
  final bool? canEditOverride;
  final StoreEntity? storeOverride;
  final bool embedded;

  const DocumentDesignerPage({
    super.key,
    this.cubit,
    this.printService,
    this.canEditOverride,
    this.storeOverride,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final store = storeOverride ?? _tryReadStore(context);
    final storeId = DocumentLayoutHelper.resolveStoreId(store);

    if (cubit != null) {
      return BlocProvider<DocumentDesignerCubit>.value(
        value: cubit!,
        child: _DocumentDesignerView(
          printService: printService,
          canEditOverride: canEditOverride,
          storeOverride: store,
          embedded: embedded,
        ),
      );
    }

    return BlocProvider<DocumentDesignerCubit>(
      create: (_) => singelton<DocumentDesignerCubit>()..load(storeId: storeId),
      child: _DocumentDesignerView(
        printService:
            printService ??
            (singelton.isRegistered<WindowsPrintService>()
                ? singelton<WindowsPrintService>()
                : null),
        canEditOverride: canEditOverride,
        storeOverride: store,
        embedded: embedded,
      ),
    );
  }

  StoreEntity? _tryReadStore(BuildContext context) {
    try {
      final state = context.read<StoreCubit>().state;
      if (state is StoreLoaded) return state.store;
    } catch (_) {
      return null;
    }
    return null;
  }
}

class _DocumentDesignerView extends StatefulWidget {
  final WindowsPrintService? printService;
  final bool? canEditOverride;
  final StoreEntity? storeOverride;
  final bool embedded;

  const _DocumentDesignerView({
    this.printService,
    this.canEditOverride,
    this.storeOverride,
    required this.embedded,
  });

  @override
  State<_DocumentDesignerView> createState() => _DocumentDesignerViewState();
}

class _DocumentDesignerViewState extends State<_DocumentDesignerView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _templateNameController = TextEditingController();
  final TextEditingController _customTitleArController =
      TextEditingController();
  final TextEditingController _customTitleEnController =
      TextEditingController();
  final TextEditingController _customHeaderNoteController =
      TextEditingController();
  final TextEditingController _customFooterNoteController =
      TextEditingController();
  String? _syncedTemplateId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _templateNameController.dispose();
    _customTitleArController.dispose();
    _customTitleEnController.dispose();
    _customHeaderNoteController.dispose();
    _customFooterNoteController.dispose();
    super.dispose();
  }

  void _syncControllersIfNeeded(DocumentTemplate template) {
    if (_syncedTemplateId == template.id) return;
    _syncedTemplateId = template.id;
    _templateNameController.text = template.name;
    _customTitleArController.text = template.customDocumentTitleAr ?? '';
    _customTitleEnController.text = template.customDocumentTitleEn ?? '';
    _customHeaderNoteController.text = template.customHeaderNote ?? '';
    _customFooterNoteController.text = template.customFooterNote ?? '';
  }

  bool _resolveCanEdit(BuildContext context, StoreEntity? store) {
    if (widget.canEditOverride != null) return widget.canEditOverride!;
    if (store?.canManageSettings == true) return true;
    try {
      return context.read<SessionCubit>().state.isAdmin;
    } catch (_) {
      return false;
    }
  }

  StoreEntity? _readStore(BuildContext context) {
    if (widget.storeOverride != null) return widget.storeOverride;
    try {
      final state = context.watch<StoreCubit>().state;
      if (state is StoreLoaded) return state.store;
    } catch (_) {
      return null;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final store = _readStore(context);
    final canEdit = _resolveCanEdit(context, store);

    final body = BlocBuilder<DocumentDesignerCubit, DocumentDesignerState>(
      builder: (context, state) {
        if (state is DocumentDesignerLoading ||
            state is DocumentDesignerInitial) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is DocumentDesignerError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(BkSpace.lg),
              child: Text(state.message),
            ),
          );
        }

        final loaded = state as DocumentDesignerLoaded;
        _syncControllersIfNeeded(loaded.activeTemplate);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!canEdit)
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: BkSpace.md,
                  vertical: BkSpace.sm,
                ),
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: Row(
                  children: [
                    const Icon(Icons.visibility_outlined, size: 18),
                    const SizedBox(width: BkSpace.xs),
                    Expanded(child: Text(l10n.docDesignerReadOnlyNotice)),
                  ],
                ),
              ),
            _buildToolbar(context, loaded, canEdit),
            const Divider(height: 1),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 960;
                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 5,
                          child: _buildEditorPane(context, loaded, canEdit),
                        ),
                        const VerticalDivider(width: 1),
                        Expanded(
                          flex: 6,
                          child: _buildPreviewPane(context, loaded, store),
                        ),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      Expanded(
                        flex: 5,
                        child: _buildEditorPane(context, loaded, canEdit),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        flex: 5,
                        child: _buildPreviewPane(context, loaded, store),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        );
      },
    );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.docDesignerTitle)),
      body: body,
    );
  }

  Widget _buildToolbar(
    BuildContext context,
    DocumentDesignerLoaded state,
    bool canEdit,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DocumentDesignerCubit>();
    final enabledTypes = DocumentTypeRegistry.enabledTypes;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: BkSpace.md,
        vertical: BkSpace.sm,
      ),
      child: Wrap(
        spacing: BkSpace.sm,
        runSpacing: BkSpace.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 240,
            child: DropdownButtonFormField<DocumentType>(
              initialValue: state.selectedType,
              isDense: true,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.docDesignerDocType,
                border: const OutlineInputBorder(),
              ),
              items: enabledTypes
                  .map(
                    (t) => DropdownMenuItem(
                      value: t,
                      child: Text(
                        DocumentDesignerLabels.documentTypeLabel(t, l10n),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (val) {
                if (val != null) {
                  _syncedTemplateId = null;
                  cubit.selectDocumentType(val);
                }
              },
            ),
          ),
          SizedBox(
            width: 260,
            child: DropdownButtonFormField<String>(
              initialValue: state.activeTemplate.id,
              isDense: true,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.docDesignerTemplate,
                border: const OutlineInputBorder(),
              ),
              items: state.templatesForSelectedType
                  .map(
                    (t) => DropdownMenuItem(
                      value: t.id,
                      child: Text(
                        t.isDefault
                            ? '${t.name} (${l10n.docDesignerDefaultBadge})'
                            : t.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (val) {
                if (val != null) {
                  _syncedTemplateId = null;
                  cubit.selectTemplate(val);
                }
              },
            ),
          ),
          if (state.hasUnsavedChanges)
            BkBadge(
              label: l10n.docDesignerUnsavedChanges,
              tone: BkTone.warning,
            ),
          if (canEdit) ...[
            BkButton(
              label: l10n.docDesignerSaveTemplate,
              icon: Icons.save_outlined,
              onPressed: state.isSaving
                  ? null
                  : () async {
                      final ok = await cubit.saveActiveTemplate();
                      if (ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.docDesignerSavedSuccess)),
                        );
                      }
                    },
            ),
            BkButton(
              label: l10n.docDesignerDuplicate,
              variant: BkButtonVariant.secondary,
              icon: Icons.copy_outlined,
              onPressed: () => _promptDuplicate(context, state),
            ),
            if (!state.activeTemplate.isDefault)
              BkButton(
                label: l10n.docDesignerSetDefault,
                variant: BkButtonVariant.secondary,
                icon: Icons.star_outline,
                onPressed: cubit.setActiveAsStoreDefault,
              ),
            if (!state.activeTemplate.isSystemTemplate)
              IconButton(
                tooltip: l10n.docDesignerDeleteTemplate,
                icon: const Icon(Icons.delete_outline),
                onPressed: cubit.deleteActiveTemplate,
              ),
            IconButton(
              tooltip: l10n.docDesignerResetDefaults,
              icon: const Icon(Icons.restore_outlined),
              onPressed: () {
                _syncedTemplateId = null;
                cubit.resetSelectedTypeDefaults();
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEditorPane(
    BuildContext context,
    DocumentDesignerLoaded state,
    bool canEdit,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final cubit = context.read<DocumentDesignerCubit>();
    final template = state.activeTemplate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            Tab(text: l10n.docDesignerTabSections),
            Tab(text: l10n.docDesignerTabHeader),
            Tab(text: l10n.docDesignerTabProductName),
            Tab(text: l10n.docDesignerTabColumns),
            Tab(text: l10n.docDesignerTabFinancial),
            Tab(text: l10n.docDesignerTabFooter),
            Tab(text: l10n.docDesignerTabPrinter),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // 1. Sections & general template properties
              ListView(
                padding: const EdgeInsetsDirectional.all(BkSpace.md),
                children: [
                  TextField(
                    controller: _templateNameController,
                    enabled: canEdit,
                    decoration: InputDecoration(
                      labelText: l10n.docDesignerTemplateName,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (val) =>
                        cubit.updateDraft(template.copyWith(name: val)),
                  ),
                  const SizedBox(height: BkSpace.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.docDesignerCompactLayout),
                    value: template.compactLayout,
                    onChanged: canEdit
                        ? (val) => cubit.updateDraft(
                            template.copyWith(compactLayout: val),
                          )
                        : null,
                  ),
                  const SizedBox(height: BkSpace.sm),
                  ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: canEdit,
                    itemCount: template.sections.length,
                    onReorderItem: (oldIndex, newIndex) {
                      if (!canEdit) return;
                      cubit.reorderSections(oldIndex, newIndex);
                    },
                    itemBuilder: (context, index) {
                      final section = template.sections[index];
                      return Card(
                        key: ValueKey(section.type.key),
                        margin: const EdgeInsets.only(bottom: BkSpace.xs),
                        child: SwitchListTile(
                          secondary: const Icon(Icons.drag_handle),
                          title: Text(
                            DocumentDesignerLabels.sectionLabel(
                              section.type,
                              isArabic: isArabic,
                            ),
                          ),
                          value: section.visible,
                          onChanged: canEdit
                              ? (val) => cubit.toggleSectionVisibility(
                                  section.type,
                                  val,
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                ],
              ),
              // 2. Header & Party Info
              ListView(
                padding: const EdgeInsetsDirectional.all(BkSpace.md),
                children: [
                  TextField(
                    controller: _customTitleArController,
                    enabled: canEdit,
                    decoration: InputDecoration(
                      labelText: l10n.docDesignerCustomTitleAr,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (val) => cubit.updateDraft(
                      val.trim().isEmpty
                          ? template.copyWith(clearCustomDocumentTitleAr: true)
                          : template.copyWith(customDocumentTitleAr: val),
                    ),
                  ),
                  const SizedBox(height: BkSpace.sm),
                  TextField(
                    controller: _customTitleEnController,
                    enabled: canEdit,
                    decoration: InputDecoration(
                      labelText: l10n.docDesignerCustomTitleEn,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (val) => cubit.updateDraft(
                      val.trim().isEmpty
                          ? template.copyWith(clearCustomDocumentTitleEn: true)
                          : template.copyWith(customDocumentTitleEn: val),
                    ),
                  ),
                  const SizedBox(height: BkSpace.sm),
                  TextField(
                    controller: _customHeaderNoteController,
                    enabled: canEdit,
                    decoration: InputDecoration(
                      labelText: l10n.docDesignerCustomHeaderNote,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (val) => cubit.updateDraft(
                      val.trim().isEmpty
                          ? template.copyWith(clearCustomHeaderNote: true)
                          : template.copyWith(customHeaderNote: val),
                    ),
                  ),
                  const SizedBox(height: BkSpace.md),
                  ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: canEdit,
                    itemCount: template.headerElements.length,
                    onReorderItem: (oldIndex, newIndex) {
                      if (!canEdit) return;
                      cubit.reorderHeaderElements(oldIndex, newIndex);
                    },
                    itemBuilder: (context, index) {
                      final item = template.headerElements[index];
                      return Card(
                        key: ValueKey(item.element.key),
                        margin: const EdgeInsets.only(bottom: BkSpace.xs),
                        child: SwitchListTile(
                          secondary: const Icon(Icons.drag_handle),
                          title: Text(
                            DocumentDesignerLabels.headerElementLabel(
                              item.element,
                              isArabic: isArabic,
                            ),
                          ),
                          value: item.visible,
                          onChanged: canEdit
                              ? (val) => cubit.toggleHeaderElement(
                                  item.element,
                                  val,
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                ],
              ),
              // 3. Product Name Composer
              ProductNameComposerPanel(
                composition: template.productNameComposition,
                canEdit: canEdit,
                onChanged: cubit.updateProductNameComposition,
              ),
              // 4. Columns Editor
              ColumnsEditorPanel(
                columns: template.columns,
                canEdit: canEdit,
                onUpdateColumn: cubit.updateColumn,
                onReorder: cubit.reorderColumns,
              ),
              // 5. Financial Summary Editor
              ReorderableListView.builder(
                padding: const EdgeInsets.all(BkSpace.md),
                buildDefaultDragHandles: canEdit,
                itemCount: template.financialFields.length,
                onReorderItem: (oldIndex, newIndex) {
                  if (!canEdit) return;
                  cubit.reorderFinancialFields(oldIndex, newIndex);
                },
                itemBuilder: (context, index) {
                  final item = template.financialFields[index];
                  return Card(
                    key: ValueKey(item.field.key),
                    margin: const EdgeInsets.only(bottom: BkSpace.xs),
                    child: SwitchListTile(
                      secondary: const Icon(Icons.drag_handle),
                      title: Text(
                        DocumentDesignerLabels.financialFieldLabel(
                          item.field,
                          isArabic: isArabic,
                        ),
                      ),
                      value: item.visible,
                      onChanged: canEdit
                          ? (val) => cubit.toggleFinancialField(
                              item.field,
                              val,
                            )
                          : null,
                    ),
                  );
                },
              ),
              // 6. Footer Editor
              ListView(
                padding: const EdgeInsetsDirectional.all(BkSpace.md),
                children: [
                  TextField(
                    controller: _customFooterNoteController,
                    enabled: canEdit,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: l10n.docDesignerCustomFooterNote,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (val) => cubit.updateDraft(
                      val.trim().isEmpty
                          ? template.copyWith(clearCustomFooterNote: true)
                          : template.copyWith(customFooterNote: val),
                    ),
                  ),
                  const SizedBox(height: BkSpace.md),
                  ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: canEdit,
                    itemCount: template.footerElements.length,
                    onReorderItem: (oldIndex, newIndex) {
                      if (!canEdit) return;
                      cubit.reorderFooterElements(oldIndex, newIndex);
                    },
                    itemBuilder: (context, index) {
                      final item = template.footerElements[index];
                      return Card(
                        key: ValueKey(item.element.key),
                        margin: const EdgeInsets.only(bottom: BkSpace.xs),
                        child: SwitchListTile(
                          secondary: const Icon(Icons.drag_handle),
                          title: Text(
                            DocumentDesignerLabels.footerElementLabel(
                              item.element,
                              isArabic: isArabic,
                            ),
                          ),
                          value: item.visible,
                          onChanged: canEdit
                              ? (val) => cubit.toggleFooterElement(
                                  item.element,
                                  val,
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                ],
              ),
              // 7. Workstation & Printer Binding (always editable locally)
              WorkstationPrinterPanel(
                templatesForType: state.templatesForSelectedType,
                printerConfigs: state.printerConfigs,
                availableOsPrinters: state.availableOsPrinters,
                boundTemplateId:
                    state.bindingForSelectedType?.templateId ??
                    state.activeTemplate.id,
                activePrinterConfig: state.activePrinterConfig,
                onSavePrinterConfig: cubit.savePrinterConfiguration,
                onSaveBinding: (templateId, printerConfigId) =>
                    cubit.bindWorkstation(
                      templateId: templateId,
                      printerConfigId: printerConfigId,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewPane(
    BuildContext context,
    DocumentDesignerLoaded state,
    StoreEntity? store,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final sampleDoc = SampleDocumentFactory.create(
      documentType: state.selectedType,
      store: store,
      isArabic: isArabic,
    );

    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: BkSpace.md,
              vertical: BkSpace.sm,
            ),
            child: Row(
              children: [
                const Icon(Icons.preview_outlined, size: 18),
                const SizedBox(width: BkSpace.xs),
                Expanded(
                  child: Text(
                    '${l10n.docDesignerLivePreview} · ${DocumentDesignerLabels.paperSizeLabel(state.activePrinterConfig.paperSize, isArabic: isArabic)}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                if (widget.printService != null) ...[
                  BkButton(
                    label: l10n.docDesignerPrint,
                    variant: BkButtonVariant.secondary,
                    icon: Icons.print_outlined,
                    onPressed: () async {
                      await widget.printService!.printDocument(
                        document: sampleDoc,
                        template: state.activeTemplate,
                        printerConfig: state.activePrinterConfig,
                        isArabic: isArabic,
                      );
                    },
                  ),
                  const SizedBox(width: BkSpace.xs),
                  BkButton(
                    label: l10n.docDesignerExportPdf,
                    variant: BkButtonVariant.secondary,
                    icon: Icons.picture_as_pdf_outlined,
                    onPressed: () async {
                      final path = await widget.printService!.exportPdfToFile(
                        document: sampleDoc,
                        template: state.activeTemplate,
                        printerConfig: state.activePrinterConfig,
                        isArabic: isArabic,
                      );
                      if (path != null && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.docDesignerPdfExported)),
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(BkSpace.lg),
              child: DocumentPreviewWidget(
                document: sampleDoc,
                template: state.activeTemplate,
                printerConfig: state.activePrinterConfig,
                forceArabic: isArabic,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _promptDuplicate(
    BuildContext context,
    DocumentDesignerLoaded state,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController(
      text: '${state.activeTemplate.name} (2)',
    );
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.docDesignerDuplicate),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: l10n.docDesignerDuplicatePrompt,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(l10n.docDesignerDuplicate),
          ),
        ],
      ),
    );
    controller.dispose();
    if (newName != null && newName.isNotEmpty && context.mounted) {
      _syncedTemplateId = null;
      await context.read<DocumentDesignerCubit>().duplicateActiveTemplate(
        newName,
      );
    }
  }
}
