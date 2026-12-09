import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_cubit.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/sale_usecases.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/cubits/pos_cubit.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/cubits/pos_state.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/widgets/pos_cart_panel.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/widgets/pos_checkout_dialog.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/widgets/pos_item_tile.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/widgets/sale_receipt_dialog.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/features/users/presentation/cubits/session_cubit.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PosPage extends StatelessWidget {
  final bool showAppBar;
  final PosCubit? cubit;
  final VoidCallback? onOpenSalesHistory;

  const PosPage({
    super.key,
    this.showAppBar = true,
    this.cubit,
    this.onOpenSalesHistory,
  });

  @override
  Widget build(BuildContext context) {
    final store = _readActiveStore(context);

    if (cubit != null) {
      return BlocProvider<PosCubit>.value(
        value: cubit!,
        child: _PosView(
          showAppBar: showAppBar,
          onOpenSalesHistory: onOpenSalesHistory,
        ),
      );
    }

    final primaryCurrency = _readPrimaryCurrencyCode(context, store);

    return BlocProvider<PosCubit>(
      create: (_) => singelton<PosCubit>()
        ..loadCatalog(
          isTaxEnabled: store?.isTaxEnabled ?? true,
          taxRate: store?.taxRate ?? 15.0,
          currencyCode: primaryCurrency,
        ),
      child: _PosView(
        showAppBar: showAppBar,
        onOpenSalesHistory: onOpenSalesHistory,
      ),
    );
  }

  static StoreEntity? _readActiveStore(BuildContext context) {
    try {
      final storeState = context.read<StoreCubit>().state;
      if (storeState is StoreLoaded && storeState.hasStore) {
        return storeState.activeStore;
      }
    } catch (_) {}
    return null;
  }

  static String _readPrimaryCurrencyCode(
    BuildContext context,
    StoreEntity? store,
  ) {
    try {
      return context.read<CurrencyCubit>().state.primaryCurrency.code;
    } catch (_) {
      return store?.currencyCode ?? 'YER';
    }
  }
}

class _PosView extends StatefulWidget {
  final bool showAppBar;
  final VoidCallback? onOpenSalesHistory;

  const _PosView({required this.showAppBar, this.onOpenSalesHistory});

  @override
  State<_PosView> createState() => _PosViewState();
}

class _PosViewState extends State<_PosView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  StoreEntity? _readActiveStore() {
    try {
      final storeState = context.read<StoreCubit>().state;
      if (storeState is StoreLoaded && storeState.hasStore) {
        return storeState.activeStore;
      }
    } catch (_) {}
    return null;
  }

  List<CurrencyEntity> _readCurrencies() {
    try {
      return context.read<CurrencyCubit>().state.currencies;
    } catch (_) {
      return CurrencyEntity.defaultCurrencies;
    }
  }

  String? _readCashierName() {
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

  void _handleCartFeedback(PosCartFeedback feedback) {
    final l10n = AppLocalizations.of(context)!;
    switch (feedback) {
      case PosCartFeedback.added:
        break;
      case PosCartFeedback.outOfStock:
        _showSnack(l10n.posOutOfStockMessage, isError: true);
      case PosCartFeedback.stockLimitReached:
        _showSnack(l10n.posStockLimitReached, isError: true);
      case PosCartFeedback.barcodeNotFound:
        _showSnack(l10n.posBarcodeNotFound, isError: true);
    }
  }

  void _onItemTap(ItemEntity item) {
    final feedback = context.read<PosCubit>().addItemToCart(item);
    _handleCartFeedback(feedback);
  }

  void _onSearchSubmitted(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;

    final cubit = context.read<PosCubit>();
    final feedback = cubit.addByBarcode(trimmed);
    if (feedback == PosCartFeedback.added) {
      _searchController.clear();
      cubit.setSearchQuery('');
      return;
    }
    if (feedback != PosCartFeedback.barcodeNotFound) {
      _handleCartFeedback(feedback);
    }
  }

  Future<void> _confirmClearCart() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.lg),
        ),
        title: Text(l10n.posClearCartConfirmTitle),
        content: Text(l10n.posClearCartConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(l10n.posClearCart),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      context.read<PosCubit>().clearCart();
    }
  }

  Future<void> _startCheckout(PosLoaded state) async {
    if (state.cartItems.isEmpty) return;

    final allowed = await AppAccessGuard.requireStore(
      context: context,
      returnRoute: '/pos',
    );
    if (!allowed || !mounted) return;

    final checkoutInput = await showDialog<PosCheckoutInput>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PosCheckoutDialog(
        totals: state.totals,
        currencyCode: state.currencyCode,
        currencies: _readCurrencies(),
      ),
    );
    if (checkoutInput == null || !mounted) return;

    final cubit = context.read<PosCubit>();
    final result = await cubit.completeCashSale(
      amountReceived: checkoutInput.amountReceived,
      cashierName: _readCashierName(),
      customerName: checkoutInput.customerName,
      notes: checkoutInput.notes,
    );

    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;

    if (result.isSuccess && result.sale != null) {
      _showSnack(l10n.posSaleCompletedSuccess);
      await showDialog<void>(
        context: context,
        builder: (_) => SaleReceiptDialog(
          sale: result.sale!,
          store: _readActiveStore(),
          showNewSaleAction: true,
        ),
      );
      return;
    }

    switch (result.failureCode) {
      case SaleFailureCode.insufficientPayment:
        _showSnack(l10n.posInsufficientPayment, isError: true);
      case SaleFailureCode.insufficientStock:
      case SaleFailureCode.itemNotFound:
        _showSnack(l10n.posStockChangedError, isError: true);
      default:
        _showSnack(l10n.posSaleFailedError, isError: true);
    }
  }

  Widget _buildCatalogPane(BuildContext context, PosLoaded state) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final items = state.filteredCatalogItems;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Search & Filter Toolbar
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: l10n.posSearchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: state.searchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            context.read<PosCubit>().setSearchQuery('');
                          },
                          icon: const Icon(Icons.clear),
                        )
                      : const Icon(Icons.qr_code_scanner_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(BkRadius.md),
                  ),
                  isDense: true,
                ),
                onChanged: (v) => context.read<PosCubit>().setSearchQuery(v),
                onSubmitted: _onSearchSubmitted,
              ),
            ),
            const SizedBox(width: BkSpace.sm),
            IconButton.outlined(
              tooltip: l10n.retry,
              onPressed: () {
                final store = _readActiveStore();
                context.read<PosCubit>().loadCatalog(
                  isTaxEnabled: store?.isTaxEnabled,
                  taxRate: store?.taxRate,
                  currencyCode: PosPage._readPrimaryCurrencyCode(
                    context,
                    store,
                  ),
                );
              },
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: BkSpace.sm),
        Wrap(
          spacing: BkSpace.xs,
          runSpacing: BkSpace.xs,
          children: [
            ChoiceChip(
              label: Text(l10n.posAllItems),
              selected: !state.inStockOnly,
              onSelected: (_) => context.read<PosCubit>().setInStockOnly(false),
            ),
            ChoiceChip(
              label: Text(l10n.posInStockOnly),
              selected: state.inStockOnly,
              onSelected: (_) => context.read<PosCubit>().setInStockOnly(true),
            ),
          ],
        ),
        const SizedBox(height: BkSpace.md),

        // Catalog Grid
        Expanded(
          child: state.catalogItems.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 56,
                        color: theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.5,
                        ),
                      ),
                      const SizedBox(height: BkSpace.sm),
                      Text(
                        l10n.posNoCatalogItemsTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: BkSpace.xs),
                      Text(
                        l10n.posNoCatalogItemsSubtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : items.isEmpty
              ? Center(
                  child: Text(
                    l10n.posNoMatchingItems,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth >= 900
                        ? 4
                        : constraints.maxWidth >= 620
                        ? 3
                        : constraints.maxWidth >= 380
                        ? 2
                        : 1;
                    return GridView.builder(
                      itemCount: items.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: BkSpace.sm,
                        mainAxisSpacing: BkSpace.sm,
                        mainAxisExtent: 142,
                      ),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return PosItemTile(
                          item: item,
                          quantityInCart: state.quantityInCart(item.id),
                          currencyCode: state.currencyCode,
                          onTap: () => _onItemTap(item),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCartPane(BuildContext context, PosLoaded state) {
    final cubit = context.read<PosCubit>();
    return PosCartPanel(
      cartItems: state.cartItems,
      totals: state.totals,
      discount: state.discount,
      currencyCode: state.currencyCode,
      isSubmitting: state.isSubmitting,
      onIncrement: (itemId) => _handleCartFeedback(cubit.incrementItem(itemId)),
      onDecrement: cubit.decrementItem,
      onRemove: cubit.removeItem,
      onClearCart: _confirmClearCart,
      onDiscountChanged: cubit.setDiscount,
      onCheckout: () => _startCheckout(state),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final body = BlocBuilder<PosCubit, PosState>(
      builder: (context, state) {
        if (state is PosInitial || state is PosLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is PosError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(state.message),
                const SizedBox(height: BkSpace.sm),
                FilledButton(
                  onPressed: () => context.read<PosCubit>().loadCatalog(),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          );
        }

        final loaded = state as PosLoaded;

        return Padding(
          padding: const EdgeInsets.all(BkSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.showAppBar) ...[
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.posTitle,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.posSubtitle,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.onOpenSalesHistory != null)
                      OutlinedButton.icon(
                        onPressed: widget.onOpenSalesHistory,
                        icon: const Icon(Icons.receipt_long_outlined),
                        label: Text(l10n.salesHistoryTitle),
                      ),
                  ],
                ),
                const SizedBox(height: BkSpace.md),
              ],
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 900) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 3,
                            child: _buildCatalogPane(context, loaded),
                          ),
                          const SizedBox(width: BkSpace.md),
                          SizedBox(
                            width: 380,
                            child: _buildCartPane(context, loaded),
                          ),
                        ],
                      );
                    }

                    return DefaultTabController(
                      length: 2,
                      child: Column(
                        children: [
                          TabBar(
                            tabs: [
                              Tab(text: l10n.posItemsCountLabel),
                              Tab(
                                text:
                                    '${l10n.posCartTitle} (${loaded.totals.totalQuantity})',
                              ),
                            ],
                          ),
                          const SizedBox(height: BkSpace.sm),
                          Expanded(
                            child: TabBarView(
                              children: [
                                _buildCatalogPane(context, loaded),
                                _buildCartPane(context, loaded),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    if (!widget.showAppBar) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.posTitle)),
      body: body,
    );
  }
}
