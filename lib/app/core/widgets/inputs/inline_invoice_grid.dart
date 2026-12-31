import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_conversion_snapshot.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/usecases/unit_usecases.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Resolves the base-unit default price for an [ItemEntity] (e.g. purchase
/// price for Purchase Invoices, sell price for Sales Invoices).
typedef ItemBasePriceResolver = double Function(ItemEntity item);

/// Mutable controller-backed row model for [InlineInvoiceGrid].
///
/// Decoupled from any specific invoice feature so it can be reused across
/// Purchase Invoices, Sales Invoices, Returns, and Stock Transfers.
class InvoiceGridRow {
  static int _nextKeyId = 0;

  final String rowKey;
  ItemEntity? item;
  List<UnitEntity> attachedUnits;
  UnitEntity? selectedUnit;

  final TextEditingController itemController;
  final TextEditingController qtyController;
  final TextEditingController priceController;
  final TextEditingController sellPriceController;

  final FocusNode itemFocus;
  final FocusNode qtyFocus;
  final FocusNode unitFocus;
  final FocusNode priceFocus;
  final FocusNode sellPriceFocus;

  InvoiceGridRow({
    this.item,
    List<UnitEntity> attachedUnits = const [],
    this.selectedUnit,
    double? initialBaseUnitPrice,
  }) : rowKey = 'invoice_row_${_nextKeyId++}',
       attachedUnits = List<UnitEntity>.unmodifiable(attachedUnits),
       itemController = TextEditingController(text: item?.name ?? ''),
       qtyController = TextEditingController(text: item != null ? '1' : ''),
       priceController = TextEditingController(
         text: _initialPriceText(
           item,
           selectedUnit,
           initialBaseUnitPrice ?? item?.purchasePrice ?? 0.0,
         ),
       ),
       sellPriceController = TextEditingController(
         text: (item != null && item.sellPrice > 0)
             ? item.sellPrice.toStringAsFixed(2)
             : '',
       ),
       itemFocus = FocusNode(debugLabel: 'invoice_item_focus'),
       qtyFocus = FocusNode(debugLabel: 'invoice_qty_focus'),
       unitFocus = FocusNode(debugLabel: 'invoice_unit_focus'),
       priceFocus = FocusNode(debugLabel: 'invoice_price_focus'),
       sellPriceFocus = FocusNode(debugLabel: 'invoice_sell_price_focus');

  static double roundMoney(double value) => (value * 100).roundToDouble() / 100;

  static String _initialPriceText(
    ItemEntity? item,
    UnitEntity? unit,
    double baseUnitPrice,
  ) {
    if (item == null || baseUnitPrice <= 0) return '';
    final factor = unit?.factor ?? 1.0;
    final price = roundMoney(baseUnitPrice * factor);
    return price > 0 ? price.toStringAsFixed(2) : '';
  }

  /// Formats a numeric factor without unnecessary trailing zeros (e.g. `24`, `1.5`).
  static String formatFactor(double factor) {
    final rounded = roundUnitValue(factor);
    if (rounded == rounded.truncateToDouble()) {
      return rounded.toInt().toString();
    }
    return rounded
        .toStringAsFixed(6)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  /// Displays unit name and conversion factor, e.g. `كرتون (24)` or `Carton (24)`.
  static String formatUnitWithFactor(UnitEntity unit) {
    return '${unit.name} (${formatFactor(unit.factor)})';
  }

  /// Resolves the default unit from an item's attached units (item base unit first).
  static UnitEntity? resolveDefaultUnit(List<UnitEntity> attachedUnits) {
    if (attachedUnits.isEmpty) return null;
    return attachedUnits.where((u) => u.isItemBaseUnit).firstOrNull ??
        attachedUnits.where((u) => u.isBaseUnit).firstOrNull ??
        attachedUnits.first;
  }

  bool get isEmpty => item == null;

  int get quantity => int.tryParse(qtyController.text.trim()) ?? 0;

  double get unitPrice => double.tryParse(priceController.text.trim()) ?? 0.0;

  double get sellPrice =>
      double.tryParse(sellPriceController.text.trim()) ?? 0.0;

  double get lineTotal => roundMoney(quantity * unitPrice);

  UnitEntity? get itemBaseUnit =>
      attachedUnits.where((u) => u.isItemBaseUnit).firstOrNull ??
      attachedUnits.where((u) => u.isBaseUnit).firstOrNull ??
      (attachedUnits.isNotEmpty ? attachedUnits.first : null);

  /// Applies a selected catalog item and its attached item units to this row.
  void selectItem(
    ItemEntity selected,
    List<UnitEntity> itemUnits, {
    UnitEntity? preferredUnit,
    double? baseUnitPrice,
  }) {
    item = selected;
    attachedUnits = List<UnitEntity>.unmodifiable(itemUnits);
    selectedUnit = (preferredUnit != null && itemUnits.contains(preferredUnit))
        ? preferredUnit
        : resolveDefaultUnit(itemUnits);

    itemController.text = selected.name;
    itemController.selection = TextSelection.collapsed(
      offset: itemController.text.length,
    );

    qtyController.text = '1';
    qtyController.selection = const TextSelection(
      baseOffset: 0,
      extentOffset: 1,
    );

    final factor = selectedUnit?.factor ?? 1.0;
    final resolvedBasePrice = baseUnitPrice ?? selected.purchasePrice;
    final defaultCost = roundMoney(resolvedBasePrice * factor);
    priceController.text = defaultCost > 0
        ? defaultCost.toStringAsFixed(2)
        : '';
    sellPriceController.text = selected.sellPrice > 0
        ? selected.sellPrice.toStringAsFixed(2)
        : '';
  }

  /// Switches the selected attached unit and updates unit price proportionally.
  void selectUnit(UnitEntity nextUnit, {double? fallbackBaseUnitPrice}) {
    final previousUnit = selectedUnit;
    if (previousUnit == nextUnit) return;

    final currentPrice = unitPrice;
    selectedUnit = nextUnit;

    if (previousUnit != null && previousUnit.factor > 0 && currentPrice > 0) {
      final proportional = roundMoney(
        (currentPrice / previousUnit.factor) * nextUnit.factor,
      );
      priceController.text = proportional.toStringAsFixed(2);
    } else if (item != null) {
      final basePrice = fallbackBaseUnitPrice ?? item!.purchasePrice;
      if (basePrice > 0) {
        final proportional = roundMoney(basePrice * nextUnit.factor);
        priceController.text = proportional.toStringAsFixed(2);
      }
    }
  }

  /// Creates a locked [UnitConversionSnapshot] for the currently selected
  /// attached unit and entered quantity, or `null` when no unit is attached.
  UnitConversionSnapshot? createUnitSnapshot() {
    final unit = selectedUnit;
    if (unit == null) return null;
    return ConvertItemUnitToBaseUseCase().createInvoiceSnapshot(
      itemUnit: unit,
      enteredQuantity: quantity.toDouble(),
    );
  }

  bool get hasAnyFocus =>
      itemFocus.hasFocus ||
      qtyFocus.hasFocus ||
      unitFocus.hasFocus ||
      priceFocus.hasFocus ||
      sellPriceFocus.hasFocus;

  void dispose() {
    itemController.dispose();
    qtyController.dispose();
    priceController.dispose();
    sellPriceController.dispose();
    itemFocus.dispose();
    qtyFocus.dispose();
    unitFocus.dispose();
    priceFocus.dispose();
    sellPriceFocus.dispose();
  }
}

/// Fast, keyboard-first, directionality-aware inline editable invoice grid.
///
/// Supports autocomplete item search, exact item/unit barcode scanning,
/// attached-unit dropdown with Up/Down and first-letter navigation,
/// proportional unit pricing, and rapid `FocusNode` traversal.
class InlineInvoiceGrid extends StatefulWidget {
  final List<InvoiceGridRow> rows;
  final List<ItemEntity> catalogItems;
  final Map<int, List<UnitEntity>> unitsByItemId;
  final String currencyCode;
  final int activeRowIndex;
  final bool enabled;
  final ValueChanged<int> onActiveRowChanged;
  final VoidCallback onChanged;
  final ValueChanged<int> onCommitRow;
  final ValueChanged<int> onDeleteRow;
  final VoidCallback onAddRow;
  final Future<String?> Function()? onScanBarcode;

  /// Resolves the default base-unit price for a selected item.
  /// Defaults to `item.purchasePrice`.
  final ItemBasePriceResolver? basePriceResolver;

  /// Optional label overrides so the grid adapts cleanly to Purchase, Sales,
  /// or Return invoices while keeping localized defaults.
  final String? sectionTitle;
  final String? shortcutsHint;
  final String? priceColumnLabel;
  final String? sellPriceColumnLabel;
  final String? addRowLabel;
  final bool showSellPrice;

  const InlineInvoiceGrid({
    super.key,
    required this.rows,
    required this.catalogItems,
    required this.unitsByItemId,
    required this.currencyCode,
    required this.activeRowIndex,
    required this.enabled,
    required this.onActiveRowChanged,
    required this.onChanged,
    required this.onCommitRow,
    required this.onDeleteRow,
    required this.onAddRow,
    this.onScanBarcode,
    this.basePriceResolver,
    this.sectionTitle,
    this.shortcutsHint,
    this.priceColumnLabel,
    this.sellPriceColumnLabel,
    this.addRowLabel,
    this.showSellPrice = false,
  });

  @override
  State<InlineInvoiceGrid> createState() => _InlineInvoiceGridState();
}

class _InlineInvoiceGridState extends State<InlineInvoiceGrid> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<UnitEntity> _unitsFor(ItemEntity item) {
    if (item.id == null) return const [];
    return widget.unitsByItemId[item.id!] ?? const [];
  }

  double _resolveBasePrice(ItemEntity item) {
    final resolver = widget.basePriceResolver;
    return resolver != null ? resolver(item) : item.purchasePrice;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
        side: BorderSide(color: theme.dividerColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTightHeight =
              constraints.hasBoundedHeight && constraints.maxHeight < 140;
          final listView = ListView.builder(
            controller: _scrollController,
            itemCount: widget.rows.length,
            itemBuilder: (context, index) {
              final row = widget.rows[index];
              final isFocused = index == widget.activeRowIndex;
              return _InvoiceGridRowWidget(
                key: ValueKey(row.rowKey),
                index: index,
                row: row,
                isFocused: isFocused,
                enabled: widget.enabled,
                catalogItems: widget.catalogItems,
                unitsFor: _unitsFor,
                basePriceResolver: _resolveBasePrice,
                currencyCode: widget.currencyCode,
                showSellPrice: widget.showSellPrice,
                onFocusAcquired: () => widget.onActiveRowChanged(index),
                onRowMutated: widget.onChanged,
                onCommitRow: () => widget.onCommitRow(index),
                onDeleteRow: () => widget.onDeleteRow(index),
                onScanBarcode: widget.onScanBarcode,
              );
            },
          );

          final minTableWidth = widget.showSellPrice ? 820.0 : 700.0;
          final needsHorizontalScroll =
              constraints.hasBoundedWidth &&
              constraints.maxWidth < minTableWidth;
          final tableWidth = needsHorizontalScroll
              ? minTableWidth
              : (constraints.hasBoundedWidth
                    ? constraints.maxWidth
                    : minTableWidth);

          final tableHeader = Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: BkSpace.sm,
              vertical: BkSpace.xs + 2,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.45,
              ),
              border: Border(bottom: BorderSide(color: theme.dividerColor)),
            ),
            child: Row(
              children: [
                const SizedBox(
                  width: 36,
                  child: Text(
                    '#',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 6,
                    ),
                    child: Text(
                      l10n.purchaseGridItemNameColumn,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 96,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 6,
                    ),
                    child: Text(
                      l10n.purchaseQuantityLabel,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 6,
                    ),
                    child: Text(
                      l10n.purchaseGridUnitColumn,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 136,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 6,
                    ),
                    child: Text(
                      widget.priceColumnLabel ?? l10n.purchaseGridPriceColumn,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (widget.showSellPrice)
                  SizedBox(
                    width: 124,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 6,
                      ),
                      child: Text(
                        widget.sellPriceColumnLabel ??
                            l10n.purchaseSellPriceLabel,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                SizedBox(
                  width: 130,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 6,
                    ),
                    child: Text(
                      l10n.purchaseLineTotalLabel,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 44,
                  child: Tooltip(
                    message: l10n.purchaseGridDeleteColumn,
                    child: const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          );

          final tableBody = Column(
            mainAxisSize: isTightHeight ? MainAxisSize.min : MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              tableHeader,
              if (isTightHeight)
                SizedBox(height: 120, child: listView)
              else
                Expanded(child: listView),
            ],
          );

          final scrollableTable = needsHorizontalScroll
              ? SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(width: tableWidth, child: tableBody),
                )
              : tableBody;

          final column = Column(
            mainAxisSize: isTightHeight ? MainAxisSize.min : MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Toolbar strip with title, shortcuts hint, and Add Row button
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: BkSpace.md,
                  vertical: BkSpace.sm,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  border: Border(bottom: BorderSide(color: theme.dividerColor)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              widget.sectionTitle ??
                                  l10n.purchaseItemsSectionTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (!constraints.hasBoundedWidth ||
                              constraints.maxWidth >= 560) ...[
                            const SizedBox(width: BkSpace.md),
                            Expanded(
                              child: Text(
                                widget.shortcutsHint ??
                                    l10n.purchaseGridShortcutsHint,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: BkSpace.sm),
                    FilledButton.tonalIcon(
                      onPressed: widget.enabled ? widget.onAddRow : null,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(
                        widget.addRowLabel ?? l10n.purchaseGridAddRow,
                      ),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: BkSpace.sm,
                          vertical: BkSpace.xs,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Column headers + scrollable editable rows
              if (isTightHeight)
                scrollableTable
              else
                Expanded(child: scrollableTable),
            ],
          );

          if (isTightHeight) {
            return SingleChildScrollView(child: column);
          }
          return column;
        },
      ),
    );
  }
}

class _InvoiceGridRowWidget extends StatefulWidget {
  final int index;
  final InvoiceGridRow row;
  final bool isFocused;
  final bool enabled;
  final List<ItemEntity> catalogItems;
  final List<UnitEntity> Function(ItemEntity) unitsFor;
  final ItemBasePriceResolver basePriceResolver;
  final String currencyCode;
  final bool showSellPrice;
  final VoidCallback onFocusAcquired;
  final VoidCallback onRowMutated;
  final VoidCallback onCommitRow;
  final VoidCallback onDeleteRow;
  final Future<String?> Function()? onScanBarcode;

  const _InvoiceGridRowWidget({
    super.key,
    required this.index,
    required this.row,
    required this.isFocused,
    required this.enabled,
    required this.catalogItems,
    required this.unitsFor,
    required this.basePriceResolver,
    required this.currencyCode,
    this.showSellPrice = false,
    required this.onFocusAcquired,
    required this.onRowMutated,
    required this.onCommitRow,
    required this.onDeleteRow,
    this.onScanBarcode,
  });

  @override
  State<_InvoiceGridRowWidget> createState() => _InvoiceGridRowWidgetState();
}

class _InvoiceGridRowWidgetState extends State<_InvoiceGridRowWidget> {
  final LayerLink _itemLayerLink = LayerLink();
  final OverlayPortalController _autocompleteController =
      OverlayPortalController();
  final GlobalKey _itemFieldKey = GlobalKey();

  int _highlightedSuggestion = 0;
  List<ItemEntity> _suggestions = const [];

  @override
  void initState() {
    super.initState();
    _attachFocusListeners(widget.row);
  }

  @override
  void didUpdateWidget(covariant _InvoiceGridRowWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.row != widget.row) {
      _detachFocusListeners(oldWidget.row);
      _attachFocusListeners(widget.row);
    }
  }

  @override
  void dispose() {
    _detachFocusListeners(widget.row);
    super.dispose();
  }

  void _attachFocusListeners(InvoiceGridRow row) {
    row.itemFocus.addListener(_onItemFocusChanged);
    row.qtyFocus.addListener(_onQtyFocusChanged);
    row.unitFocus.addListener(_onUnitFocusChanged);
    row.priceFocus.addListener(_onPriceFocusChanged);
    row.sellPriceFocus.addListener(_onSellPriceFocusChanged);

    row.itemFocus.onKeyEvent = _handleItemKeyEvent;
    row.qtyFocus.onKeyEvent = _handleQtyKeyEvent;
    row.unitFocus.onKeyEvent = _handleUnitKeyEvent;
    row.priceFocus.onKeyEvent = _handlePriceKeyEvent;
    row.sellPriceFocus.onKeyEvent = _handleSellPriceKeyEvent;
  }

  void _detachFocusListeners(InvoiceGridRow row) {
    row.itemFocus.removeListener(_onItemFocusChanged);
    row.qtyFocus.removeListener(_onQtyFocusChanged);
    row.unitFocus.removeListener(_onUnitFocusChanged);
    row.priceFocus.removeListener(_onPriceFocusChanged);
    row.sellPriceFocus.removeListener(_onSellPriceFocusChanged);
  }

  void _onItemFocusChanged() {
    if (widget.row.itemFocus.hasFocus) {
      widget.onFocusAcquired();
      final text = widget.row.itemController.text;
      if (text.isNotEmpty && widget.row.item != null) {
        widget.row.itemController.selection = TextSelection(
          baseOffset: 0,
          extentOffset: text.length,
        );
      }
      _refreshSuggestions(widget.row.itemController.text, openIfMatches: false);
    } else {
      if (_autocompleteController.isShowing) {
        _autocompleteController.hide();
      }
    }
  }

  void _onQtyFocusChanged() {
    if (widget.row.qtyFocus.hasFocus) {
      widget.onFocusAcquired();
      final text = widget.row.qtyController.text;
      widget.row.qtyController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: text.length,
      );
    }
  }

  void _onUnitFocusChanged() {
    if (widget.row.unitFocus.hasFocus) {
      widget.onFocusAcquired();
    }
    if (mounted) setState(() {});
  }

  void _onPriceFocusChanged() {
    if (widget.row.priceFocus.hasFocus) {
      widget.onFocusAcquired();
      final text = widget.row.priceController.text;
      widget.row.priceController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: text.length,
      );
    }
  }

  void _onSellPriceFocusChanged() {
    if (widget.row.sellPriceFocus.hasFocus) {
      widget.onFocusAcquired();
      final text = widget.row.sellPriceController.text;
      widget.row.sellPriceController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: text.length,
      );
    }
  }

  List<ItemEntity> _filterItems(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return widget.catalogItems.take(12).toList(growable: false);
    }

    final matches = <ItemEntity>[];
    for (final item in widget.catalogItems) {
      final units = widget.unitsFor(item);
      final matchesName = item.name.toLowerCase().contains(normalized);
      final matchesBrand = (item.brand ?? '').toLowerCase().contains(
        normalized,
      );
      final matchesPopular = item.popularNames.any(
        (p) => p.toLowerCase().contains(normalized),
      );
      final matchesBarcode =
          item.barcodes.any((b) => b.toLowerCase().contains(normalized)) ||
          (item.qrCode ?? '').toLowerCase().contains(normalized);
      final matchesUnitBarcode = units.any(
        (u) => u.barcodes.any((b) => b.toLowerCase().contains(normalized)),
      );

      if (matchesName ||
          matchesBrand ||
          matchesPopular ||
          matchesBarcode ||
          matchesUnitBarcode) {
        matches.add(item);
        if (matches.length >= 12) break;
      }
    }
    return matches;
  }

  ({ItemEntity item, UnitEntity? unit})? _findExactBarcodeMatch(String raw) {
    final code = raw.trim().toLowerCase();
    if (code.isEmpty) return null;

    for (final item in widget.catalogItems) {
      final units = widget.unitsFor(item);
      for (final unit in units) {
        if (unit.barcodes.any((b) => b.trim().toLowerCase() == code)) {
          return (item: item, unit: unit);
        }
      }
      if (item.barcodes.any((b) => b.trim().toLowerCase() == code) ||
          (item.qrCode?.trim().toLowerCase() == code)) {
        return (item: item, unit: null);
      }
    }
    return null;
  }

  void _refreshSuggestions(String query, {required bool openIfMatches}) {
    final filtered = _filterItems(query);
    setState(() {
      _suggestions = filtered;
      _highlightedSuggestion = filtered.isEmpty
          ? 0
          : _highlightedSuggestion.clamp(0, filtered.length - 1);
    });

    if (openIfMatches && filtered.isNotEmpty && widget.row.itemFocus.hasFocus) {
      if (!_autocompleteController.isShowing) {
        _autocompleteController.show();
      }
    } else if (filtered.isEmpty && _autocompleteController.isShowing) {
      _autocompleteController.hide();
    }
  }

  void _selectSuggestion(ItemEntity item, {UnitEntity? preferredUnit}) {
    final units = widget.unitsFor(item);
    widget.row.selectItem(
      item,
      units,
      preferredUnit: preferredUnit,
      baseUnitPrice: widget.basePriceResolver(item),
    );
    if (_autocompleteController.isShowing) {
      _autocompleteController.hide();
    }
    widget.onRowMutated();
    setState(() {});

    // Move focus to Quantity after the rebuild enables the Qty TextField.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.row.qtyFocus.requestFocus();
      final text = widget.row.qtyController.text;
      widget.row.qtyController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: text.length,
      );
    });
  }

  Future<void> _triggerBarcodeScan() async {
    final scanner = widget.onScanBarcode;
    if (scanner == null) return;
    final scanned = await scanner();
    if (!mounted || scanned == null || scanned.trim().isEmpty) return;

    final exact = _findExactBarcodeMatch(scanned);
    if (exact != null) {
      _selectSuggestion(exact.item, preferredUnit: exact.unit);
    } else {
      widget.row.itemController.text = scanned.trim();
      _refreshSuggestions(scanned.trim(), openIfMatches: true);
    }
  }

  KeyEventResult _handleItemKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    final isShift = HardwareKeyboard.instance.isShiftPressed;

    if (key == LogicalKeyboardKey.arrowDown) {
      if (!_autocompleteController.isShowing) {
        _refreshSuggestions(
          widget.row.itemController.text,
          openIfMatches: true,
        );
      } else if (_suggestions.isNotEmpty) {
        setState(() {
          _highlightedSuggestion =
              (_highlightedSuggestion + 1) % _suggestions.length;
        });
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      if (_autocompleteController.isShowing && _suggestions.isNotEmpty) {
        setState(() {
          _highlightedSuggestion =
              (_highlightedSuggestion - 1 + _suggestions.length) %
              _suggestions.length;
        });
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.escape) {
      if (_autocompleteController.isShowing) {
        _autocompleteController.hide();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        (key == LogicalKeyboardKey.tab && !isShift)) {
      final typed = widget.row.itemController.text.trim();

      final exactBarcode = _findExactBarcodeMatch(typed);
      if (exactBarcode != null) {
        _selectSuggestion(exactBarcode.item, preferredUnit: exactBarcode.unit);
        return KeyEventResult.handled;
      }

      if (_autocompleteController.isShowing && _suggestions.isNotEmpty) {
        final picked =
            _suggestions[_highlightedSuggestion.clamp(
              0,
              _suggestions.length - 1,
            )];
        _selectSuggestion(picked);
        return KeyEventResult.handled;
      }

      if (typed.isNotEmpty &&
          (widget.row.item == null ||
              widget.row.item!.name.toLowerCase() != typed.toLowerCase())) {
        final matches = _filterItems(typed);
        if (matches.isNotEmpty) {
          _selectSuggestion(matches.first);
          return KeyEventResult.handled;
        }
      }

      if (widget.row.item != null) {
        widget.row.qtyFocus.requestFocus();
        return KeyEventResult.handled;
      }

      return KeyEventResult.ignored;
    }

    return KeyEventResult.ignored;
  }

  KeyEventResult _handleQtyKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final isShift = HardwareKeyboard.instance.isShiftPressed;

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (widget.row.item != null && widget.row.quantity > 0) {
        widget.onCommitRow();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.tab) {
      if (isShift) {
        widget.row.itemFocus.requestFocus();
      } else if (widget.row.attachedUnits.isNotEmpty) {
        widget.row.unitFocus.requestFocus();
      } else {
        widget.row.priceFocus.requestFocus();
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  KeyEventResult _handleUnitKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final isShift = HardwareKeyboard.instance.isShiftPressed;
    final units = widget.row.attachedUnits;

    if (key == LogicalKeyboardKey.arrowDown && units.isNotEmpty) {
      final currentIndex = widget.row.selectedUnit != null
          ? units.indexOf(widget.row.selectedUnit!)
          : -1;
      final next = units[(currentIndex + 1) % units.length];
      final fallbackBase = widget.row.item != null
          ? widget.basePriceResolver(widget.row.item!)
          : null;
      widget.row.selectUnit(next, fallbackBaseUnitPrice: fallbackBase);
      widget.onRowMutated();
      setState(() {});
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp && units.isNotEmpty) {
      final currentIndex = widget.row.selectedUnit != null
          ? units.indexOf(widget.row.selectedUnit!)
          : 0;
      final prev = units[(currentIndex - 1 + units.length) % units.length];
      final fallbackBase = widget.row.item != null
          ? widget.basePriceResolver(widget.row.item!)
          : null;
      widget.row.selectUnit(prev, fallbackBaseUnitPrice: fallbackBase);
      widget.onRowMutated();
      setState(() {});
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (widget.row.item != null && widget.row.quantity > 0) {
        widget.onCommitRow();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.tab) {
      if (isShift) {
        widget.row.qtyFocus.requestFocus();
      } else {
        widget.row.priceFocus.requestFocus();
      }
      return KeyEventResult.handled;
    }

    final char = event.character?.trim();
    if (char != null &&
        char.length == 1 &&
        units.isNotEmpty &&
        !HardwareKeyboard.instance.isControlPressed &&
        !HardwareKeyboard.instance.isAltPressed &&
        !HardwareKeyboard.instance.isMetaPressed) {
      final lowerChar = char.toLowerCase();
      final currentIndex = widget.row.selectedUnit != null
          ? units.indexOf(widget.row.selectedUnit!)
          : -1;
      for (var offset = 1; offset <= units.length; offset++) {
        final candidate = units[(currentIndex + offset) % units.length];
        if (candidate.name.trim().toLowerCase().startsWith(lowerChar) ||
            candidate.symbol.trim().toLowerCase().startsWith(lowerChar)) {
          final fallbackBase = widget.row.item != null
              ? widget.basePriceResolver(widget.row.item!)
              : null;
          widget.row.selectUnit(candidate, fallbackBaseUnitPrice: fallbackBase);
          widget.onRowMutated();
          setState(() {});
          return KeyEventResult.handled;
        }
      }
    }

    return KeyEventResult.ignored;
  }

  KeyEventResult _handlePriceKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final isShift = HardwareKeyboard.instance.isShiftPressed;

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (widget.row.item != null && widget.row.quantity > 0) {
        widget.onCommitRow();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.tab && isShift) {
      if (widget.row.attachedUnits.isNotEmpty) {
        widget.row.unitFocus.requestFocus();
      } else {
        widget.row.qtyFocus.requestFocus();
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  KeyEventResult _handleSellPriceKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final isShift = HardwareKeyboard.instance.isShiftPressed;

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (widget.row.item != null && widget.row.quantity > 0) {
        widget.onCommitRow();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.tab && isShift) {
      widget.row.priceFocus.requestFocus();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  double _resolveOverlayWidth() {
    final box = _itemFieldKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      return box.size.width.clamp(280.0, 480.0);
    }
    return 360.0;
  }

  Widget _buildAutocompleteOverlay(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final width = _resolveOverlayWidth();

    return CompositedTransformFollower(
      link: _itemLayerLink,
      showWhenUnlinked: false,
      targetAnchor: AlignmentDirectional.bottomStart.resolve(
        Directionality.of(context),
      ),
      followerAnchor: AlignmentDirectional.topStart.resolve(
        Directionality.of(context),
      ),
      offset: const Offset(0, 4),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: Material(
          elevation: 6,
          borderRadius: BorderRadius.circular(BkRadius.md),
          color: theme.colorScheme.surface,
          clipBehavior: Clip.antiAlias,
          child: Container(
            width: width,
            constraints: const BoxConstraints(maxHeight: 260),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(BkRadius.md),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.35),
              ),
            ),
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 4),
              shrinkWrap: true,
              itemCount: _suggestions.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                color: theme.dividerColor.withValues(alpha: 0.5),
              ),
              itemBuilder: (context, idx) {
                final item = _suggestions[idx];
                final isHighlighted = idx == _highlightedSuggestion;
                final itemUnits = widget.unitsFor(item);
                final baseUnit = InvoiceGridRow.resolveDefaultUnit(itemUnits);
                final baseUnitLabel = baseUnit != null
                    ? ' ${baseUnit.symbol.trim().isNotEmpty ? baseUnit.symbol.trim() : baseUnit.name}'
                    : '';
                final displayPrice = widget.basePriceResolver(item);

                return InkWell(
                  onTap: () => _selectSuggestion(item),
                  child: Container(
                    color: isHighlighted
                        ? theme.colorScheme.primary.withValues(alpha: 0.12)
                        : null,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: BkSpace.sm,
                      vertical: BkSpace.xs + 2,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: isHighlighted
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${l10n.purchaseGridStockLabel}: ${item.quantity}$baseUnitLabel',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: BkSpace.sm),
                        Text(
                          '${displayPrice.toStringAsFixed(2)} ${widget.currencyCode}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;
    final row = widget.row;

    final showBasePreview =
        row.item != null &&
        row.selectedUnit != null &&
        roundUnitValue(row.selectedUnit!.factor) != 1.0 &&
        row.quantity > 0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      decoration: BoxDecoration(
        color: widget.isFocused
            ? theme.colorScheme.primary.withValues(alpha: 0.06)
            : (widget.index.isOdd
                  ? theme.colorScheme.surfaceContainerLowest
                  : theme.colorScheme.surface),
        border: Border(
          bottom: BorderSide(
            color: widget.isFocused
                ? theme.colorScheme.primary.withValues(alpha: 0.45)
                : theme.dividerColor.withValues(alpha: 0.7),
          ),
          left: widget.isFocused
              ? BorderSide(color: theme.colorScheme.primary, width: 2.5)
              : BorderSide.none,
          right: widget.isFocused
              ? BorderSide(color: theme.colorScheme.primary, width: 2.5)
              : BorderSide.none,
        ),
      ),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: BkSpace.sm,
        vertical: 6,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Col 1: # (Row Index)
          SizedBox(
            width: 36,
            child: Text(
              '${widget.index + 1}',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: widget.isFocused
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: widget.isFocused
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),

          // Col 2: Item Name (Autocomplete + Barcode scan)
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
              child: CompositedTransformTarget(
                link: _itemLayerLink,
                child: OverlayPortal(
                  controller: _autocompleteController,
                  overlayChildBuilder: _buildAutocompleteOverlay,
                  child: TextField(
                    key: _itemFieldKey,
                    controller: row.itemController,
                    focusNode: row.itemFocus,
                    enabled: widget.enabled,
                    textInputAction: TextInputAction.next,
                    style: theme.textTheme.bodyMedium,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: l10n.purchaseGridItemHint,
                      contentPadding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      suffixIcon: widget.onScanBarcode != null
                          ? IconButton(
                              tooltip: l10n.purchaseGridItemHint,
                              icon: const Icon(
                                Icons.qr_code_scanner_rounded,
                                size: 18,
                              ),
                              onPressed: widget.enabled
                                  ? _triggerBarcodeScan
                                  : null,
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(BkRadius.sm),
                      ),
                    ),
                    onTap: () {
                      _refreshSuggestions(
                        row.itemController.text,
                        openIfMatches: true,
                      );
                    },
                    onChanged: (value) {
                      if (row.item != null && value.trim() != row.item!.name) {
                        row.item = null;
                        row.attachedUnits = const [];
                        row.selectedUnit = null;
                        widget.onRowMutated();
                      }
                      _refreshSuggestions(value, openIfMatches: true);
                    },
                    onSubmitted: (_) {
                      final typed = row.itemController.text.trim();
                      final exact = _findExactBarcodeMatch(typed);
                      if (exact != null) {
                        _selectSuggestion(
                          exact.item,
                          preferredUnit: exact.unit,
                        );
                        return;
                      }
                      if (_autocompleteController.isShowing &&
                          _suggestions.isNotEmpty) {
                        final picked =
                            _suggestions[_highlightedSuggestion.clamp(
                              0,
                              _suggestions.length - 1,
                            )];
                        _selectSuggestion(picked);
                        return;
                      }
                      if (typed.isNotEmpty && row.item == null) {
                        final matches = _filterItems(typed);
                        if (matches.isNotEmpty) {
                          _selectSuggestion(matches.first);
                          return;
                        }
                      }
                      if (row.item != null) {
                        row.qtyFocus.requestFocus();
                      }
                    },
                  ),
                ),
              ),
            ),
          ),

          // Col 3: Quantity
          SizedBox(
            width: 96,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
              child: TextField(
                key: ValueKey('qty_${row.rowKey}'),
                controller: row.qtyController,
                focusNode: row.qtyFocus,
                enabled: widget.enabled && row.item != null,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(BkRadius.sm),
                  ),
                ),
                onChanged: (_) => widget.onRowMutated(),
                onSubmitted: (_) {
                  if (row.item != null && row.quantity > 0) {
                    widget.onCommitRow();
                  }
                },
              ),
            ),
          ),

          // Col 4: Unit (Attached item_units only, keyboard navigable)
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
              child: _InlineUnitCell(
                row: row,
                enabled: widget.enabled && row.item != null,
                onUnitSelected: (unit) {
                  final fallbackBase = row.item != null
                      ? widget.basePriceResolver(row.item!)
                      : null;
                  row.selectUnit(unit, fallbackBaseUnitPrice: fallbackBase);
                  widget.onRowMutated();
                  setState(() {});
                },
              ),
            ),
          ),

          // Col 5: Unit Price
          SizedBox(
            width: 136,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
              child: TextField(
                key: ValueKey('price_${row.rowKey}'),
                controller: row.priceController,
                focusNode: row.priceFocus,
                enabled: widget.enabled && row.item != null,
                textAlign: TextAlign.end,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: '0.00',
                  contentPadding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(BkRadius.sm),
                  ),
                ),
                onChanged: (_) => widget.onRowMutated(),
                onSubmitted: (_) {
                  if (row.item != null && row.quantity > 0) {
                    widget.onCommitRow();
                  }
                },
              ),
            ),
          ),

          // Col 5b: Optional Sell Price
          if (widget.showSellPrice)
            SizedBox(
              width: 124,
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
                child: TextField(
                  key: ValueKey('sell_price_${row.rowKey}'),
                  controller: row.sellPriceController,
                  focusNode: row.sellPriceFocus,
                  enabled: widget.enabled && row.item != null,
                  textAlign: TextAlign.end,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: '0.00',
                    contentPadding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(BkRadius.sm),
                    ),
                  ),
                  onChanged: (_) => widget.onRowMutated(),
                  onSubmitted: (_) {
                    if (row.item != null && row.quantity > 0) {
                      widget.onCommitRow();
                    }
                  },
                ),
              ),
            ),

          // Col 6: Line Total (+ subtle base unit conversion hint)
          SizedBox(
            width: 130,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    row.item != null ? row.lineTotal.toStringAsFixed(2) : '—',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: row.item != null
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (showBasePreview)
                    Text(
                      '= ${InvoiceGridRow.formatFactor(row.selectedUnit!.toItemBaseQuantity(row.quantity.toDouble()))} ${row.itemBaseUnit?.displayLabel ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Col 7: Delete (×)
          SizedBox(
            width: 44,
            child: IconButton(
              key: ValueKey('delete_${row.rowKey}'),
              tooltip: l10n.purchaseGridDeleteColumn,
              visualDensity: VisualDensity.compact,
              onPressed: widget.enabled ? widget.onDeleteRow : null,
              icon: Icon(
                Icons.close_rounded,
                size: 18,
                color: tokens['danger'],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineUnitCell extends StatelessWidget {
  final InvoiceGridRow row;
  final bool enabled;
  final ValueChanged<UnitEntity> onUnitSelected;

  const _InlineUnitCell({
    required this.row,
    required this.enabled,
    required this.onUnitSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final units = row.attachedUnits;

    if (!enabled || units.isEmpty) {
      return Container(
        height: 40,
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(BkRadius.sm),
          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.6)),
        ),
        child: Text(
          row.item == null ? '—' : l10n.purchaseGridNoUnits,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    final hasFocus = row.unitFocus.hasFocus;
    final label = row.selectedUnit != null
        ? InvoiceGridRow.formatUnitWithFactor(row.selectedUnit!)
        : l10n.purchaseGridUnitColumn;

    return Focus(
      focusNode: row.unitFocus,
      child: PopupMenuButton<UnitEntity>(
        key: ValueKey('unit_${row.rowKey}'),
        tooltip: l10n.purchaseGridUnitColumn,
        initialValue: row.selectedUnit,
        onSelected: (unit) {
          onUnitSelected(unit);
          row.unitFocus.requestFocus();
        },
        itemBuilder: (context) => units
            .map(
              (unit) => PopupMenuItem<UnitEntity>(
                value: unit,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        InvoiceGridRow.formatUnitWithFactor(unit),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (unit == row.selectedUnit)
                      Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                  ],
                ),
              ),
            )
            .toList(growable: false),
        child: Container(
          height: 40,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: hasFocus
                ? theme.colorScheme.primary.withValues(alpha: 0.08)
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(BkRadius.sm),
            border: Border.all(
              color: hasFocus
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline,
              width: hasFocus ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: hasFocus ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              Icon(
                Icons.unfold_more_rounded,
                size: 18,
                color: hasFocus
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
