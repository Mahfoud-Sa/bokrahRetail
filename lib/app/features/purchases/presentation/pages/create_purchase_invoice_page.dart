import 'dart:io';

import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_cubit.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/line_item_product_snapshot.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/items/presentation/widgets/barcode_scanner_dialog.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_calculator.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_excel_importer.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/widgets/purchase_excel_import_dialog.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/repositories/suppliers_repository.dart';
import 'package:bokrah_retailer/app/features/suppliers/presentation/supplier_access.dart';
import 'package:bokrah_retailer/app/features/suppliers/presentation/widgets/add_edit_supplier_dialog.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/repositories/unit_repository.dart';
import 'package:bokrah_retailer/app/features/units/domain/usecases/unit_usecases.dart';
import 'package:bokrah_retailer/app/features/users/presentation/cubits/session_cubit.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/repositories/warehouse_repository.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// File payload returned when picking an Excel workbook for purchase import.
class PurchaseExcelPickedFile {
  final String name;
  final Uint8List bytes;

  const PurchaseExcelPickedFile({required this.name, required this.bytes});
}

class CreatePurchaseInvoicePage extends StatefulWidget {
  final ItemsService? itemsService;
  final WarehouseRepository? warehouseRepository;
  final CreatePurchaseInvoiceUseCase? createUseCase;
  final UnitRepository? unitRepository;
  final SuppliersRepository? suppliersRepository;
  final Future<PurchaseExcelPickedFile?> Function()? excelFilePicker;
  final Future<String?> Function(Uint8List bytes, String defaultFileName)?
  excelTemplateSaver;

  const CreatePurchaseInvoicePage({
    super.key,
    this.itemsService,
    this.warehouseRepository,
    this.createUseCase,
    this.unitRepository,
    this.suppliersRepository,
    this.excelFilePicker,
    this.excelTemplateSaver,
  });

  @override
  State<CreatePurchaseInvoicePage> createState() =>
      _CreatePurchaseInvoicePageState();
}

class _CreatePurchaseInvoicePageState extends State<CreatePurchaseInvoicePage> {
  final _formKey = GlobalKey<FormState>();
  final _supplierFieldKey = GlobalKey<FormFieldState<SupplierEntity>>();
  final _supplierPhoneController = TextEditingController();
  final _supplierInvoiceController = TextEditingController();
  final _discountController = TextEditingController();
  final _notesController = TextEditingController();

  List<ItemEntity> _catalogItems = const [];
  List<WarehouseEntity> _warehouses = const [];
  List<SupplierEntity> _suppliers = const [];
  SupplierEntity? _selectedSupplier;
  Map<int, List<UnitEntity>> _unitsByItemId = const {};
  int? _selectedWarehouseId;
  PurchasePaymentStatus _paymentStatus = PurchasePaymentStatus.paid;
  String _currencyCode = 'YER';
  List<CurrencyEntity> _currencies = CurrencyEntity.defaultCurrencies;
  bool _showMoreDetails = false;
  bool _isLoading = true;
  bool _isSaving = false;

  final List<InvoiceGridRow> _rows = [];
  int _activeRowIndex = 0;

  ItemsService get _itemsService =>
      widget.itemsService ?? singelton<ItemsService>();
  WarehouseRepository get _warehouseRepo =>
      widget.warehouseRepository ?? singelton<WarehouseRepository>();
  CreatePurchaseInvoiceUseCase get _createUseCase =>
      widget.createUseCase ?? singelton<CreatePurchaseInvoiceUseCase>();
  UnitRepository? get _unitRepo =>
      widget.unitRepository ??
      (singelton.isRegistered<UnitRepository>()
          ? singelton<UnitRepository>()
          : null);
  SuppliersRepository? get _suppliersRepo =>
      widget.suppliersRepository ??
      (singelton.isRegistered<SuppliersRepository>()
          ? singelton<SuppliersRepository>()
          : null);

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _supplierPhoneController.dispose();
    _supplierInvoiceController.dispose();
    _discountController.dispose();
    _notesController.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    try {
      final currencyState = context.read<CurrencyCubit>().state;
      _currencies = currencyState.currencies;
      _currencyCode = currencyState.primaryCurrency.code;
    } catch (_) {}

    try {
      final storeState = context.read<StoreCubit>().state;
      if (storeState is StoreLoaded && storeState.hasStore) {
        if (_currencies.any(
          (c) => c.code == storeState.activeStore.currencyCode,
        )) {
          _currencyCode = storeState.activeStore.currencyCode;
        }
      }
    } catch (_) {}

    final items = await _itemsService.getAllItems();
    final allWarehouses = await _warehouseRepo.getAllWarehouses();
    final activeWarehouses = allWarehouses.where((w) => w.isActive).toList();

    final unitsByItem = <int, List<UnitEntity>>{};
    final unitRepo = _unitRepo;
    if (unitRepo != null) {
      try {
        final allUnits = await unitRepo.getAllUnits();
        final setItemBase = SetItemBaseUnitUseCase();
        for (final unit in allUnits) {
          if (!unit.isSystemUnit) {
            unitsByItem.putIfAbsent(unit.itemId, () => []).add(unit);
          }
        }
        for (final entry in unitsByItem.entries.toList()) {
          unitsByItem[entry.key] = setItemBase.ensureBaseUnit(entry.value);
        }
      } catch (_) {}
    }

    WarehouseEntity? defaultWarehouse;
    for (final w in activeWarehouses) {
      if (w.isDefault) {
        defaultWarehouse = w;
        break;
      }
    }
    defaultWarehouse ??= activeWarehouses.isNotEmpty
        ? activeWarehouses.first
        : null;

    List<SupplierEntity> activeSuppliers = const [];
    final suppliersRepo = _suppliersRepo;
    if (suppliersRepo != null) {
      try {
        final allSuppliers = await suppliersRepo.getAllSuppliers();
        activeSuppliers = allSuppliers.where((s) => s.isActive).toList();
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _catalogItems = items;
      _warehouses = activeWarehouses;
      _suppliers = activeSuppliers;
      _unitsByItemId = unitsByItem;
      _selectedWarehouseId = defaultWarehouse?.id;
      if (_rows.isEmpty) {
        _rows.add(InvoiceGridRow());
        _activeRowIndex = 0;
      }
      _isLoading = false;
    });

    // Auto-focus Item Name of the initial empty row on screen load.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _rows.isEmpty) return;
      _rows.first.itemFocus.requestFocus();
    });
  }

  double get _discount =>
      double.tryParse(_discountController.text.trim()) ?? 0.0;

  PurchaseInvoiceLineEntity? _toPurchaseLine(InvoiceGridRow row) {
    final selectedItem = row.item;
    if (selectedItem == null) return null;
    return PurchaseInvoiceLineEntity(
      itemId: selectedItem.id ?? 0,
      itemName: selectedItem.name,
      quantity: row.quantity,
      unitCost: row.unitPrice,
      updatedSellPrice: row.sellPrice > 0 ? row.sellPrice : null,
      barcode: selectedItem.barcodes.isNotEmpty
          ? selectedItem.barcodes.first
          : selectedItem.qrCode,
      unitSnapshot: row.createUnitSnapshot(),
      productSnapshot: LineItemProductSnapshot.fromItem(selectedItem),
    );
  }

  List<PurchaseInvoiceLineEntity> get _validLines => _rows
      .map(_toPurchaseLine)
      .whereType<PurchaseInvoiceLineEntity>()
      .toList(growable: false);

  PurchaseTotals get _totals => PurchaseCalculator.calculate(
    lines: _validLines,
    discount: _discount,
    isTaxEnabled: false,
    taxRate: 0.0,
  );

  String? _readOperatorName() {
    try {
      return context.read<SessionCubit>().state.currentOperator?.name;
    } catch (_) {
      return null;
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final tokens = BkThemeTokens.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? tokens['danger'] : null,
      ),
    );
  }

  void _focusRowItem(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || index < 0 || index >= _rows.length) return;
      _rows[index].itemFocus.requestFocus();
    });
  }

  void _commitRow(int index) {
    if (index < 0 || index >= _rows.length) return;

    // If the next row already exists and is empty, jump straight to it.
    if (index + 1 < _rows.length && _rows[index + 1].isEmpty) {
      setState(() => _activeRowIndex = index + 1);
      _focusRowItem(index + 1);
      return;
    }

    // If committing the last row (or inserting below), ensure a trailing empty row.
    final nextIndex = _rows.length;
    setState(() {
      _rows.add(InvoiceGridRow());
      _activeRowIndex = nextIndex;
    });
    _focusRowItem(nextIndex);
  }

  void _addRow() {
    if (_rows.isNotEmpty && _rows.last.isEmpty) {
      final lastIndex = _rows.length - 1;
      setState(() => _activeRowIndex = lastIndex);
      _focusRowItem(lastIndex);
      return;
    }

    final nextIndex = _rows.length;
    setState(() {
      _rows.add(InvoiceGridRow());
      _activeRowIndex = nextIndex;
    });
    _focusRowItem(nextIndex);
  }

  void _deleteRow(int index) {
    if (index < 0 || index >= _rows.length) return;
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
      if (_rows.isEmpty) {
        _rows.add(InvoiceGridRow());
      }
      _activeRowIndex = index.clamp(0, _rows.length - 1);
    });
    _focusRowItem(_activeRowIndex);
  }

  void _deleteActiveRow() {
    if (_isSaving || _rows.isEmpty) return;
    _deleteRow(_activeRowIndex.clamp(0, _rows.length - 1));
  }

  Future<String?> _openBarcodeScanner() async {
    return showDialog<String>(
      context: context,
      builder: (_) => const BarcodeScannerDialog(),
    );
  }

  Future<PurchaseExcelPickedFile?> _pickExcelFile() async {
    if (widget.excelFilePicker != null) {
      return widget.excelFilePicker!();
    }
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return null;
    final file = picked.files.first;
    Uint8List? bytes = file.bytes;
    if (bytes == null && file.path != null) {
      bytes = await File(file.path!).readAsBytes();
    }
    if (bytes == null) return null;
    return PurchaseExcelPickedFile(name: file.name, bytes: bytes);
  }

  Future<void> _importFromExcel() async {
    if (_isLoading || _isSaving) return;
    final l10n = AppLocalizations.of(context)!;

    PurchaseExcelPickedFile? picked;
    try {
      picked = await _pickExcelFile();
    } catch (_) {
      if (!mounted) return;
      _showSnack(l10n.purchaseExcelErrorReadFailed, isError: true);
      return;
    }

    if (picked == null || !mounted) return;

    const importer = PurchaseExcelImporter();
    final result = importer.parseBytes(
      bytes: picked.bytes,
      catalogItems: _catalogItems,
      unitsByItemId: _unitsByItemId,
    );

    if (result.hasError) {
      final errorMsg = switch (result.error!) {
        PurchaseExcelImportError.invalidFile =>
          l10n.purchaseExcelErrorInvalidFile,
        PurchaseExcelImportError.emptyFile => l10n.purchaseExcelErrorEmptyFile,
        PurchaseExcelImportError.missingColumns =>
          l10n.purchaseExcelErrorMissingColumns,
      };
      _showSnack(errorMsg, isError: true);
      return;
    }

    final hasExistingRows = _rows.any((r) => !r.isEmpty);
    final selection = await showDialog<PurchaseExcelImportSelection>(
      context: context,
      builder: (_) => PurchaseExcelImportDialog(
        fileName: picked!.name,
        result: result,
        currencyCode: _currencyCode,
        hasExistingRows: hasExistingRows,
      ),
    );

    if (!mounted || selection == null || selection.matchedRows.isEmpty) return;

    _applyImportedExcelRows(selection);
    _showSnack(l10n.purchaseExcelImportedSuccess);
  }

  void _applyImportedExcelRows(PurchaseExcelImportSelection selection) {
    setState(() {
      if (selection.replaceExisting) {
        for (final row in _rows) {
          row.dispose();
        }
        _rows.clear();
      } else {
        while (_rows.isNotEmpty && _rows.last.isEmpty) {
          _rows.removeLast().dispose();
        }
      }

      for (final parsed in selection.matchedRows) {
        final item = parsed.matchedItem;
        if (item == null) continue;
        final itemUnits = item.id != null
            ? (_unitsByItemId[item.id!] ?? const <UnitEntity>[])
            : const <UnitEntity>[];
        final row = InvoiceGridRow();
        row.selectItem(
          item,
          itemUnits,
          preferredUnit: parsed.matchedUnit,
          baseUnitPrice: item.purchasePrice,
        );
        if (parsed.quantity != null && parsed.quantity! > 0) {
          row.qtyController.text = parsed.quantity.toString();
        }
        if (parsed.unitCost != null) {
          row.priceController.text = parsed.unitCost!.toStringAsFixed(2);
        }
        _rows.add(row);
      }

      // Always keep a trailing empty row for quick continued entry.
      _rows.add(InvoiceGridRow());
      _activeRowIndex = _rows.length - 1;
    });
  }

  Future<void> _downloadExcelTemplate() async {
    if (_isLoading || _isSaving) return;
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    const importer = PurchaseExcelImporter();
    final bytes = importer.generateTemplateBytes(
      isArabic: isArabic,
      sampleItems: _catalogItems,
      unitsByItemId: _unitsByItemId,
    );
    const defaultFileName = 'purchase_invoice_template.xlsx';

    try {
      String? savedPath;
      if (widget.excelTemplateSaver != null) {
        savedPath = await widget.excelTemplateSaver!(bytes, defaultFileName);
      } else {
        final outputPath = await FilePicker.platform.saveFile(
          dialogTitle: l10n.purchaseDownloadTemplate,
          fileName: defaultFileName,
          type: FileType.custom,
          allowedExtensions: const ['xlsx'],
        );
        if (outputPath != null && outputPath.trim().isNotEmpty) {
          final normalizedPath = outputPath.toLowerCase().endsWith('.xlsx')
              ? outputPath
              : '$outputPath.xlsx';
          await File(normalizedPath).writeAsBytes(bytes, flush: true);
          savedPath = normalizedPath;
        }
      }

      if (!mounted) return;
      if (savedPath != null && savedPath.isNotEmpty) {
        _showSnack(l10n.purchaseExcelTemplateSaved);
      }
    } catch (_) {
      if (!mounted) return;
      _showSnack(l10n.purchaseExcelTemplateSaveFailed, isError: true);
    }
  }

  void _selectSupplier(SupplierEntity? supplier) {
    setState(() {
      _selectedSupplier = supplier;
      if (supplier != null &&
          supplier.phone != null &&
          supplier.phone!.isNotEmpty) {
        _supplierPhoneController.text = supplier.phone!;
      } else if (supplier == null) {
        _supplierPhoneController.clear();
      }
    });
    _supplierFieldKey.currentState?.didChange(supplier);
  }

  Future<void> _quickAddSupplier() async {
    final suppliersRepo = _suppliersRepo;
    if (suppliersRepo == null) return;

    final allowed = await SupplierAccess.requireManage(context);
    if (!allowed || !mounted) return;

    final draft = await showDialog<SupplierEntity>(
      context: context,
      builder: (_) => const AddEditSupplierDialog(),
    );
    if (draft == null || !mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final saved = await suppliersRepo.saveSupplier(draft);
    if (!mounted) return;

    if (saved == null) {
      _showSnack(l10n.supplierSaveFailed, isError: true);
      return;
    }

    setState(() {
      if (saved.isActive) {
        _suppliers = [saved, ..._suppliers];
      }
    });
    if (saved.isActive) {
      _selectSupplier(saved);
    }
    _showSnack(l10n.supplierSavedSuccess);
  }

  Future<void> _openSupplierPicker() async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final l10n = AppLocalizations.of(context)!;
    String query = '';
    var addNewRequested = false;

    final picked = await showDialog<SupplierEntity>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final filtered = _suppliers
              .where((s) => s.matches(query))
              .toList(growable: false);
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BkRadius.lg),
            ),
            title: Text(l10n.supplierSelectFromDirectory),
            content: SizedBox(
              width: 440,
              height: 360,
              child: Column(
                children: [
                  TextField(
                    key: const ValueKey('supplier_picker_search_field'),
                    autofocus: true,
                    onChanged: (value) => setDialogState(() => query = value),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: l10n.supplierSearchHint,
                      prefixIcon: const Icon(Icons.search, size: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(BkRadius.sm),
                      ),
                    ),
                  ),
                  const SizedBox(height: BkSpace.sm),
                  Expanded(
                    child: _suppliers.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.local_shipping_outlined,
                                  size: 40,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant
                                      .withValues(alpha: 0.5),
                                ),
                                const SizedBox(height: BkSpace.sm),
                                Text(
                                  l10n.supplierNoActiveSuppliers,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        : filtered.isEmpty
                        ? Center(child: Text(l10n.supplierNoMatches))
                        : ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final supplier = filtered[index];
                              final subtitleParts = <String>[
                                if (supplier.code != null &&
                                    supplier.code!.isNotEmpty)
                                  supplier.code!,
                                if (supplier.phone != null &&
                                    supplier.phone!.isNotEmpty)
                                  supplier.phone!,
                              ];
                              final isSelected =
                                  _selectedSupplier?.id == supplier.id;
                              return ListTile(
                                dense: true,
                                leading: Icon(
                                  isSelected
                                      ? Icons.check_circle_rounded
                                      : Icons.local_shipping_outlined,
                                  color: isSelected
                                      ? Theme.of(context).colorScheme.primary
                                      : null,
                                ),
                                title: Text(supplier.localizedName(isArabic)),
                                subtitle: subtitleParts.isNotEmpty
                                    ? Text(subtitleParts.join(' · '))
                                    : null,
                                selected: isSelected,
                                onTap: () =>
                                    Navigator.of(dialogCtx).pop(supplier),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              if (_suppliersRepo != null)
                TextButton.icon(
                  key: const ValueKey('picker_add_supplier_btn'),
                  onPressed: () {
                    addNewRequested = true;
                    Navigator.of(dialogCtx).pop();
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.supplierAddButton),
                ),
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: Text(l10n.cancel),
              ),
            ],
          );
        },
      ),
    );

    if (!mounted) return;
    if (addNewRequested) {
      await _quickAddSupplier();
      return;
    }
    if (picked == null) return;
    _selectSupplier(picked);
  }

  Future<void> _saveInvoice() async {
    if (_isSaving) return;
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    if (!_formKey.currentState!.validate()) return;

    final selectedSupplier = _selectedSupplier;
    if (selectedSupplier == null) {
      _showSnack(l10n.purchaseSupplierRequired, isError: true);
      return;
    }

    if (_selectedWarehouseId == null) {
      _showSnack(l10n.purchaseWarehouseRequired, isError: true);
      return;
    }

    // Ignore trailing / unselected empty rows; require at least one valid row.
    final nonEmptyRows = _rows
        .where((row) => !row.isEmpty)
        .toList(growable: false);
    if (nonEmptyRows.isEmpty) {
      _showSnack(l10n.purchaseMissingItemsError, isError: true);
      return;
    }

    final entities = nonEmptyRows
        .map(_toPurchaseLine)
        .whereType<PurchaseInvoiceLineEntity>()
        .toList(growable: false);

    for (final line in entities) {
      if (line.quantity <= 0 || line.unitCost < 0) {
        _showSnack(l10n.purchaseInvalidLineError, isError: true);
        return;
      }
    }

    final allowed = await AppAccessGuard.requireStore(
      context: context,
      returnRoute: '/purchases/new',
    );
    if (!allowed || !mounted) return;

    final warehouse = _warehouses.firstWhere(
      (w) => w.id == _selectedWarehouseId,
    );

    setState(() => _isSaving = true);

    final result = await _createUseCase(
      CreatePurchaseInvoiceParams(
        supplierId: selectedSupplier.id,
        supplierName: selectedSupplier.localizedName(isArabic),
        supplierPhone: _supplierPhoneController.text.trim(),
        supplierInvoiceNumber: _supplierInvoiceController.text.trim(),
        warehouseId: warehouse.id,
        warehouseName: warehouse.name,
        lines: entities,
        discount: _discount,
        isTaxEnabled: false,
        taxRate: 0.0,
        paymentStatus: _paymentStatus,
        currencyCode: _currencyCode,
        createdBy: _readOperatorName(),
        notes: _notesController.text.trim(),
      ),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (result.isSuccess && result.invoice != null) {
      _showSnack(l10n.purchaseSavedSuccess);
      Navigator.of(context).pop(result.invoice);
      return;
    }

    switch (result.failureCode) {
      case PurchaseInvoiceFailureCode.missingSupplier:
        _showSnack(l10n.purchaseSupplierNameRequired, isError: true);
      case PurchaseInvoiceFailureCode.missingWarehouse:
        _showSnack(l10n.purchaseWarehouseRequired, isError: true);
      case PurchaseInvoiceFailureCode.emptyItems:
        _showSnack(l10n.purchaseMissingItemsError, isError: true);
      case PurchaseInvoiceFailureCode.invalidLineItem:
        _showSnack(l10n.purchaseInvalidLineError, isError: true);
      default:
        _showSnack(l10n.purchaseSaveFailedError, isError: true);
    }
  }

  Widget _buildHeaderSection(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final activeCurrencies = _currencies.where((c) => c.isActive).toList();
    final currencyOptions = activeCurrencies.isNotEmpty
        ? activeCurrencies
        : CurrencyEntity.defaultCurrencies;
    final selectedCurrency = currencyOptions.any((c) => c.code == _currencyCode)
        ? _currencyCode
        : currencyOptions.first.code;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
        side: BorderSide(color: theme.dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: BkSpace.md,
          vertical: BkSpace.sm + 2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: BkSpace.sm,
              runSpacing: BkSpace.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 280,
                  child: FormField<SupplierEntity>(
                    key: _supplierFieldKey,
                    initialValue: _selectedSupplier,
                    validator: (v) =>
                        v == null ? l10n.purchaseSupplierRequired : null,
                    builder: (field) {
                      final selected = field.value;
                      return InkWell(
                        key: const ValueKey('supplier_selector_field'),
                        borderRadius: BorderRadius.circular(BkRadius.sm),
                        onTap: _openSupplierPicker,
                        child: InputDecorator(
                          isEmpty: selected == null,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: l10n.purchaseSupplierFilterLabel,
                            errorText: field.errorText,
                            prefixIcon: Icon(
                              selected != null
                                  ? Icons.verified_outlined
                                  : Icons.local_shipping_outlined,
                              size: 18,
                            ),
                            suffixIcon: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (selected != null)
                                  IconButton(
                                    key: const ValueKey(
                                      'clear_selected_supplier_btn',
                                    ),
                                    tooltip: l10n.supplierClearSelection,
                                    icon: const Icon(Icons.close, size: 16),
                                    onPressed: () => _selectSupplier(null),
                                  ),
                                const Padding(
                                  padding: EdgeInsetsDirectional.only(end: 8),
                                  child: Icon(
                                    Icons.arrow_drop_down_rounded,
                                    size: 22,
                                  ),
                                ),
                              ],
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(BkRadius.sm),
                            ),
                          ),
                          child: Text(
                            selected != null
                                ? selected.localizedName(isArabic)
                                : l10n.supplierSelectFromDirectory,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: selected != null
                                ? theme.textTheme.bodyMedium
                                : theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(
                  width: 240,
                  child: DropdownButtonFormField<int>(
                    initialValue: _selectedWarehouseId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: l10n.purchaseTargetWarehouse,
                      prefixIcon: const Icon(
                        Icons.warehouse_outlined,
                        size: 18,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(BkRadius.sm),
                      ),
                    ),
                    items: _warehouses
                        .map(
                          (w) => DropdownMenuItem<int>(
                            value: w.id,
                            child: Text(
                              w.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _selectedWarehouseId = v),
                    validator: (v) =>
                        v == null ? l10n.purchaseWarehouseRequired : null,
                  ),
                ),
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<PurchasePaymentStatus>(
                    initialValue: _paymentStatus,
                    isExpanded: true,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: l10n.purchasePaymentStatus,
                      prefixIcon: const Icon(Icons.payments_outlined, size: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(BkRadius.sm),
                      ),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: PurchasePaymentStatus.paid,
                        child: Text(l10n.purchaseStatusPaid),
                      ),
                      DropdownMenuItem(
                        value: PurchasePaymentStatus.unpaid,
                        child: Text(l10n.purchaseStatusUnpaid),
                      ),
                      DropdownMenuItem(
                        value: PurchasePaymentStatus.partial,
                        child: Text(l10n.purchaseStatusPartial),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _paymentStatus = v);
                    },
                  ),
                ),
                SizedBox(
                  width: 200,
                  child: DropdownButtonFormField<String>(
                    initialValue: selectedCurrency,
                    isExpanded: true,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: l10n.currencySelectLabel,
                      prefixIcon: const Icon(
                        Icons.currency_exchange_rounded,
                        size: 18,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(BkRadius.sm),
                      ),
                    ),
                    items: currencyOptions
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.code,
                            child: Text(
                              '${c.localizedName(isArabic)} (${c.code})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _currencyCode = v);
                    },
                  ),
                ),
                TextButton.icon(
                  onPressed: () =>
                      setState(() => _showMoreDetails = !_showMoreDetails),
                  icon: Icon(
                    _showMoreDetails
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 18,
                  ),
                  label: Text(l10n.purchaseGridMoreDetails),
                ),
              ],
            ),
            if (_showMoreDetails) ...[
              const SizedBox(height: BkSpace.sm),
              Wrap(
                spacing: BkSpace.sm,
                runSpacing: BkSpace.sm,
                children: [
                  SizedBox(
                    width: 220,
                    child: TextFormField(
                      controller: _supplierPhoneController,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: l10n.purchaseSupplierPhone,
                        prefixIcon: const Icon(Icons.phone_outlined, size: 18),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(BkRadius.sm),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: TextFormField(
                      controller: _supplierInvoiceController,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: l10n.purchaseSupplierInvoiceNumber,
                        prefixIcon: const Icon(Icons.tag_outlined, size: 18),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(BkRadius.sm),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 320,
                    child: TextFormField(
                      controller: _notesController,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: l10n.posNotesOptional,
                        prefixIcon: const Icon(Icons.notes_rounded, size: 18),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(BkRadius.sm),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;
    final totals = _totals;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): () {
          if (!_isLoading && !_isSaving && _warehouses.isNotEmpty) {
            _saveInvoice();
          }
        },
        const SingleActivator(LogicalKeyboardKey.backspace, control: true): () {
          if (!_isLoading && !_isSaving) {
            _deleteActiveRow();
          }
        },
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.purchaseNewInvoice),
          actions: [
            TextButton.icon(
              key: const ValueKey('purchase_download_excel_template_btn'),
              onPressed: (_isLoading || _isSaving)
                  ? null
                  : _downloadExcelTemplate,
              icon: const Icon(Icons.download_rounded, size: 18),
              label: Text(l10n.purchaseDownloadTemplate),
            ),
            const SizedBox(width: BkSpace.xs),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: BkSpace.md),
              child: FilledButton.tonalIcon(
                key: const ValueKey('purchase_import_excel_btn'),
                onPressed: (_isLoading || _isSaving) ? null : _importFromExcel,
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: Text(l10n.purchaseImportExcel),
              ),
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Main content area: compact header + expanded inline grid
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final isCompactHeight = constraints.maxHeight < 460;
                          final gridWidget = InlineInvoiceGrid(
                            rows: _rows,
                            catalogItems: _catalogItems,
                            unitsByItemId: _unitsByItemId,
                            currencyCode: _currencyCode,
                            activeRowIndex: _activeRowIndex,
                            enabled: !_isSaving,
                            showSellPrice: true,
                            basePriceResolver: (item) => item.purchasePrice,
                            onActiveRowChanged: (index) {
                              if (_activeRowIndex != index) {
                                setState(() => _activeRowIndex = index);
                              }
                            },
                            onChanged: () => setState(() {}),
                            onCommitRow: _commitRow,
                            onDeleteRow: _deleteRow,
                            onAddRow: _addRow,
                            onScanBarcode: _openBarcodeScanner,
                          );

                          final content = Padding(
                            padding: const EdgeInsets.all(BkSpace.md),
                            child: Column(
                              mainAxisSize: isCompactHeight
                                  ? MainAxisSize.min
                                  : MainAxisSize.max,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_warehouses.isEmpty) ...[
                                  Container(
                                    padding: const EdgeInsets.all(BkSpace.sm),
                                    decoration: BoxDecoration(
                                      color: tokens['warning']!.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        BkRadius.md,
                                      ),
                                      border: Border.all(
                                        color: tokens['warning']!,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.warning_amber_rounded,
                                          color: tokens['warning']!,
                                        ),
                                        const SizedBox(width: BkSpace.sm),
                                        Expanded(
                                          child: Text(
                                            l10n.purchaseNoWarehousesWarning,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: BkSpace.sm),
                                ],
                                _buildHeaderSection(context),
                                const SizedBox(height: BkSpace.sm),
                                if (isCompactHeight)
                                  SizedBox(height: 260, child: gridWidget)
                                else
                                  Expanded(child: gridWidget),
                              ],
                            ),
                          );

                          if (isCompactHeight) {
                            return SingleChildScrollView(child: content);
                          }
                          return content;
                        },
                      ),
                    ),

                    // Sticky footer bar
                    InvoiceStickyFooter(
                      subtotal: totals.subtotal,
                      discount: totals.discount,
                      taxAmount: 0,
                      total: totals.total,
                      discountController: _discountController,
                      applyTax: false,
                      taxRate: 0,
                      showTax: false,
                      currencyCode: _currencyCode,
                      currencies: _currencies,
                      isSaving: _isSaving,
                      canSave: _warehouses.isNotEmpty,
                      saveLabel: l10n.purchaseSaveInvoice,
                      onApplyTaxChanged: (_) {},
                      onDiscountChanged: () => setState(() {}),
                      onSave: _saveInvoice,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
