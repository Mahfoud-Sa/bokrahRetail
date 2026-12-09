import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/usecases/currency_converter.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_cubit.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_calculator.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/features/users/presentation/cubits/session_cubit.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/repositories/warehouse_repository.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class _DraftLine {
  final ItemEntity item;
  final TextEditingController qtyController;
  final TextEditingController unitCostController;
  final TextEditingController sellPriceController;

  _DraftLine({required this.item})
    : qtyController = TextEditingController(text: '1'),
      unitCostController = TextEditingController(
        text: item.purchasePrice > 0
            ? item.purchasePrice.toStringAsFixed(2)
            : '',
      ),
      sellPriceController = TextEditingController(
        text: item.sellPrice > 0 ? item.sellPrice.toStringAsFixed(2) : '',
      );

  int get quantity => int.tryParse(qtyController.text.trim()) ?? 0;
  double get unitCost => double.tryParse(unitCostController.text.trim()) ?? 0.0;
  double? get sellPrice {
    final raw = sellPriceController.text.trim();
    if (raw.isEmpty) return null;
    return double.tryParse(raw);
  }

  PurchaseInvoiceLineEntity toEntity() {
    return PurchaseInvoiceLineEntity(
      itemId: item.id ?? 0,
      itemName: item.name,
      quantity: quantity,
      unitCost: unitCost,
      updatedSellPrice: sellPrice,
      barcode: item.barcodes.isNotEmpty ? item.barcodes.first : item.qrCode,
    );
  }

  void dispose() {
    qtyController.dispose();
    unitCostController.dispose();
    sellPriceController.dispose();
  }
}

class CreatePurchaseInvoicePage extends StatefulWidget {
  final ItemsService? itemsService;
  final WarehouseRepository? warehouseRepository;
  final CreatePurchaseInvoiceUseCase? createUseCase;

  const CreatePurchaseInvoicePage({
    super.key,
    this.itemsService,
    this.warehouseRepository,
    this.createUseCase,
  });

  @override
  State<CreatePurchaseInvoicePage> createState() =>
      _CreatePurchaseInvoicePageState();
}

class _CreatePurchaseInvoicePageState extends State<CreatePurchaseInvoicePage> {
  final _formKey = GlobalKey<FormState>();
  final _supplierNameController = TextEditingController();
  final _supplierPhoneController = TextEditingController();
  final _supplierInvoiceController = TextEditingController();
  final _discountController = TextEditingController();
  final _notesController = TextEditingController();

  List<ItemEntity> _catalogItems = const [];
  List<WarehouseEntity> _warehouses = const [];
  int? _selectedWarehouseId;
  PurchasePaymentStatus _paymentStatus = PurchasePaymentStatus.paid;
  bool _applyTax = true;
  double _taxRate = 15.0;
  String _currencyCode = 'YER';
  List<CurrencyEntity> _currencies = CurrencyEntity.defaultCurrencies;
  bool _isLoading = true;
  bool _isSaving = false;

  final List<_DraftLine> _lines = [];

  ItemsService get _itemsService =>
      widget.itemsService ?? singelton<ItemsService>();
  WarehouseRepository get _warehouseRepo =>
      widget.warehouseRepository ?? singelton<WarehouseRepository>();
  CreatePurchaseInvoiceUseCase get _createUseCase =>
      widget.createUseCase ?? singelton<CreatePurchaseInvoiceUseCase>();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _supplierNameController.dispose();
    _supplierPhoneController.dispose();
    _supplierInvoiceController.dispose();
    _discountController.dispose();
    _notesController.dispose();
    for (final line in _lines) {
      line.dispose();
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
        _applyTax = storeState.activeStore.isTaxEnabled;
        _taxRate = storeState.activeStore.taxRate;
        if (_currencies.any((c) => c.code == storeState.activeStore.currencyCode)) {
          _currencyCode = storeState.activeStore.currencyCode;
        }
      }
    } catch (_) {}

    final items = await _itemsService.getAllItems();
    final allWarehouses = await _warehouseRepo.getAllWarehouses();
    final activeWarehouses = allWarehouses.where((w) => w.isActive).toList();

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

    if (!mounted) return;
    setState(() {
      _catalogItems = items;
      _warehouses = activeWarehouses;
      _selectedWarehouseId = defaultWarehouse?.id;
      _isLoading = false;
    });
  }

  double get _discount =>
      double.tryParse(_discountController.text.trim()) ?? 0.0;

  PurchaseTotals get _totals => PurchaseCalculator.calculate(
    lines: _lines.map((l) => l.toEntity()).toList(growable: false),
    discount: _discount,
    isTaxEnabled: _applyTax,
    taxRate: _taxRate,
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

  Future<void> _pickItemToAdd() async {
    final l10n = AppLocalizations.of(context)!;
    if (_catalogItems.isEmpty) {
      _showSnack(l10n.purchaseNoCatalogItems, isError: true);
      return;
    }

    final selected = await showDialog<ItemEntity>(
      context: context,
      builder: (_) =>
          _ItemPickerDialog(items: _catalogItems, currencyCode: _currencyCode),
    );

    if (selected == null || !mounted) return;

    setState(() {
      _lines.add(_DraftLine(item: selected));
    });
  }

  void _removeLine(int index) {
    setState(() {
      final removed = _lines.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _saveInvoice() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;

    if (_selectedWarehouseId == null) {
      _showSnack(l10n.purchaseWarehouseRequired, isError: true);
      return;
    }

    if (_lines.isEmpty) {
      _showSnack(l10n.purchaseMissingItemsError, isError: true);
      return;
    }

    final entities = _lines.map((l) => l.toEntity()).toList(growable: false);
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
        supplierName: _supplierNameController.text.trim(),
        supplierPhone: _supplierPhoneController.text.trim(),
        supplierInvoiceNumber: _supplierInvoiceController.text.trim(),
        warehouseId: warehouse.id,
        warehouseName: warehouse.name,
        lines: entities,
        discount: _discount,
        isTaxEnabled: _applyTax,
        taxRate: _taxRate,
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;
    final totals = _totals;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.purchaseNewInvoice)),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(BkSpace.md),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_warehouses.isEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(BkSpace.md),
                            decoration: BoxDecoration(
                              color: tokens['warning']!.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(BkRadius.md),
                              border: Border.all(color: tokens['warning']!),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: tokens['warning']!,
                                ),
                                const SizedBox(width: BkSpace.sm),
                                Expanded(
                                  child: Text(l10n.purchaseNoWarehousesWarning),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: BkSpace.md),
                        ],

                        // Section 1: Supplier & Warehouse
                        Card(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(BkRadius.lg),
                            side: BorderSide(color: theme.dividerColor),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(BkSpace.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.purchaseSupplierSectionTitle,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: BkSpace.md),
                                Wrap(
                                  spacing: BkSpace.md,
                                  runSpacing: BkSpace.md,
                                  children: [
                                    SizedBox(
                                      width: 290,
                                      child: TextFormField(
                                        controller: _supplierNameController,
                                        decoration: InputDecoration(
                                          labelText: l10n.purchaseSupplierName,
                                          prefixIcon: const Icon(
                                            Icons.store_outlined,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              BkRadius.sm,
                                            ),
                                          ),
                                        ),
                                        validator: (v) =>
                                            (v == null || v.trim().isEmpty)
                                            ? l10n.purchaseSupplierNameRequired
                                            : null,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 240,
                                      child: TextFormField(
                                        controller: _supplierPhoneController,
                                        decoration: InputDecoration(
                                          labelText: l10n.purchaseSupplierPhone,
                                          prefixIcon: const Icon(
                                            Icons.phone_outlined,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              BkRadius.sm,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 240,
                                      child: TextFormField(
                                        controller: _supplierInvoiceController,
                                        decoration: InputDecoration(
                                          labelText: l10n
                                              .purchaseSupplierInvoiceNumber,
                                          prefixIcon: const Icon(
                                            Icons.tag_outlined,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              BkRadius.sm,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 290,
                                      child: DropdownButtonFormField<int>(
                                        initialValue: _selectedWarehouseId,
                                        isExpanded: true,
                                        decoration: InputDecoration(
                                          labelText:
                                              l10n.purchaseTargetWarehouse,
                                          prefixIcon: const Icon(
                                            Icons.warehouse_outlined,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              BkRadius.sm,
                                            ),
                                          ),
                                        ),
                                        items: _warehouses
                                            .map(
                                              (w) => DropdownMenuItem<int>(
                                                value: w.id,
                                                child: Text(
                                                  w.name,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (v) => setState(
                                          () => _selectedWarehouseId = v,
                                        ),
                                        validator: (v) => v == null
                                            ? l10n.purchaseWarehouseRequired
                                            : null,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 240,
                                      child:
                                          DropdownButtonFormField<
                                            PurchasePaymentStatus
                                          >(
                                            initialValue: _paymentStatus,
                                            isExpanded: true,
                                            decoration: InputDecoration(
                                              labelText:
                                                  l10n.purchasePaymentStatus,
                                              prefixIcon: const Icon(
                                                Icons.payments_outlined,
                                              ),
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      BkRadius.sm,
                                                    ),
                                              ),
                                            ),
                                            items: [
                                              DropdownMenuItem(
                                                value:
                                                    PurchasePaymentStatus.paid,
                                                child: Text(
                                                  l10n.purchaseStatusPaid,
                                                ),
                                              ),
                                              DropdownMenuItem(
                                                value: PurchasePaymentStatus
                                                    .unpaid,
                                                child: Text(
                                                  l10n.purchaseStatusUnpaid,
                                                ),
                                              ),
                                              DropdownMenuItem(
                                                value: PurchasePaymentStatus
                                                    .partial,
                                                child: Text(
                                                  l10n.purchaseStatusPartial,
                                                ),
                                              ),
                                            ],
                                            onChanged: (v) {
                                              if (v != null) {
                                                setState(
                                                  () => _paymentStatus = v,
                                                );
                                              }
                                            },
                                          ),
                                    ),
                                    SizedBox(
                                      width: 240,
                                      child: Builder(
                                        builder: (ctx) {
                                          final isArabic =
                                              Localizations.localeOf(
                                                ctx,
                                              ).languageCode ==
                                              'ar';
                                          final active = _currencies
                                              .where((c) => c.isActive)
                                              .toList();
                                          final options = active.isNotEmpty
                                              ? active
                                              : CurrencyEntity
                                                    .defaultCurrencies;
                                          final selectedValue =
                                              options.any(
                                                (c) => c.code == _currencyCode,
                                              )
                                              ? _currencyCode
                                              : options.first.code;

                                          return DropdownButtonFormField<
                                            String
                                          >(
                                            initialValue: selectedValue,
                                            isExpanded: true,
                                            decoration: InputDecoration(
                                              labelText:
                                                  l10n.currencySelectLabel,
                                              prefixIcon: const Icon(
                                                Icons
                                                    .currency_exchange_rounded,
                                              ),
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      BkRadius.sm,
                                                    ),
                                              ),
                                            ),
                                            items: options
                                                .map(
                                                  (c) => DropdownMenuItem(
                                                    value: c.code,
                                                    child: Text(
                                                      '${c.localizedName(isArabic)} (${c.code})',
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                            onChanged: (v) {
                                              if (v != null) {
                                                setState(
                                                  () => _currencyCode = v,
                                                );
                                              }
                                            },
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: BkSpace.md),

                        // Section 2: Purchased Items
                        Card(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(BkRadius.lg),
                            side: BorderSide(color: theme.dividerColor),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(BkSpace.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        l10n.purchaseItemsSectionTitle,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                    ),
                                    FilledButton.tonalIcon(
                                      onPressed: _isSaving
                                          ? null
                                          : _pickItemToAdd,
                                      icon: const Icon(Icons.add),
                                      label: Text(l10n.purchaseAddItemButton),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: BkSpace.md),
                                if (_lines.isEmpty)
                                  Container(
                                    padding: const EdgeInsets.all(BkSpace.lg),
                                    decoration: BoxDecoration(
                                      color: theme
                                          .colorScheme
                                          .surfaceContainerLowest,
                                      borderRadius: BorderRadius.circular(
                                        BkRadius.md,
                                      ),
                                      border: Border.all(
                                        color: theme.dividerColor,
                                      ),
                                    ),
                                    child: Text(
                                      l10n.purchaseNoLinesYet,
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  )
                                else
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: _lines.length,
                                    separatorBuilder: (_, _) =>
                                        const Divider(height: 20),
                                    itemBuilder: (context, index) {
                                      final line = _lines[index];
                                      final lineTotal =
                                          PurchaseCalculator.roundMoney(
                                            line.quantity * line.unitCost,
                                          );
                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  line.item.name,
                                                  style: theme
                                                      .textTheme
                                                      .titleSmall
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                ),
                                              ),
                                              Text(
                                                '${lineTotal.toStringAsFixed(2)} $_currencyCode',
                                                style: theme
                                                    .textTheme
                                                    .titleSmall
                                                    ?.copyWith(
                                                      color: theme
                                                          .colorScheme
                                                          .primary,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                              IconButton(
                                                onPressed: _isSaving
                                                    ? null
                                                    : () => _removeLine(index),
                                                icon: Icon(
                                                  Icons.delete_outline,
                                                  color: tokens['danger']!,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: BkSpace.xs),
                                          Wrap(
                                            spacing: BkSpace.sm,
                                            runSpacing: BkSpace.sm,
                                            children: [
                                              SizedBox(
                                                width: 110,
                                                child: TextField(
                                                  controller:
                                                      line.qtyController,
                                                  keyboardType:
                                                      TextInputType.number,
                                                  inputFormatters: [
                                                    FilteringTextInputFormatter
                                                        .digitsOnly,
                                                  ],
                                                  decoration: InputDecoration(
                                                    isDense: true,
                                                    labelText: l10n
                                                        .purchaseQuantityLabel,
                                                    border: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            BkRadius.sm,
                                                          ),
                                                    ),
                                                  ),
                                                  onChanged: (_) =>
                                                      setState(() {}),
                                                ),
                                              ),
                                              SizedBox(
                                                width: 160,
                                                child: TextField(
                                                  controller:
                                                      line.unitCostController,
                                                  keyboardType:
                                                      const TextInputType.numberWithOptions(
                                                        decimal: true,
                                                      ),
                                                  inputFormatters: [
                                                    FilteringTextInputFormatter.allow(
                                                      RegExp(r'^\d*\.?\d{0,2}'),
                                                    ),
                                                  ],
                                                  decoration: InputDecoration(
                                                    isDense: true,
                                                    labelText: l10n
                                                        .purchaseUnitCostLabel,
                                                    suffixText: _currencyCode,
                                                    border: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            BkRadius.sm,
                                                          ),
                                                    ),
                                                  ),
                                                  onChanged: (_) =>
                                                      setState(() {}),
                                                ),
                                              ),
                                              SizedBox(
                                                width: 190,
                                                child: TextField(
                                                  controller:
                                                      line.sellPriceController,
                                                  keyboardType:
                                                      const TextInputType.numberWithOptions(
                                                        decimal: true,
                                                      ),
                                                  inputFormatters: [
                                                    FilteringTextInputFormatter.allow(
                                                      RegExp(r'^\d*\.?\d{0,2}'),
                                                    ),
                                                  ],
                                                  decoration: InputDecoration(
                                                    isDense: true,
                                                    labelText: l10n
                                                        .purchaseSellPriceLabel,
                                                    suffixText: _currencyCode,
                                                    border: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            BkRadius.sm,
                                                          ),
                                                    ),
                                                  ),
                                                  onChanged: (_) =>
                                                      setState(() {}),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: BkSpace.md),

                        // Section 3: Totals & Notes
                        Card(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(BkRadius.lg),
                            side: BorderSide(color: theme.dividerColor),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(BkSpace.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: SwitchListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          '${l10n.purchaseApplyTax} (${_taxRate.toStringAsFixed(_taxRate % 1 == 0 ? 0 : 1)}%)',
                                        ),
                                        value: _applyTax,
                                        onChanged: (v) =>
                                            setState(() => _applyTax = v),
                                      ),
                                    ),
                                    const SizedBox(width: BkSpace.md),
                                    SizedBox(
                                      width: 160,
                                      child: TextField(
                                        controller: _discountController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        inputFormatters: [
                                          FilteringTextInputFormatter.allow(
                                            RegExp(r'^\d*\.?\d{0,2}'),
                                          ),
                                        ],
                                        decoration: InputDecoration(
                                          isDense: true,
                                          labelText: l10n.posDiscount,
                                          suffixText: _currencyCode,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              BkRadius.sm,
                                            ),
                                          ),
                                        ),
                                        onChanged: (_) => setState(() {}),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: BkSpace.sm),
                                TextField(
                                  controller: _notesController,
                                  maxLines: 2,
                                  decoration: InputDecoration(
                                    labelText: l10n.posNotesOptional,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        BkRadius.sm,
                                      ),
                                    ),
                                  ),
                                ),
                                const Divider(height: 24),
                                _TotalsRow(
                                  label: l10n.posSubtotal,
                                  value:
                                      '${totals.subtotal.toStringAsFixed(2)} $_currencyCode',
                                ),
                                if (totals.discount > 0)
                                  _TotalsRow(
                                    label: l10n.posDiscount,
                                    value:
                                        '-${totals.discount.toStringAsFixed(2)} $_currencyCode',
                                    valueColor: tokens['success']!,
                                  ),
                                if (totals.taxAmount > 0)
                                  _TotalsRow(
                                    label: l10n.posTax,
                                    value:
                                        '${totals.taxAmount.toStringAsFixed(2)} $_currencyCode',
                                  ),
                                const SizedBox(height: BkSpace.xs),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      l10n.posGrandTotal,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                      Text(
                                        '${totals.total.toStringAsFixed(2)} $_currencyCode',
                                        style: theme.textTheme.headlineSmall
                                            ?.copyWith(
                                              color: theme.colorScheme.primary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ],
                                  ),
                                  Builder(
                                    builder: (ctx) {
                                      final primary =
                                          CurrencyConverter.resolvePrimary(
                                            _currencies,
                                          );
                                      if (primary.code.toUpperCase() ==
                                          _currencyCode.toUpperCase()) {
                                        return const SizedBox.shrink();
                                      }
                                      final equivalent =
                                          CurrencyConverter.convertByCode(
                                            amount: totals.total,
                                            fromCode: _currencyCode,
                                            toCode: primary.code,
                                            currencies: _currencies,
                                          );
                                      return Padding(
                                        padding: const EdgeInsetsDirectional.only(
                                          top: 4,
                                        ),
                                        child: Align(
                                          alignment:
                                              AlignmentDirectional.centerEnd,
                                          child: Text(
                                            '${l10n.currencyEquivalentLabel}: ${equivalent.toStringAsFixed(primary.decimalDigits)} ${primary.code}',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color: theme
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                const SizedBox(height: BkSpace.md),
                                Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: FilledButton.icon(
                                    onPressed: _isSaving || _warehouses.isEmpty
                                        ? null
                                        : _saveInvoice,
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                        vertical: 14,
                                      ),
                                    ),
                                    icon: _isSaving
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(Icons.save_outlined),
                                    label: Text(l10n.purchaseSaveInvoice),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _TotalsRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _TotalsRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemPickerDialog extends StatefulWidget {
  final List<ItemEntity> items;
  final String currencyCode;

  const _ItemPickerDialog({required this.items, required this.currencyCode});

  @override
  State<_ItemPickerDialog> createState() => _ItemPickerDialogState();
}

class _ItemPickerDialogState extends State<_ItemPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final normalized = _query.trim().toLowerCase();
    final filtered = widget.items.where((item) {
      if (normalized.isEmpty) return true;
      return item.name.toLowerCase().contains(normalized) ||
          (item.brand ?? '').toLowerCase().contains(normalized) ||
          item.barcodes.any((b) => b.toLowerCase().contains(normalized));
    }).toList();

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      title: Text(l10n.purchaseSelectItemTitle),
      content: SizedBox(
        width: 440,
        height: 420,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                hintText: l10n.posSearchHint,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(BkRadius.sm),
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: BkSpace.sm),
            Expanded(
              child: filtered.isEmpty
                  ? Center(child: Text(l10n.posNoMatchingItems))
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return ListTile(
                          title: Text(item.name),
                          subtitle: Text(
                            '${l10n.purchaseQuantityLabel}: ${item.quantity}'
                            '  ·  ${item.sellPrice.toStringAsFixed(2)} ${widget.currencyCode}',
                          ),
                          onTap: () => Navigator.of(context).pop(item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}
