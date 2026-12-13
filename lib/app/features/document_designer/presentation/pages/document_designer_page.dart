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
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/fluent_region_tab_bar.dart';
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
          storeOverride: storeOverride,
          externalCubit: true,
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
        storeOverride: storeOverride,
        externalCubit: false,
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
  final bool externalCubit;
  final bool embedded;

  const _DocumentDesignerView({
    this.printService,
    this.canEditOverride,
    this.storeOverride,
    required this.externalCubit,
    required this.embedded,
  });

  @override
  State<_DocumentDesignerView> createState() => _DocumentDesignerViewState();
}

class _DocumentDesignerViewState extends State<_DocumentDesignerView> {
  int _selectedRegionIndex = 0;
  bool _printBusy = false;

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
  int? _syncedRevision;
  int? _lastObservedStoreId;

  @override
  void dispose() {
    _templateNameController.dispose();
    _customTitleArController.dispose();
    _customTitleEnController.dispose();
    _customHeaderNoteController.dispose();
    _customFooterNoteController.dispose();
    super.dispose();
  }

  void _syncControllersIfNeeded(DocumentDesignerLoaded loaded) {
    final template = loaded.activeTemplate;
    if (_syncedTemplateId == template.id &&
        _syncedRevision == loaded.formSyncRevision) {
      return;
    }
    _syncedTemplateId = template.id;
    _syncedRevision = loaded.formSyncRevision;
    _templateNameController.text = template.name;
    _customTitleArController.text = template.customDocumentTitleAr ?? '';
    _customTitleEnController.text = template.customDocumentTitleEn ?? '';
    _customHeaderNoteController.text = template.customHeaderNote ?? '';
    _customFooterNoteController.text = template.customFooterNote ?? '';
  }

  void _reloadIfStoreChanged(BuildContext context, StoreEntity? store) {
    if (widget.externalCubit || widget.storeOverride != null) return;
    final resolvedStoreId = DocumentLayoutHelper.resolveStoreId(store);
    if (_lastObservedStoreId == null) {
      _lastObservedStoreId = resolvedStoreId;
      return;
    }
    if (_lastObservedStoreId != resolvedStoreId) {
      _lastObservedStoreId = resolvedStoreId;
      final cubit = context.read<DocumentDesignerCubit>();
      final current = cubit.state;
      final currentType = current is DocumentDesignerLoaded
          ? current.selectedType
          : DocumentType.salesInvoice;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          cubit.load(storeId: resolvedStoreId, initialType: currentType);
        }
      });
    }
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
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final store = _readStore(context);
    _reloadIfStoreChanged(context, store);
    final canEdit = _resolveCanEdit(context, store);

    final body = Container(
      color: tokens['background']!,
      child: BlocBuilder<DocumentDesignerCubit, DocumentDesignerState>(
        builder: (context, state) {
          if (state is DocumentDesignerLoading ||
              state is DocumentDesignerInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is DocumentDesignerError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(BkSpace.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: BkIconSize.large,
                      color: tokens['danger']!,
                    ),
                    const SizedBox(height: BkSpace.sm),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: tokens['text']!),
                    ),
                    const SizedBox(height: BkSpace.md),
                    BkButton(
                      label: l10n.docDesignerRetry,
                      icon: Icons.refresh_rounded,
                      onPressed: () {
                        final storeId = DocumentLayoutHelper.resolveStoreId(
                          store,
                        );
                        context.read<DocumentDesignerCubit>().load(
                          storeId: storeId,
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          }

          final loaded = state as DocumentDesignerLoaded;
          _syncControllersIfNeeded(loaded);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!canEdit)
                _buildInfoBar(
                  tokens: tokens,
                  background: tokens['infoSurface']!,
                  foreground: tokens['info']!,
                  icon: Icons.visibility_outlined,
                  message: l10n.docDesignerReadOnlyNotice,
                ),
              if (loaded.actionError != null)
                _buildInfoBar(
                  tokens: tokens,
                  background: tokens['dangerSurface']!,
                  foreground: tokens['danger']!,
                  icon: Icons.error_outline_rounded,
                  message: loaded.actionError!,
                  onDismiss: () =>
                      context.read<DocumentDesignerCubit>().clearActionError(),
                ),
              _buildCommandBar(context, loaded, canEdit, tokens),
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
                            child: _buildEditorPane(
                              context,
                              loaded,
                              canEdit,
                              tokens,
                            ),
                          ),
                          Container(
                            width: BkBorderWidth.hairline,
                            color: tokens['border']!,
                          ),
                          Expanded(
                            flex: 6,
                            child: _buildPreviewPane(
                              context,
                              loaded,
                              store,
                              tokens,
                            ),
                          ),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Expanded(
                          flex: 5,
                          child: _buildEditorPane(
                            context,
                            loaded,
                            canEdit,
                            tokens,
                          ),
                        ),
                        Container(
                          height: BkBorderWidth.hairline,
                          color: tokens['border']!,
                        ),
                        Expanded(
                          flex: 5,
                          child: _buildPreviewPane(
                            context,
                            loaded,
                            store,
                            tokens,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: tokens['background']!,
      appBar: AppBar(
        toolbarHeight: 52,
        backgroundColor: tokens['surface']!,
        foregroundColor: tokens['text']!,
        surfaceTintColor: Colors.transparent,
        elevation: BkElevation.flat,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(BkBorderWidth.hairline),
          child: Container(
            height: BkBorderWidth.hairline,
            color: tokens['border']!,
          ),
        ),
        title: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(BkRadius.sm),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.design_services_outlined,
                size: BkIconSize.small + 2,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(width: BkSpace.sm),
            Expanded(
              child: Text(
                l10n.docDesignerTitle,
                style: TextStyle(
                  fontSize: BkFontSize.body,
                  fontWeight: FontWeight.w600,
                  color: tokens['text']!,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: body,
    );
  }

  Widget _buildInfoBar({
    required Map<String, Color> tokens,
    required Color background,
    required Color foreground,
    required IconData icon,
    required String message,
    VoidCallback? onDismiss,
  }) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: BkSpace.lg,
        vertical: BkSpace.sm,
      ),
      decoration: BoxDecoration(
        color: background,
        border: Border(
          bottom: BorderSide(
            color: tokens['border']!,
            width: BkBorderWidth.hairline,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: BkIconSize.small + 2, color: foreground),
          const SizedBox(width: BkSpace.sm),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: BkFontSize.small,
                fontWeight: FontWeight.w500,
                color: foreground,
              ),
            ),
          ),
          if (onDismiss != null)
            IconButton(
              icon: Icon(Icons.close_rounded, size: 18, color: foreground),
              visualDensity: VisualDensity.compact,
              onPressed: onDismiss,
            ),
        ],
      ),
    );
  }

  Widget _buildCommandBar(
    BuildContext context,
    DocumentDesignerLoaded state,
    bool canEdit,
    Map<String, Color> tokens,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DocumentDesignerCubit>();
    final enabledTypes = DocumentTypeRegistry.enabledTypes;
    final templates = state.templatesForSelectedType;
    final templateIdsKey = templates
        .map((t) => '${t.id}:${t.isDefault}')
        .join(',');

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: BkSpace.lg,
        vertical: BkSpace.sm + 2,
      ),
      decoration: BoxDecoration(
        color: tokens['surface']!,
        border: Border(
          bottom: BorderSide(
            color: tokens['border']!,
            width: BkBorderWidth.hairline,
          ),
        ),
      ),
      child: Wrap(
        spacing: BkSpace.sm,
        runSpacing: BkSpace.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 240,
            child: DropdownButtonFormField<DocumentType>(
              key: ValueKey('doc_type_${state.selectedType.key}'),
              initialValue: state.selectedType,
              isDense: true,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.docDesignerDocType,
                contentPadding: const EdgeInsetsDirectional.symmetric(
                  horizontal: BkSpace.md,
                  vertical: BkSpace.sm + 2,
                ),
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
                  cubit.selectDocumentType(val);
                }
              },
            ),
          ),
          SizedBox(
            width: 260,
            child: DropdownButtonFormField<String>(
              key: ValueKey(
                'doc_tpl_${state.selectedType.key}_${state.activeTemplate.id}_$templateIdsKey',
              ),
              initialValue: state.activeTemplate.id,
              isDense: true,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.docDesignerTemplate,
                contentPadding: const EdgeInsetsDirectional.symmetric(
                  horizontal: BkSpace.md,
                  vertical: BkSpace.sm + 2,
                ),
              ),
              items: templates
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
              loading: state.isSaving,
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
              onPressed: state.isSaving
                  ? null
                  : () => _promptDuplicate(context, state),
            ),
            if (!state.activeTemplate.isDefault)
              BkButton(
                label: l10n.docDesignerSetDefault,
                variant: BkButtonVariant.secondary,
                icon: Icons.star_outline_rounded,
                onPressed: state.isSaving
                    ? null
                    : cubit.setActiveAsStoreDefault,
              ),
            if (!state.activeTemplate.isSystemTemplate)
              IconButton(
                tooltip: l10n.docDesignerDeleteTemplate,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: tokens['danger']!,
                ),
                onPressed: state.isSaving
                    ? null
                    : () => _confirmDelete(context, cubit),
              ),
            IconButton(
              tooltip: l10n.docDesignerResetDefaults,
              icon: Icon(Icons.restore_rounded, color: tokens['muted']!),
              onPressed: state.isSaving
                  ? null
                  : () => _confirmResetDefaults(context, cubit),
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
    Map<String, Color> tokens,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final cubit = context.read<DocumentDesignerCubit>();
    final template = state.activeTemplate;

    final regionTabs = [
      FluentRegionTabItem(
        id: 'sections',
        label: l10n.docDesignerTabSections,
        icon: Icons.view_agenda_outlined,
        selectedIcon: Icons.view_agenda_rounded,
        badgeCount: template.sections.where((s) => s.visible).length,
      ),
      FluentRegionTabItem(
        id: 'header',
        label: l10n.docDesignerTabHeader,
        icon: Icons.article_outlined,
        selectedIcon: Icons.article_rounded,
        badgeCount: template.headerElements.where((e) => e.visible).length,
      ),
      FluentRegionTabItem(
        id: 'product_name',
        label: l10n.docDesignerTabProductName,
        icon: Icons.label_outline_rounded,
        selectedIcon: Icons.label_rounded,
        badgeCount: template.productNameComposition.fields.length,
      ),
      FluentRegionTabItem(
        id: 'columns',
        label: l10n.docDesignerTabColumns,
        icon: Icons.view_column_outlined,
        selectedIcon: Icons.view_column_rounded,
        badgeCount: template.columns.where((c) => c.visible).length,
      ),
      FluentRegionTabItem(
        id: 'financial',
        label: l10n.docDesignerTabFinancial,
        icon: Icons.calculate_outlined,
        selectedIcon: Icons.calculate_rounded,
        badgeCount: template.financialFields.where((f) => f.visible).length,
      ),
      FluentRegionTabItem(
        id: 'footer',
        label: l10n.docDesignerTabFooter,
        icon: Icons.notes_outlined,
        selectedIcon: Icons.notes_rounded,
        badgeCount: template.footerElements.where((f) => f.visible).length,
      ),
      FluentRegionTabItem(
        id: 'printer',
        label: l10n.docDesignerTabPrinter,
        icon: Icons.print_outlined,
        selectedIcon: Icons.print_rounded,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FluentRegionTabBar(
          tabs: regionTabs,
          selectedIndex: _selectedRegionIndex,
          onSelected: (index) => setState(() => _selectedRegionIndex = index),
        ),
        Expanded(
          child: IndexedStack(
            index: _selectedRegionIndex,
            children: [
              // 0. Sections & general template properties
              _buildSectionsRegion(
                context: context,
                l10n: l10n,
                tokens: tokens,
                isArabic: isArabic,
                template: template,
                canEdit: canEdit,
                cubit: cubit,
              ),
              // 1. Header & Party Info
              _buildHeaderRegion(
                context: context,
                l10n: l10n,
                tokens: tokens,
                isArabic: isArabic,
                template: template,
                canEdit: canEdit,
                cubit: cubit,
              ),
              // 2. Product Name Composer
              ProductNameComposerPanel(
                composition: template.productNameComposition,
                canEdit: canEdit,
                onChanged: cubit.updateProductNameComposition,
              ),
              // 3. Columns Editor
              ColumnsEditorPanel(
                templateId: template.id,
                syncRevision: state.formSyncRevision,
                documentType: state.selectedType,
                columns: template.columns,
                canEdit: canEdit,
                onUpdateColumn: cubit.updateColumn,
                onReorder: cubit.reorderColumns,
              ),
              // 4. Financial Summary Editor
              _buildFinancialRegion(
                l10n: l10n,
                tokens: tokens,
                isArabic: isArabic,
                template: template,
                canEdit: canEdit,
                cubit: cubit,
              ),
              // 5. Footer Editor
              _buildFooterRegion(
                l10n: l10n,
                tokens: tokens,
                isArabic: isArabic,
                template: template,
                canEdit: canEdit,
                cubit: cubit,
              ),
              // 6. Workstation & Printer Binding (always editable locally)
              WorkstationPrinterPanel(
                documentType: state.selectedType,
                templatesForType: state.templatesForSelectedType,
                printerConfigs: state.printerConfigs,
                availableOsPrinters: state.availableOsPrinters,
                boundTemplateId:
                    state.bindingForSelectedType?.templateId ??
                    state.activeTemplate.id,
                activePrinterConfig: state.activePrinterConfig,
                onDraftPrinterChanged: cubit.setPreviewPrinterDraft,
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

  Widget _buildSectionsRegion({
    required BuildContext context,
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required bool isArabic,
    required DocumentTemplate template,
    required bool canEdit,
    required DocumentDesignerCubit cubit,
  }) {
    return ListView(
      padding: const EdgeInsetsDirectional.all(BkSpace.lg),
      children: [
        _FluentRegionCard(
          tokens: tokens,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _templateNameController,
                enabled: canEdit,
                decoration: InputDecoration(
                  labelText: l10n.docDesignerTemplateName,
                  isDense: true,
                ),
                onChanged: (val) =>
                    cubit.updateDraft(template.copyWith(name: val)),
              ),
              const SizedBox(height: BkSpace.xs),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  l10n.docDesignerCompactLayout,
                  style: TextStyle(
                    fontSize: BkFontSize.small,
                    color: tokens['text']!,
                  ),
                ),
                value: template.compactLayout,
                onChanged: canEdit
                    ? (val) => cubit.updateDraft(
                        template.copyWith(compactLayout: val),
                      )
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: BkSpace.md),
        _FluentRegionCard(
          tokens: tokens,
          subtitle: l10n.docDesignerSectionsOrderHint,
          child: ReorderableListView.builder(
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
              return _FluentReorderSwitchRow(
                key: ValueKey(section.type.key),
                tokens: tokens,
                label: DocumentDesignerLabels.sectionLabel(
                  section.type,
                  isArabic: isArabic,
                ),
                value: section.visible,
                onChanged: canEdit
                    ? (val) => cubit.toggleSectionVisibility(section.type, val)
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderRegion({
    required BuildContext context,
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required bool isArabic,
    required DocumentTemplate template,
    required bool canEdit,
    required DocumentDesignerCubit cubit,
  }) {
    return ListView(
      padding: const EdgeInsetsDirectional.all(BkSpace.lg),
      children: [
        _FluentRegionCard(
          tokens: tokens,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _customTitleArController,
                enabled: canEdit,
                decoration: InputDecoration(
                  labelText: l10n.docDesignerCustomTitleAr,
                  isDense: true,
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
                  isDense: true,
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
                  isDense: true,
                ),
                onChanged: (val) => cubit.updateDraft(
                  val.trim().isEmpty
                      ? template.copyWith(clearCustomHeaderNote: true)
                      : template.copyWith(customHeaderNote: val),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: BkSpace.md),
        _FluentRegionCard(
          tokens: tokens,
          subtitle: l10n.docDesignerHeaderElementsHint,
          child: ReorderableListView.builder(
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
              return _FluentReorderSwitchRow(
                key: ValueKey(item.element.key),
                tokens: tokens,
                label: DocumentDesignerLabels.headerElementLabel(
                  item.element,
                  isArabic: isArabic,
                ),
                value: item.visible,
                onChanged: canEdit
                    ? (val) => cubit.toggleHeaderElement(item.element, val)
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFinancialRegion({
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required bool isArabic,
    required DocumentTemplate template,
    required bool canEdit,
    required DocumentDesignerCubit cubit,
  }) {
    return ListView(
      padding: const EdgeInsetsDirectional.all(BkSpace.lg),
      children: [
        _FluentRegionCard(
          tokens: tokens,
          subtitle: l10n.docDesignerFinancialFieldsHint,
          child: ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: canEdit,
            itemCount: template.financialFields.length,
            onReorderItem: (oldIndex, newIndex) {
              if (!canEdit) return;
              cubit.reorderFinancialFields(oldIndex, newIndex);
            },
            itemBuilder: (context, index) {
              final item = template.financialFields[index];
              return _FluentReorderSwitchRow(
                key: ValueKey(item.field.key),
                tokens: tokens,
                label: DocumentDesignerLabels.financialFieldLabel(
                  item.field,
                  isArabic: isArabic,
                ),
                value: item.visible,
                onChanged: canEdit
                    ? (val) => cubit.toggleFinancialField(item.field, val)
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFooterRegion({
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required bool isArabic,
    required DocumentTemplate template,
    required bool canEdit,
    required DocumentDesignerCubit cubit,
  }) {
    return ListView(
      padding: const EdgeInsetsDirectional.all(BkSpace.lg),
      children: [
        _FluentRegionCard(
          tokens: tokens,
          child: TextField(
            controller: _customFooterNoteController,
            enabled: canEdit,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: l10n.docDesignerCustomFooterNote,
              isDense: true,
            ),
            onChanged: (val) => cubit.updateDraft(
              val.trim().isEmpty
                  ? template.copyWith(clearCustomFooterNote: true)
                  : template.copyWith(customFooterNote: val),
            ),
          ),
        ),
        const SizedBox(height: BkSpace.md),
        _FluentRegionCard(
          tokens: tokens,
          subtitle: l10n.docDesignerFooterElementsHint,
          child: ReorderableListView.builder(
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
              return _FluentReorderSwitchRow(
                key: ValueKey(item.element.key),
                tokens: tokens,
                label: DocumentDesignerLabels.footerElementLabel(
                  item.element,
                  isArabic: isArabic,
                ),
                value: item.visible,
                onChanged: canEdit
                    ? (val) => cubit.toggleFooterElement(item.element, val)
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewPane(
    BuildContext context,
    DocumentDesignerLoaded state,
    StoreEntity? store,
    Map<String, Color> tokens,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final previewPrinter = state.effectivePreviewPrinterConfig;
    final sampleDoc = SampleDocumentFactory.create(
      documentType: state.selectedType,
      store: store,
      isArabic: isArabic,
    );

    return Container(
      color: tokens['surfaceAlt']!,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 46,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: BkSpace.lg,
            ),
            decoration: BoxDecoration(
              color: tokens['surface']!,
              border: Border(
                bottom: BorderSide(
                  color: tokens['border']!,
                  width: BkBorderWidth.hairline,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.preview_outlined,
                  size: BkIconSize.small + 2,
                  color: tokens['muted']!,
                ),
                const SizedBox(width: BkSpace.xs),
                Text(
                  l10n.docDesignerLivePreview,
                  style: TextStyle(
                    fontSize: BkFontSize.small,
                    fontWeight: FontWeight.w600,
                    color: tokens['text']!,
                  ),
                ),
                const SizedBox(width: BkSpace.sm),
                BkBadge(
                  label: DocumentDesignerLabels.paperSizeLabel(
                    previewPrinter.paperSize,
                    isArabic: isArabic,
                  ),
                  tone: BkTone.info,
                ),
                const Spacer(),
                if (widget.printService != null) ...[
                  TextButton.icon(
                    onPressed: _printBusy
                        ? null
                        : () async {
                            setState(() => _printBusy = true);
                            try {
                              await widget.printService!.printDocument(
                                document: sampleDoc,
                                template: state.activeTemplate,
                                printerConfig: previewPrinter,
                                isArabic: isArabic,
                              );
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(l10n.docDesignerPrintFailed),
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) setState(() => _printBusy = false);
                            }
                          },
                    icon: const Icon(Icons.print_outlined, size: 18),
                    label: Text(l10n.docDesignerPrint),
                  ),
                  const SizedBox(width: BkSpace.xs),
                  TextButton.icon(
                    onPressed: _printBusy
                        ? null
                        : () async {
                            setState(() => _printBusy = true);
                            try {
                              final path = await widget.printService!
                                  .exportPdfToFile(
                                    document: sampleDoc,
                                    template: state.activeTemplate,
                                    printerConfig: previewPrinter,
                                    isArabic: isArabic,
                                  );
                              if (path != null && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(l10n.docDesignerPdfExported),
                                  ),
                                );
                              }
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(l10n.docDesignerPrintFailed),
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) setState(() => _printBusy = false);
                            }
                          },
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: Text(l10n.docDesignerExportPdf),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(BkSpace.xl),
              child: DocumentPreviewWidget(
                document: sampleDoc,
                template: state.activeTemplate,
                printerConfig: previewPrinter,
                forceArabic: isArabic,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    DocumentDesignerCubit cubit,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.docDesignerConfirmDeleteTitle),
        content: Text(l10n.docDesignerConfirmDeleteMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.docDesignerDeleteTemplate),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await cubit.deleteActiveTemplate();
    }
  }

  Future<void> _confirmResetDefaults(
    BuildContext context,
    DocumentDesignerCubit cubit,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.docDesignerConfirmResetTitle),
        content: Text(l10n.docDesignerConfirmResetMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.docDesignerResetDefaults),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await cubit.resetSelectedTypeDefaults();
    }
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
      await context.read<DocumentDesignerCubit>().duplicateActiveTemplate(
        newName,
      );
    }
  }
}

class _FluentRegionCard extends StatelessWidget {
  final Map<String, Color> tokens;
  final String? subtitle;
  final Widget child;

  const _FluentRegionCard({
    required this.tokens,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: tokens['surface']!,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.md),
        side: BorderSide(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(BkSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (subtitle != null) ...[
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: BkFontSize.caption,
                  color: tokens['muted']!,
                ),
              ),
              const SizedBox(height: BkSpace.sm),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

class _FluentReorderSwitchRow extends StatelessWidget {
  final Map<String, Color> tokens;
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _FluentReorderSwitchRow({
    super.key,
    required this.tokens,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: BkSpace.xs),
      child: Material(
        color: tokens['background']!,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.sm),
          side: BorderSide(
            color: tokens['border']!,
            width: BkBorderWidth.hairline,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: SwitchListTile(
          dense: true,
          contentPadding: const EdgeInsetsDirectional.symmetric(
            horizontal: BkSpace.sm,
          ),
          secondary: Icon(
            Icons.drag_indicator_rounded,
            size: BkIconSize.small + 2,
            color: tokens['muted']!,
          ),
          title: Text(
            label,
            style: TextStyle(
              fontSize: BkFontSize.small,
              fontWeight: FontWeight.w500,
              color: tokens['text']!,
            ),
          ),
          value: value,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
