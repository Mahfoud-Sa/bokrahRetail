import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/features/categories/domain/entities/category_entity.dart';
import 'package:bokrah_retailer/app/features/departments/domain/entities/department_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/barcoders/data/services/barcodes_service.dart';
import 'package:bokrah_retailer/app/features/barcoders/domain/entities/barcode_entity.dart';
import 'package:bokrah_retailer/app/features/categories/data/services/categories_service.dart';
import 'package:bokrah_retailer/app/features/departments/data/services/departments_service.dart';
import 'package:bokrah_retailer/app/features/items/data/services/item_ai_autofill_service.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_ai_suggestion.dart';
import 'package:bokrah_retailer/app/features/items/domain/services/local_item_autofill_engine.dart';
import 'package:bokrah_retailer/app/features/items/domain/usecases/item_catalog_importer.dart';
import 'package:bokrah_retailer/app/features/items/presentation/widgets/item_editor_section_navigation.dart';
import 'package:bokrah_retailer/app/features/companies/presentation/bloc/companies_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/repositories/unit_repository.dart';
import 'package:bokrah_retailer/app/features/units/domain/services/unit_engine.dart';
import 'package:bokrah_retailer/app/features/units/domain/usecases/unit_usecases.dart';
import 'package:bokrah_retailer/app/features/units/data/datasources/unit_local_datasource.dart';
import 'package:bokrah_retailer/app/features/units/data/repositories/unit_repository_impl.dart';

import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';

class AddItemPage extends StatefulWidget {
  final ItemEntity? item;
  final int? initialDepartmentId;
  final int? initialCategoryId;
  final Future<({String name, Uint8List bytes})?> Function()? importFilePicker;
  final Future<String?> Function(Uint8List bytes, String defaultFileName)?
  importTemplateSaver;

  const AddItemPage({
    super.key,
    this.item,
    this.initialDepartmentId,
    this.initialCategoryId,
    this.importFilePicker,
    this.importTemplateSaver,
  });

  @override
  State<AddItemPage> createState() => _AddItemPageState();
}

class _AddItemPageState extends State<AddItemPage> {
  final _formKey = GlobalKey<FormState>();
  final _editorScrollController = ScrollController();
  final _nameFocusNode = FocusNode();
  final _editorSectionKeys = List.generate(10, (_) => GlobalKey());
  int _selectedEditorSection = 0;
  final ItemsService _itemsService = ItemsService();
  final BarcodesService _barcodesService = BarcodesService();
  final DepartmentsService _departmentsService =
      singelton.isRegistered<DepartmentsService>()
      ? singelton<DepartmentsService>()
      : DepartmentsService();
  final CategoriesService _categoriesService = CategoriesService();
  final ItemAiAutofillService _aiAutofillService =
      singelton.isRegistered<ItemAiAutofillService>()
      ? singelton<ItemAiAutofillService>()
      : ItemAiAutofillService();

  // Basic Information
  late final TextEditingController _nameController;
  late final TextEditingController _subnameController;
  late ItemUsageStatus _usageStatus;

  // Media
  late final TextEditingController _mainImageController;
  List<String> _subImages = [];
  late final TextEditingController _videoController;

  // Brand, Company, Year
  late final TextEditingController _companyController;
  late final TextEditingController _brandController;
  late final TextEditingController _manufactureYearController;

  // Descriptions
  late final TextEditingController _shortDescriptionController;
  late final TextEditingController _fullDescriptionController;

  List<DepartmentEntity> _departments = [];
  int? _selectedDepartmentId;
  List<CategoryEntity> _categories = [];
  int? _selectedCategoryId;
  int? _selectedCompanyId;
  List<BarcodeEntity> _allBarcodes = [];
  Set<int> _selectedBarcodeIds = {};
  List<String> _popularNames = [];
  List<String> _colors = [];
  List<String> _advantages = [];
  String _baseUnitName = 'حبة';
  List<UnitEntity> _units = [];
  bool _isLoading = false;
  bool _isAutoFilling = false;
  bool _isImporting = false;
  double? _importedSellPrice;
  double? _importedPurchasePrice;
  int? _importedQuantity;

  @override
  void initState() {
    super.initState();
    final item = widget.item;

    _nameController = TextEditingController(text: item?.name ?? '');
    _subnameController = TextEditingController(
      text: item?.effectiveSubname ?? '',
    );
    _usageStatus = item?.usageStatus ?? ItemUsageStatus.newItem;

    _mainImageController = TextEditingController(
      text: item?.effectiveMainImage ?? '',
    );
    _subImages = List.from(item?.effectiveSubImages ?? []);
    _videoController = TextEditingController(text: item?.video ?? '');

    _companyController = TextEditingController(
      text: item?.effectiveCompany ?? '',
    );
    _brandController = TextEditingController(text: item?.brand ?? '');
    _manufactureYearController = TextEditingController(
      text: item?.manufactureYear != null
          ? item!.manufactureYear.toString()
          : '',
    );

    _shortDescriptionController = TextEditingController(
      text: item?.shortDescription ?? '',
    );
    _fullDescriptionController = TextEditingController(
      text: item?.effectiveFullDescription ?? '',
    );

    _selectedDepartmentId =
        item?.effectiveDepartmentId ?? widget.initialDepartmentId;
    _selectedCategoryId = item?.effectiveCategoryId ?? widget.initialCategoryId;
    _popularNames = List.from(item?.popularNames ?? const []);
    _colors = List.from(item?.effectiveColors ?? const []);
    _advantages = List.from(item?.advantages ?? const []);
    _baseUnitName = item?.baseUnitName ?? 'حبة';

    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final companiesLoad = context
          .read<CompaniesCubit>()
          .loadCompanyDirectory();
      final departments = await _departmentsService.getAllDepartments();
      final categories = await _categoriesService.getAllCategories();
      final allBarcodes = await _barcodesService.getAllBarcodes();
      final linkedBarcodeIds = widget.item?.id != null
          ? (await _barcodesService.getBarcodeIdsByItem(
              widget.item!.id!,
            )).toSet()
          : <int>{};
      final loadedUnits = await _loadUnitsForItem();
      await companiesLoad;

      if (!mounted) return;
      final existingCompany = widget.item == null
          ? null
          : context
                .read<CompaniesCubit>()
                .state
                .companies
                .where(
                  (company) =>
                      company.matchesName(widget.item!.effectiveCompany ?? ''),
                )
                .firstOrNull;
      setState(() {
        _departments = departments;
        _categories = categories;
        _allBarcodes = allBarcodes;
        _selectedBarcodeIds = linkedBarcodeIds;
        _units = loadedUnits;
        final loadedBase = loadedUnits
            .where((u) => u.isItemBaseUnit)
            .firstOrNull;
        if (widget.item == null && loadedBase != null) {
          _baseUnitName = loadedBase.name;
        }
        _selectedCompanyId = existingCompany?.id;
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<UnitRepository> _resolveUnitRepository() async {
    if (singelton.isRegistered<UnitRepository>()) {
      return singelton<UnitRepository>();
    }
    final prefs = await SharedPreferences.getInstance();
    return UnitRepositoryImpl(
      localDataSource: UnitLocalDataSourceImpl(sharedPreferences: prefs),
    );
  }

  Future<List<UnitEntity>> _loadUnitsForItem() async {
    try {
      final unitRepo = await _resolveUnitRepository();
      if (widget.item != null && widget.item!.id != null) {
        final getUnitsByItemId = GetUnitsByItemIdUseCase(unitRepo);
        return await getUnitsByItemId(widget.item!.id!);
      }
      final systemUnits = await GetSystemUnitsUseCase(unitRepo)();
      final defaultBase = systemUnits.where((u) => u.isBaseUnit).firstOrNull;
      if (defaultBase != null) {
        return [
          UnitEntity(
            name: defaultBase.name,
            symbol: defaultBase.symbol,
            measurementId: defaultBase.measurementId,
            factor: 1.0,
            itemId: 0,
            isItemBaseUnit: true,
            sourceUnitId: defaultBase.id,
          ),
        ];
      }
      return const [
        UnitEntity(
          name: 'حبة',
          symbol: 'pcs',
          factor: 1.0,
          itemId: 0,
          isItemBaseUnit: true,
        ),
      ];
    } catch (_) {
      if (widget.item != null && widget.item!.id != null) return [];
      return const [
        UnitEntity(
          name: 'حبة',
          symbol: 'pcs',
          factor: 1.0,
          itemId: 0,
          isItemBaseUnit: true,
        ),
      ];
    }
  }

  @override
  void dispose() {
    _editorScrollController.dispose();
    _nameFocusNode.dispose();
    _nameController.dispose();
    _subnameController.dispose();
    _mainImageController.dispose();
    _videoController.dispose();
    _companyController.dispose();
    _brandController.dispose();
    _manufactureYearController.dispose();
    _shortDescriptionController.dispose();
    _fullDescriptionController.dispose();
    super.dispose();
  }

  Future<void> _quickAddDepartment() async {
    final newDept = await QuickAddDepartmentDialog.show(
      context,
      departmentsService: _departmentsService,
    );
    if (newDept != null) {
      final all = await _departmentsService.getAllDepartments();
      if (!mounted) return;
      setState(() {
        _departments = all;
        _selectedDepartmentId = newDept.id;
      });
    }
  }

  Future<void> _quickAddCategory() async {
    final newCat = await QuickAddCategoryDialog.show(
      context,
      categoriesService: _categoriesService,
      categories: _categories,
      defaultParentId: _selectedCategoryId,
    );
    if (newCat != null) {
      final all = await _categoriesService.getAllCategories();
      if (!mounted) return;
      setState(() {
        _categories = all;
        _selectedCategoryId = newCat.id;
      });
    }
  }

  void _openCategoryTreePicker() {
    CategoryTreePickerSheet.show(
      context,
      categories: _categories,
      selectedCategoryId: _selectedCategoryId,
      categoriesService: _categoriesService,
      onSelected: (val) {
        setState(() => _selectedCategoryId = val);
      },
    );
  }

  Future<void> _saveItem({bool saveAndNew = false}) async {
    if (!await AppAccessGuard.requireStore(
      context: context,
      returnRoute: '/add-item',
    )) {
      return;
    }
    if (!mounted) return;

    if (!_formKey.currentState!.validate()) return;

    final effectiveBaseUnit = _baseUnitName.trim().isEmpty
        ? 'حبة'
        : _baseUnitName.trim();

    setState(() => _isLoading = true);

    final itemToSave = ItemEntity(
      id: widget.item?.id,
      name: _nameController.text.trim(),
      subname: _subnameController.text.trim().isEmpty
          ? null
          : _subnameController.text.trim(),
      popularNames: _popularNames,
      usageStatus: _usageStatus,
      mainImage: _mainImageController.text.trim().isEmpty
          ? null
          : _mainImageController.text.trim(),
      subImages: _subImages,
      video: _videoController.text.trim().isEmpty
          ? null
          : _videoController.text.trim(),
      company: _selectedCompanyId == null
          ? (_companyController.text.trim().isEmpty
                ? null
                : _companyController.text.trim())
          : (context
                    .read<CompaniesCubit>()
                    .state
                    .companies
                    .where((company) => company.id == _selectedCompanyId)
                    .firstOrNull
                    ?.localizedName(
                      Localizations.localeOf(context).languageCode == 'ar',
                    ) ??
                (_companyController.text.trim().isEmpty
                    ? null
                    : _companyController.text.trim())),
      brand: _brandController.text.trim().isEmpty
          ? null
          : _brandController.text.trim(),
      manufactureYear: int.tryParse(_manufactureYearController.text.trim()),
      shortDescription: _shortDescriptionController.text.trim().isEmpty
          ? null
          : _shortDescriptionController.text.trim(),
      fullDescription: _fullDescriptionController.text.trim().isEmpty
          ? null
          : _fullDescriptionController.text.trim(),
      sellPrice: _importedSellPrice ?? widget.item?.sellPrice ?? 0.0,
      purchasePrice:
          _importedPurchasePrice ?? widget.item?.purchasePrice ?? 0.0,
      quantity: _importedQuantity ?? widget.item?.quantity ?? 0,
      baseUnitName: effectiveBaseUnit,
      color: _colors.isNotEmpty ? _colors.first : null,
      colors: _colors,
      size: widget.item?.size,
      qrCode: widget.item?.qrCode,
      departmentId: _selectedDepartmentId,
      categoryId: _selectedCategoryId,
      warehouseId: widget.item?.warehouseId,
      barcodes: _allBarcodes
          .where((b) => b.id != null && _selectedBarcodeIds.contains(b.id))
          .map((b) => b.code)
          .toList(),
      advantages: _advantages,
      createdAt: widget.item?.createdAt,
    );

    ItemEntity? savedItem;
    bool itemSuccess = false;

    if (widget.item != null) {
      itemSuccess = await _itemsService.updateItem(itemToSave);
      savedItem = itemToSave;
    } else {
      savedItem = await _itemsService.saveItem(itemToSave);
      itemSuccess = savedItem != null;
    }

    if (itemSuccess && savedItem != null) {
      final rawUnits = _units.isEmpty
          ? [
              UnitEntity(
                name: effectiveBaseUnit,
                factor: 1.0,
                itemId: savedItem.id!,
                isItemBaseUnit: true,
              ),
            ]
          : _units;
      final normalizedUnits = UnitEngine.resolveChain(rawUnits).map((u) {
        return u.isItemBaseUnit ? u.copyWith(name: effectiveBaseUnit) : u;
      }).toList();
      final unitsToSave = normalizedUnits.map((u) {
        return u.copyWith(
          itemId: savedItem!.id!,
          factor: roundUnitValue(u.factor),
        );
      }).toList();

      final unitRepo = await _resolveUnitRepository();
      final saveUnits = SaveUnitsUseCase(unitRepo);

      await saveUnits(unitsToSave);
      await _barcodesService.syncBarcodesForItem(
        savedItem.id!,
        _selectedBarcodeIds,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.item != null ? 'تم التحديث بنجاح' : 'تم الحفظ بنجاح',
          ),
          backgroundColor: AppTheme.success,
        ),
      );
      if (saveAndNew && widget.item == null) {
        await _resetForNewItem();
      } else {
        Navigator.pop(context, true);
      }
    } else {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('حدث خطأ أثناء حفظ العنصر'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  Future<void> _resetForNewItem() async {
    final freshUnits = await _loadUnitsForItem();
    if (!mounted) return;
    setState(() {
      _nameController.clear();
      _subnameController.clear();
      _usageStatus = ItemUsageStatus.newItem;
      _mainImageController.clear();
      _subImages = [];
      _videoController.clear();
      _companyController.clear();
      _brandController.clear();
      _manufactureYearController.clear();
      _shortDescriptionController.clear();
      _fullDescriptionController.clear();
      _selectedDepartmentId = null;
      _selectedCategoryId = null;
      _selectedCompanyId = null;
      _selectedBarcodeIds = {};
      _popularNames = [];
      _colors = [];
      _advantages = [];
      _baseUnitName = 'حبة';
      _units = freshUnits;
      _importedSellPrice = null;
      _importedPurchasePrice = null;
      _importedQuantity = null;
    });
    _formKey.currentState?.reset();
    _editorScrollController.jumpTo(0);
    _nameFocusNode.requestFocus();
  }

  bool _handleEditorScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    var nearestIndex = _selectedEditorSection;
    var nearestDistance = double.infinity;
    for (var i = 0; i < _editorSectionKeys.length; i++) {
      final sectionContext = _editorSectionKeys[i].currentContext;
      final renderObject = sectionContext?.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.hasSize) continue;
      final top = renderObject.localToGlobal(Offset.zero).dy;
      if (top >= kToolbarHeight + 12 && top < nearestDistance) {
        nearestDistance = top;
        nearestIndex = i;
      }
    }
    if (nearestIndex != _selectedEditorSection && mounted) {
      setState(() => _selectedEditorSection = nearestIndex);
    }
    return false;
  }

  Future<void> _addNewCompany() async {
    final cubit = context.read<CompaniesCubit>();
    final existingIds = cubit.state.companies
        .map((company) => company.id)
        .whereType<int>()
        .toSet();
    final added = await context.push<bool>('/add-company');
    if (added != true || !mounted) return;

    await cubit.loadCompanyDirectory();
    if (!mounted) return;

    final newCompanies = cubit.state.companies
        .where(
          (company) => company.id != null && !existingIds.contains(company.id),
        )
        .toList();
    if (newCompanies.isEmpty) return;

    final newCompany = newCompanies.last;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    setState(() {
      _selectedCompanyId = newCompany.id;
      _companyController.text = newCompany.localizedName(isArabic);
    });
  }

  ItemAiConfig _resolveAiConfig() {
    try {
      return context.read<SettingsCubit>().state.aiConfig;
    } catch (_) {
      return const ItemAiConfig();
    }
  }

  Set<ItemAiField> _computeEmptyFields() {
    final empty = <ItemAiField>{};
    if (_subnameController.text.trim().isEmpty) empty.add(ItemAiField.subname);
    if (_usageStatus == ItemUsageStatus.newItem && widget.item == null) {
      empty.add(ItemAiField.usageStatus);
    }
    if (_popularNames.isEmpty) empty.add(ItemAiField.popularNames);
    if (_selectedDepartmentId == null) empty.add(ItemAiField.department);
    if (_selectedCategoryId == null) empty.add(ItemAiField.category);
    if (_selectedCompanyId == null && _companyController.text.trim().isEmpty) {
      empty.add(ItemAiField.company);
    }
    if (_brandController.text.trim().isEmpty) empty.add(ItemAiField.brand);
    if (_manufactureYearController.text.trim().isEmpty) {
      empty.add(ItemAiField.manufactureYear);
    }
    if (_shortDescriptionController.text.trim().isEmpty) {
      empty.add(ItemAiField.shortDescription);
    }
    if (_fullDescriptionController.text.trim().isEmpty) {
      empty.add(ItemAiField.fullDescription);
    }
    final hasExtraUnits = _units.any((u) => !u.isItemBaseUnit);
    if (!hasExtraUnits &&
        (_baseUnitName.trim().isEmpty || _baseUnitName.trim() == 'حبة')) {
      empty.add(ItemAiField.units);
    }
    if (_colors.isEmpty) empty.add(ItemAiField.colors);
    if (_advantages.isEmpty) empty.add(ItemAiField.advantages);
    return empty;
  }

  _AddItemFormSnapshot _captureSnapshot() {
    return _AddItemFormSnapshot(
      name: _nameController.text,
      subname: _subnameController.text,
      usageStatus: _usageStatus,
      popularNames: List<String>.from(_popularNames),
      departmentId: _selectedDepartmentId,
      categoryId: _selectedCategoryId,
      companyId: _selectedCompanyId,
      companyText: _companyController.text,
      brand: _brandController.text,
      manufactureYear: _manufactureYearController.text,
      shortDescription: _shortDescriptionController.text,
      fullDescription: _fullDescriptionController.text,
      baseUnitName: _baseUnitName,
      units: List<UnitEntity>.from(_units),
      colors: List<String>.from(_colors),
      advantages: List<String>.from(_advantages),
      selectedBarcodeIds: Set<int>.from(_selectedBarcodeIds),
      sellPrice: _importedSellPrice,
      purchasePrice: _importedPurchasePrice,
      quantity: _importedQuantity,
    );
  }

  void _restoreSnapshot(_AddItemFormSnapshot snapshot) {
    setState(() {
      _nameController.text = snapshot.name;
      _subnameController.text = snapshot.subname;
      _usageStatus = snapshot.usageStatus;
      _popularNames = List<String>.from(snapshot.popularNames);
      _selectedDepartmentId = snapshot.departmentId;
      _selectedCategoryId = snapshot.categoryId;
      _selectedCompanyId = snapshot.companyId;
      _companyController.text = snapshot.companyText;
      _brandController.text = snapshot.brand;
      _manufactureYearController.text = snapshot.manufactureYear;
      _shortDescriptionController.text = snapshot.shortDescription;
      _fullDescriptionController.text = snapshot.fullDescription;
      _baseUnitName = snapshot.baseUnitName;
      _units = List<UnitEntity>.from(snapshot.units);
      _colors = List<String>.from(snapshot.colors);
      _advantages = List<String>.from(snapshot.advantages);
      _selectedBarcodeIds = Set<int>.from(snapshot.selectedBarcodeIds);
      _importedSellPrice = snapshot.sellPrice;
      _importedPurchasePrice = snapshot.purchasePrice;
      _importedQuantity = snapshot.quantity;
    });
  }

  Future<({String name, Uint8List bytes})?> _pickImportFile() async {
    if (widget.importFilePicker != null) {
      return widget.importFilePicker!();
    }
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx', 'csv', 'tsv', 'txt', 'json'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return null;
    final file = picked.files.first;
    Uint8List? bytes = file.bytes;
    if (bytes == null && file.path != null) {
      bytes = await File(file.path!).readAsBytes();
    }
    if (bytes == null) return null;
    return (name: file.name, bytes: bytes);
  }

  Future<void> _importFromFile() async {
    if (_isLoading || _isImporting) return;
    final l10n = AppLocalizations.of(context)!;

    ({String name, Uint8List bytes})? picked;
    try {
      picked = await _pickImportFile();
    } catch (_) {
      if (!mounted) return;
      _showImportErrorSnack(l10n.itemImportErrorReadFailed);
      return;
    }

    if (picked == null || !mounted) return;

    final companies = context.read<CompaniesCubit>().state.companies;
    const importer = ItemCatalogImporter();
    final result = importer.parseBytesByExtension(
      fileName: picked.name,
      bytes: picked.bytes,
      departments: _departments,
      categories: _categories,
      companies: companies,
      defaultBaseUnit: _baseUnitName.trim().isEmpty ? 'حبة' : _baseUnitName,
    );

    await _handleImportResult(sourceLabel: picked.name, result: result);
  }

  Future<void> _importFromPaste() async {
    if (_isLoading || _isImporting) return;
    final l10n = AppLocalizations.of(context)!;

    final pasted = await ItemPasteImportDialog.show(context);
    if (!mounted || pasted == null || pasted.trim().isEmpty) return;

    final companies = context.read<CompaniesCubit>().state.companies;
    const importer = ItemCatalogImporter();
    final result = importer.parsePastedText(
      text: pasted,
      departments: _departments,
      categories: _categories,
      companies: companies,
      defaultBaseUnit: _baseUnitName.trim().isEmpty ? 'حبة' : _baseUnitName,
    );

    await _handleImportResult(
      sourceLabel: l10n.itemImportPasteButton,
      result: result,
    );
  }

  Future<void> _importFromExistingItem() async {
    if (_isLoading || _isImporting) return;
    setState(() => _isImporting = true);
    List<ItemEntity> catalogItems = const [];
    try {
      catalogItems = await _itemsService.getAllItems();
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
    if (!mounted) return;

    final selected = await ExistingItemPickerDialog.show(
      context,
      items: catalogItems,
    );
    if (!mounted || selected == null) return;

    List<UnitEntity> loadedUnits = const [];
    if (selected.id != null) {
      try {
        final unitRepo = await _resolveUnitRepository();
        loadedUnits = await GetUnitsByItemIdUseCase(unitRepo)(selected.id!);
      } catch (_) {}
    }
    if (!mounted) return;

    final clonedUnits = loadedUnits.isEmpty
        ? LocalItemAutofillEngine.buildUnitsFromSuggestion(
            ItemAiSuggestion(baseUnitName: selected.baseUnitName),
            fallbackBaseUnit: selected.baseUnitName,
          )
        : UnitEngine.resolveChain(
            loadedUnits.map((u) => u.copyWith(itemId: 0)).toList(),
          );

    final matchedCompany = selected.effectiveCompany == null
        ? null
        : context
              .read<CompaniesCubit>()
              .state
              .companies
              .where((c) => c.matchesName(selected.effectiveCompany!))
              .firstOrNull;

    await _applyDraftToForm(
      item: selected,
      companyId: matchedCompany?.id,
      units: clonedUnits,
      barcodeCodes: selected.barcodes,
    );
  }

  Future<void> _downloadImportTemplate(ItemImportTemplateType type) async {
    if (_isLoading || _isImporting) return;
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    List<ItemEntity> sampleItems = const [];
    try {
      sampleItems = await _itemsService.getAllItems();
    } catch (_) {}
    if (!mounted) return;

    const importer = ItemCatalogImporter();
    final (
      Uint8List bytes,
      String defaultFileName,
      String ext,
    ) = switch (type) {
      ItemImportTemplateType.excel => (
        importer.generateExcelTemplateBytes(
          isArabic: isArabic,
          sampleItems: sampleItems,
        ),
        'items_import_template.xlsx',
        'xlsx',
      ),
      ItemImportTemplateType.csv => (
        importer.generateCsvTemplateBytes(
          isArabic: isArabic,
          sampleItems: sampleItems,
        ),
        'items_import_template.csv',
        'csv',
      ),
      ItemImportTemplateType.json => (
        Uint8List.fromList(
          utf8.encode(
            importer.generateJsonTemplateString(
              isArabic: isArabic,
              sampleItems: sampleItems,
            ),
          ),
        ),
        'items_import_template.json',
        'json',
      ),
    };

    try {
      String? savedPath;
      if (widget.importTemplateSaver != null) {
        savedPath = await widget.importTemplateSaver!(bytes, defaultFileName);
      } else {
        final outputPath = await FilePicker.platform.saveFile(
          dialogTitle: l10n.itemImportDownloadTemplateButton,
          fileName: defaultFileName,
          type: FileType.custom,
          allowedExtensions: [ext],
        );
        if (outputPath != null && outputPath.trim().isNotEmpty) {
          final normalizedPath = outputPath.toLowerCase().endsWith('.$ext')
              ? outputPath
              : '$outputPath.$ext';
          await File(normalizedPath).writeAsBytes(bytes, flush: true);
          savedPath = normalizedPath;
        }
      }
      if (!mounted) return;
      if (savedPath != null && savedPath.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.itemImportTemplateSaved),
            backgroundColor: AppTheme.success,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      _showImportErrorSnack(l10n.itemImportTemplateSaveFailed);
    }
  }

  Future<void> _handleImportResult({
    required String sourceLabel,
    required ItemImportResult result,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    if (result.hasError) {
      final msg = switch (result.error!) {
        ItemImportError.invalidFile => l10n.itemImportErrorInvalidFile,
        ItemImportError.emptyFile => l10n.itemImportErrorEmptyFile,
        ItemImportError.missingColumns => l10n.itemImportErrorMissingColumns,
      };
      _showImportErrorSnack(msg);
      return;
    }

    final decision = await ItemImportDialog.show(
      context,
      sourceLabel: sourceLabel,
      result: result,
    );
    if (!mounted || decision == null || decision.selectedRows.isEmpty) return;

    if (decision.action == ItemImportAction.fillForm) {
      final row = decision.selectedRows.first;
      final item = row.item;
      if (item == null) return;
      final units = LocalItemAutofillEngine.buildUnitsFromSuggestion(
        ItemAiSuggestion(
          baseUnitName: item.baseUnitName,
          extraUnits: row.extraUnits,
        ),
        fallbackBaseUnit: item.baseUnitName,
        itemId: widget.item?.id ?? 0,
      );
      await _applyDraftToForm(
        item: item,
        companyId: row.companyId,
        units: units,
        barcodeCodes: row.barcodes,
      );
      return;
    }

    await _bulkSaveImportedRows(decision.selectedRows);
  }

  Future<void> _applyDraftToForm({
    required ItemEntity item,
    int? companyId,
    required List<UnitEntity> units,
    required List<String> barcodeCodes,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final previous = _captureSnapshot();
    final barcodeIds = await _ensureAndGetBarcodeIds(barcodeCodes);
    if (!mounted) return;

    setState(() {
      _nameController.text = item.name;
      _subnameController.text = item.effectiveSubname ?? '';
      _usageStatus = item.usageStatus;
      _popularNames = List<String>.from(item.popularNames);
      _selectedDepartmentId = item.departmentId;
      _selectedCategoryId = item.categoryId;
      _selectedCompanyId = companyId;
      _companyController.text = item.effectiveCompany ?? '';
      _brandController.text = item.brand ?? '';
      _manufactureYearController.text = item.manufactureYear?.toString() ?? '';
      _shortDescriptionController.text = item.shortDescription ?? '';
      _fullDescriptionController.text = item.effectiveFullDescription ?? '';
      _baseUnitName = item.baseUnitName;
      _units = units;
      _colors = List<String>.from(item.effectiveColors);
      _advantages = List<String>.from(item.advantages);
      if (barcodeIds.isNotEmpty) {
        _selectedBarcodeIds = barcodeIds;
      }
      _importedSellPrice = item.sellPrice > 0 ? item.sellPrice : null;
      _importedPurchasePrice = item.purchasePrice > 0
          ? item.purchasePrice
          : null;
      _importedQuantity = item.quantity > 0 ? item.quantity : null;
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.itemImportFormFilledSuccess),
          backgroundColor: AppTheme.success,
          action: SnackBarAction(
            label: l10n.aiAutoFillUndo,
            textColor: Colors.white,
            onPressed: () {
              if (!mounted) return;
              _restoreSnapshot(previous);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.itemImportFormFilledUndone)),
              );
            },
          ),
        ),
      );
  }

  Future<Set<int>> _ensureAndGetBarcodeIds(List<String> codes) async {
    if (codes.isEmpty) return {};
    final ids = <int>{};
    var catalogChanged = false;

    for (final raw in codes) {
      final code = raw.trim();
      if (code.isEmpty) continue;
      final existing = _allBarcodes.where((b) => b.code == code).firstOrNull;
      if (existing?.id != null) {
        ids.add(existing!.id!);
        continue;
      }
      final created = BarcodeEntity(
        id: DateTime.now().microsecondsSinceEpoch,
        code: code,
      );
      final ok = await _barcodesService.saveBarcode(created);
      if (ok) {
        catalogChanged = true;
      }
    }

    if (catalogChanged) {
      final reloaded = await _barcodesService.getAllBarcodes();
      if (mounted) {
        setState(() => _allBarcodes = reloaded);
      } else {
        _allBarcodes = reloaded;
      }
      for (final raw in codes) {
        final match = _allBarcodes
            .where((b) => b.code == raw.trim())
            .firstOrNull;
        if (match?.id != null) ids.add(match!.id!);
      }
    }

    return ids;
  }

  Future<void> _bulkSaveImportedRows(List<ItemImportRow> rows) async {
    if (!await AppAccessGuard.requireStore(
      context: context,
      returnRoute: '/add-item',
    )) {
      return;
    }
    if (!mounted) return;

    final l10n = AppLocalizations.of(context)!;
    setState(() => _isImporting = true);
    var savedCount = 0;

    try {
      final unitRepo = await _resolveUnitRepository();
      final saveUnits = SaveUnitsUseCase(unitRepo);

      for (final row in rows) {
        final draft = row.item;
        if (draft == null) continue;
        final savedItem = await _itemsService.saveItem(draft);
        if (savedItem?.id == null) continue;

        final itemId = savedItem!.id!;
        final units = LocalItemAutofillEngine.buildUnitsFromSuggestion(
          ItemAiSuggestion(
            baseUnitName: draft.baseUnitName,
            extraUnits: row.extraUnits,
          ),
          fallbackBaseUnit: draft.baseUnitName,
          itemId: itemId,
        );
        await saveUnits(
          units
              .map(
                (u) => u.copyWith(
                  itemId: itemId,
                  factor: roundUnitValue(u.factor),
                ),
              )
              .toList(),
        );

        final barcodeIds = await _ensureAndGetBarcodeIds(row.barcodes);
        if (barcodeIds.isNotEmpty) {
          await _barcodesService.syncBarcodesForItem(itemId, barcodeIds);
        }
        savedCount++;
      }
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }

    if (!mounted) return;
    if (savedCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${l10n.itemImportBulkSuccessPrefix} $savedCount'),
          backgroundColor: AppTheme.success,
        ),
      );
      Navigator.pop(context, true);
    } else {
      _showImportErrorSnack(l10n.itemImportBulkFailed);
    }
  }

  void _showImportErrorSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppTheme.error),
    );
  }

  Future<void> _runAiAutoFill() async {
    final l10n = AppLocalizations.of(context)!;
    final itemName = _nameController.text.trim();
    if (itemName.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.aiAutoFillEnterNameFirst)));
      return;
    }

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final companies = context.read<CompaniesCubit>().state.companies;
    final aiConfig = _resolveAiConfig();

    setState(() => _isAutoFilling = true);
    ItemAiSuggestion suggestion;
    try {
      suggestion = await _aiAutofillService.suggestItem(
        itemName: itemName,
        config: aiConfig,
        isArabic: isArabic,
        departments: _departments,
        categories: _categories,
        companies: companies,
      );
    } finally {
      if (mounted) {
        setState(() => _isAutoFilling = false);
      }
    }

    if (!mounted || suggestion.isEmpty) return;

    final deptLabel = suggestion.departmentId == null
        ? null
        : _departments
              .where((d) => d.id == suggestion.departmentId)
              .firstOrNull
              ?.name;
    final catLabel = suggestion.categoryId == null
        ? null
        : _categoriesService.getCategoryPath(
            suggestion.categoryId!,
            _categories,
          );
    final compLabel = suggestion.companyId != null
        ? companies
              .where((c) => c.id == suggestion.companyId)
              .firstOrNull
              ?.localizedName(isArabic)
        : suggestion.companyName;

    final selectedFields = await ItemAiSuggestionDialog.show(
      context,
      suggestion: suggestion,
      emptyFields: _computeEmptyFields(),
      departmentLabel: deptLabel,
      categoryLabel: catLabel,
      companyLabel: compLabel,
      onConfigureAi: () {
        if (!mounted) return;
        AiSettingsDialog.show(context);
      },
    );

    if (!mounted || selectedFields == null || selectedFields.isEmpty) return;

    final previous = _captureSnapshot();

    setState(() {
      if (selectedFields.contains(ItemAiField.subname) &&
          suggestion.subname != null) {
        _subnameController.text = suggestion.subname!;
      }
      if (selectedFields.contains(ItemAiField.usageStatus) &&
          suggestion.usageStatus != null) {
        _usageStatus = suggestion.usageStatus!;
      }
      if (selectedFields.contains(ItemAiField.popularNames) &&
          suggestion.popularNames.isNotEmpty) {
        _popularNames = List<String>.from(suggestion.popularNames);
      }
      if (selectedFields.contains(ItemAiField.department) &&
          suggestion.departmentId != null) {
        _selectedDepartmentId = suggestion.departmentId;
      }
      if (selectedFields.contains(ItemAiField.category) &&
          suggestion.categoryId != null) {
        _selectedCategoryId = suggestion.categoryId;
      }
      if (selectedFields.contains(ItemAiField.company)) {
        if (suggestion.companyId != null) {
          _selectedCompanyId = suggestion.companyId;
          _companyController.text = compLabel ?? '';
        } else if (suggestion.companyName != null &&
            suggestion.companyName!.trim().isNotEmpty) {
          _selectedCompanyId = null;
          _companyController.text = suggestion.companyName!.trim();
        }
      }
      if (selectedFields.contains(ItemAiField.brand) &&
          suggestion.brand != null) {
        _brandController.text = suggestion.brand!;
      }
      if (selectedFields.contains(ItemAiField.manufactureYear) &&
          suggestion.manufactureYear != null) {
        _manufactureYearController.text = suggestion.manufactureYear.toString();
      }
      if (selectedFields.contains(ItemAiField.shortDescription) &&
          suggestion.shortDescription != null) {
        _shortDescriptionController.text = suggestion.shortDescription!;
      }
      if (selectedFields.contains(ItemAiField.fullDescription) &&
          suggestion.fullDescription != null) {
        _fullDescriptionController.text = suggestion.fullDescription!;
      }
      if (selectedFields.contains(ItemAiField.units) &&
          suggestion.baseUnitName != null &&
          suggestion.baseUnitName!.trim().isNotEmpty) {
        _baseUnitName = suggestion.baseUnitName!.trim();
        _units = LocalItemAutofillEngine.buildUnitsFromSuggestion(
          suggestion,
          fallbackBaseUnit: _baseUnitName,
          itemId: widget.item?.id ?? 0,
        );
      }
      if (selectedFields.contains(ItemAiField.colors) &&
          suggestion.colors.isNotEmpty) {
        _colors = List<String>.from(suggestion.colors);
      }
      if (selectedFields.contains(ItemAiField.advantages) &&
          suggestion.advantages.isNotEmpty) {
        _advantages = List<String>.from(suggestion.advantages);
      }
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.aiAutoFillAppliedSuccess),
          backgroundColor: AppTheme.success,
          action: SnackBarAction(
            label: l10n.aiAutoFillUndo,
            textColor: Colors.white,
            onPressed: () {
              if (!mounted) return;
              _restoreSnapshot(previous);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l10n.aiAutoFillUndone)));
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final companiesState = context.watch<CompaniesCubit>().state;
    final companies = companiesState.companies;
    final isEditing = widget.item != null;
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? l10n.itemEditorEditTitle : l10n.itemEditorAddTitle,
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        actions: MediaQuery.sizeOf(context).width < 560
            ? [
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else
                  IconButton(
                    key: const ValueKey('item_editor_header_save'),
                    tooltip: isEditing
                        ? l10n.itemEditorSaveChanges
                        : l10n.itemEditorSave,
                    onPressed: () => _saveItem(),
                    icon: const Icon(Icons.check),
                  ),
                if (!isEditing)
                  PopupMenuButton<String>(
                    tooltip: l10n.aiSettingsConfigureButton,
                    onSelected: (value) {
                      if (value == 'save_new') {
                        _saveItem(saveAndNew: true);
                      } else if (value == 'ai_settings') {
                        AiSettingsDialog.show(context);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'save_new',
                        child: Text(l10n.saveAndNew),
                      ),
                      PopupMenuItem(
                        value: 'ai_settings',
                        child: Text(l10n.aiSettingsConfigureButton),
                      ),
                    ],
                  )
                else
                  PopupMenuButton<String>(
                    tooltip: l10n.aiSettingsConfigureButton,
                    onSelected: (_) => AiSettingsDialog.show(context),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'ai_settings',
                        child: Text(l10n.aiSettingsConfigureButton),
                      ),
                    ],
                  ),
              ]
            : [
                if (_isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.0),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: FilledButton.icon(
                      key: const ValueKey('item_editor_header_save'),
                      onPressed: () => _saveItem(),
                      icon: const Icon(Icons.check, size: 18),
                      label: Text(
                        isEditing
                            ? l10n.itemEditorSaveChanges
                            : l10n.itemEditorSave,
                      ),
                    ),
                  ),
                  if (!isEditing)
                    TextButton.icon(
                      key: const ValueKey('item_editor_header_save_new'),
                      onPressed: () => _saveItem(saveAndNew: true),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.saveAndNew),
                    ),
                  PopupMenuButton<String>(
                    tooltip: l10n.aiSettingsConfigureButton,
                    onSelected: (value) {
                      if (value == 'ai_settings') {
                        AiSettingsDialog.show(context);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'ai_settings',
                        child: Text(l10n.aiSettingsConfigureButton),
                      ),
                    ],
                  ),
                ],
              ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final sectionNavigation = ItemEditorSectionNavigation(
            selectedIndex: _selectedEditorSection,
            compact: constraints.maxWidth < 900 || constraints.maxHeight < 720,
            labels: [
              l10n.itemEditorSectionBasic,
              l10n.itemEditorSectionPopularNames,
              l10n.itemEditorSectionClassification,
              l10n.itemEditorSectionMedia,
              l10n.itemEditorSectionCompany,
              l10n.itemEditorSectionDescriptions,
              l10n.itemEditorSectionUnits,
              l10n.itemEditorSectionColors,
              l10n.itemEditorSectionAdvantages,
              l10n.itemEditorSectionBarcodes,
            ],
            icons: const [
              Icons.info_outline,
              Icons.label_outline,
              Icons.account_tree_outlined,
              Icons.perm_media_outlined,
              Icons.business_outlined,
              Icons.notes_outlined,
              Icons.straighten_outlined,
              Icons.palette_outlined,
              Icons.star_outline,
              Icons.qr_code_2_outlined,
            ],
            onSelected: (index) {
              setState(() => _selectedEditorSection = index);
              final targetContext = _editorSectionKeys[index].currentContext;
              if (targetContext != null) {
                Scrollable.ensureVisible(
                  targetContext,
                  duration: const Duration(milliseconds: 250),
                  alignment: 0.05,
                );
              }
            },
          );
          final formContent = NotificationListener<ScrollNotification>(
            onNotification: _handleEditorScroll,
            child: SingleChildScrollView(
              controller: _editorScrollController,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Form(
                    key: _formKey,
                    child: ResponsiveFormGrid(
                      header: isEditing
                          ? null
                          : ItemImportBar(
                              isBusy: _isImporting || _isLoading,
                              onImportFromFile: _importFromFile,
                              onPasteImport: _importFromPaste,
                              onImportFromExisting: _importFromExistingItem,
                              onDownloadTemplate: _downloadImportTemplate,
                            ),
                      sections: [
                        // 1. Basic Info & Usage Status
                        FormSectionCard(
                          key: _editorSectionKeys[0],
                          title: l10n.itemEditorSectionBasic,
                          icon: Icons.info_outline,
                          children: [
                            AppFormTextField(
                              controller: _nameController,
                              focusNode: _nameFocusNode,
                              label: 'اسم العنصر *',
                              icon: Icons.title,
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'يرجى إدخال اسم العنصر'
                                  : null,
                            ),
                            const SizedBox(height: 10),
                            ItemAiAutofillBar(
                              isLoading: _isAutoFilling,
                              onAutoFill: _runAiAutoFill,
                            ),
                            const SizedBox(height: 12),
                            AppFormTextField(
                              controller: _subnameController,
                              label: 'الاسم الفرعي / الإضافي (Subname)',
                              icon: Icons.subtitles_outlined,
                              hintText: 'مثال: الإصدار الثاني / الطراز الفضي',
                            ),
                            const SizedBox(height: 16),
                            ItemUsageStatusSelector(
                              value: _usageStatus,
                              onChanged: (status) {
                                setState(() => _usageStatus = status);
                              },
                            ),
                          ],
                        ),

                        // 2. Popular / Public Names (Multiple)
                        FormSectionCard(
                          key: _editorSectionKeys[1],
                          title: l10n.itemPopularNamesSectionTitle,
                          icon: Icons.label_outline,
                          children: [
                            ItemPopularNamesSection(
                              popularNames: _popularNames,
                              onPopularNamesChanged: (updated) {
                                setState(() => _popularNames = updated);
                              },
                            ),
                          ],
                        ),

                        // 3. Department & Category Tree Classification
                        FormSectionCard(
                          key: _editorSectionKeys[2],
                          title: l10n.itemEditorSectionClassification,
                          icon: Icons.account_tree_outlined,
                          children: [
                            ItemDepartmentSelector(
                              departments: _departments,
                              selectedDepartmentId: _selectedDepartmentId,
                              onChanged: (val) {
                                setState(() => _selectedDepartmentId = val);
                              },
                              onQuickAdd: _quickAddDepartment,
                            ),
                            const SizedBox(height: 16),
                            const Divider(),
                            const SizedBox(height: 12),
                            ItemCategorySelector(
                              categories: _categories,
                              selectedCategoryId: _selectedCategoryId,
                              categoryPathBuilder: (id) => _categoriesService
                                  .getCategoryPath(id, _categories),
                              onChanged: (val) {
                                setState(() => _selectedCategoryId = val);
                              },
                              onBrowseTree: _openCategoryTreePicker,
                              onQuickAdd: _quickAddCategory,
                            ),
                          ],
                        ),

                        // 3. Media Section (Main Image, Subimages, Video)
                        FormSectionCard(
                          key: _editorSectionKeys[3],
                          title: l10n.itemEditorSectionMedia,
                          icon: Icons.perm_media_outlined,
                          children: [
                            ItemMediaSection(
                              mainImageController: _mainImageController,
                              subImages: _subImages,
                              onSubImagesChanged: (updated) {
                                setState(() => _subImages = updated);
                              },
                              videoController: _videoController,
                            ),
                          ],
                        ),

                        // 4. Manufacturer, Brand & Year
                        FormSectionCard(
                          key: _editorSectionKeys[4],
                          title: l10n.itemEditorSectionCompany,
                          icon: Icons.business_outlined,
                          children: [
                            ItemCompanyBrandSelector(
                              companies: companies,
                              selectedCompanyId: _selectedCompanyId,
                              isLoading: companiesState.isDirectoryLoading,
                              isRequired: !isEditing,
                              companyController: _companyController,
                              brandController: _brandController,
                              onCompanyChanged: (id) {
                                setState(() => _selectedCompanyId = id);
                              },
                              onAddCompany: _addNewCompany,
                            ),
                            const SizedBox(height: 12),
                            AppFormTextField(
                              controller: _manufactureYearController,
                              label: 'سنة الصنع (Manufacture Year)',
                              icon: Icons.calendar_today_outlined,
                              keyboardType: TextInputType.number,
                              hintText: 'مثال: 2024',
                              validator: (v) {
                                if (v != null && v.trim().isNotEmpty) {
                                  final year = int.tryParse(v.trim());
                                  if (year == null ||
                                      year < 1900 ||
                                      year > 2100) {
                                    return 'يرجى إدخال سنة صنع صالحة (مثال: 2024)';
                                  }
                                }
                                return null;
                              },
                            ),
                          ],
                        ),

                        // 5. Descriptions (Short and Full)
                        FormSectionCard(
                          key: _editorSectionKeys[5],
                          title: l10n.itemEditorSectionDescriptions,
                          icon: Icons.notes_outlined,
                          children: [
                            AppFormTextField(
                              controller: _shortDescriptionController,
                              label: 'الوصف المختصر (Short Description)',
                              icon: Icons.short_text,
                              maxLines: 2,
                              hintText:
                                  'ملخص موجز يظهر في القوائم السريعة والفواتير',
                            ),
                            const SizedBox(height: 12),
                            AppFormTextField(
                              controller: _fullDescriptionController,
                              label: 'الوصف الكامل (Full Description)',
                              icon: Icons.description_outlined,
                              maxLines: 4,
                              hintText:
                                  'شرح مفصل لكافة مواصفات العنصر وميزاته والضمان',
                            ),
                          ],
                        ),

                        // 6. Pricing, Stock & Units
                        FormSectionCard(
                          key: _editorSectionKeys[6],
                          title: l10n.itemEditorSectionUnits,
                          icon: Icons.price_change_outlined,
                          children: [
                            ItemUnitsSection(
                              baseUnitName: _baseUnitName,
                              onBaseUnitNameChanged: (name) {
                                setState(() => _baseUnitName = name);
                              },
                              units: _units,
                              itemId: widget.item?.id,
                              onUnitsChanged: (updated) {
                                setState(() => _units = updated);
                              },
                            ),
                          ],
                        ),

                        // 7. Colors (Multiple Colors)
                        FormSectionCard(
                          key: _editorSectionKeys[7],
                          title: l10n.itemColorsSectionTitle,
                          icon: Icons.palette_outlined,
                          children: [
                            ItemColorsSection(
                              colors: _colors,
                              onColorsChanged: (updated) {
                                setState(() => _colors = updated);
                              },
                            ),
                          ],
                        ),

                        // 8. Advantages
                        FormSectionCard(
                          key: _editorSectionKeys[8],
                          title: l10n.itemEditorSectionAdvantages,
                          icon: Icons.star_outline,
                          children: [
                            ItemAdvantagesSection(
                              advantages: _advantages,
                              onAdvantagesChanged: (updated) {
                                setState(() => _advantages = updated);
                              },
                            ),
                          ],
                        ),

                        // 8. Linked Barcodes (M:M)
                        FormSectionCard(
                          key: _editorSectionKeys[9],
                          title: l10n.itemEditorSectionBarcodes,
                          icon: Icons.qr_code_2_outlined,
                          children: [
                            ItemBarcodeLinksSelector(
                              availableBarcodes: _allBarcodes,
                              selectedBarcodeIds: _selectedBarcodeIds,
                              onSelectionChanged: (updated) {
                                setState(() => _selectedBarcodeIds = updated);
                              },
                              onCreateBarcode: (code, label) async {
                                final existing = _allBarcodes
                                    .where((b) => b.code == code)
                                    .firstOrNull;
                                if (existing != null) return existing;

                                final newBarcode = BarcodeEntity(
                                  id: DateTime.now().millisecondsSinceEpoch,
                                  code: code,
                                  label: label,
                                );
                                final ok = await _barcodesService.saveBarcode(
                                  newBarcode,
                                );
                                if (!ok) return null;
                                final reloaded = await _barcodesService
                                    .getAllBarcodes();
                                if (mounted) {
                                  setState(() => _allBarcodes = reloaded);
                                }
                                return reloaded
                                    .where((b) => b.code == code)
                                    .firstOrNull;
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          if (constraints.maxWidth < 900) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
                  child: sectionNavigation,
                ),
                Expanded(child: formContent),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 210, child: sectionNavigation),
              const VerticalDivider(width: 1),
              Expanded(child: formContent),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final saveNewButton = TextButton.icon(
              key: const ValueKey('item_editor_footer_save_new'),
              onPressed: _isLoading ? null : () => _saveItem(saveAndNew: true),
              icon: const Icon(Icons.add, size: 18),
              label: Text(l10n.saveAndNew),
            );
            final actions = FormActionBar(
              key: const ValueKey('item_editor_footer_actions'),
              isSubmitting: _isLoading,
              submitLabel: isEditing
                  ? l10n.itemEditorSaveChanges
                  : l10n.itemEditorSave,
              cancelLabel: l10n.cancel,
              onSubmit: () => _saveItem(),
              onCancel: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
            );

            return Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
              child: constraints.maxWidth < 560
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isEditing)
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: saveNewButton,
                          ),
                        actions,
                      ],
                    )
                  : Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [if (!isEditing) saveNewButton, actions],
                    ),
            );
          },
        ),
      ),
    );
  }
}

class _AddItemFormSnapshot {
  final String name;
  final String subname;
  final ItemUsageStatus usageStatus;
  final List<String> popularNames;
  final int? departmentId;
  final int? categoryId;
  final int? companyId;
  final String companyText;
  final String brand;
  final String manufactureYear;
  final String shortDescription;
  final String fullDescription;
  final String baseUnitName;
  final List<UnitEntity> units;
  final List<String> colors;
  final List<String> advantages;
  final Set<int> selectedBarcodeIds;
  final double? sellPrice;
  final double? purchasePrice;
  final int? quantity;

  const _AddItemFormSnapshot({
    required this.name,
    required this.subname,
    required this.usageStatus,
    required this.popularNames,
    required this.departmentId,
    required this.categoryId,
    required this.companyId,
    required this.companyText,
    required this.brand,
    required this.manufactureYear,
    required this.shortDescription,
    required this.fullDescription,
    required this.baseUnitName,
    required this.units,
    required this.colors,
    required this.advantages,
    required this.selectedBarcodeIds,
    this.sellPrice,
    this.purchasePrice,
    this.quantity,
  });
}
