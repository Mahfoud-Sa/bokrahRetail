import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/cart_item_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/sale_usecases.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/cubits/pos_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum PosCartFeedback { added, outOfStock, stockLimitReached, barcodeNotFound }

class PosCubit extends Cubit<PosState> {
  final ItemsService _itemsService;
  final CompleteSaleUseCase _completeSaleUseCase;

  PosCubit({
    required ItemsService itemsService,
    required CompleteSaleUseCase completeSaleUseCase,
  }) : _itemsService = itemsService,
       _completeSaleUseCase = completeSaleUseCase,
       super(const PosInitial());

  Future<void> loadCatalog({
    bool? isTaxEnabled,
    double? taxRate,
    String? currencyCode,
  }) async {
    final previous = state is PosLoaded ? state as PosLoaded : null;
    if (previous == null) {
      emit(const PosLoading());
    }

    try {
      final items = await _itemsService.getAllItems();
      final itemsById = <int, ItemEntity>{
        for (final item in items)
          if (item.id != null) item.id!: item,
      };

      final syncedCart = <CartItemEntity>[];
      if (previous != null) {
        for (final entry in previous.cartItems) {
          final fresh = entry.item.id != null
              ? itemsById[entry.item.id!]
              : null;
          if (fresh == null || fresh.quantity <= 0) continue;
          final clampedQty = entry.quantity > fresh.quantity
              ? fresh.quantity
              : entry.quantity;
          syncedCart.add(CartItemEntity(item: fresh, quantity: clampedQty));
        }
      }

      emit(
        PosLoaded(
          catalogItems: items,
          cartItems: syncedCart,
          searchQuery: previous?.searchQuery ?? '',
          inStockOnly: previous?.inStockOnly ?? false,
          discount: previous?.discount ?? 0.0,
          isTaxEnabled: isTaxEnabled ?? previous?.isTaxEnabled ?? true,
          taxRate: taxRate ?? previous?.taxRate ?? 0.0,
          currencyCode: currencyCode ?? previous?.currencyCode ?? 'YER',
        ),
      );
    } catch (e) {
      emit(PosError(e.toString()));
    }
  }

  void updateStorePricingConfig({
    required bool isTaxEnabled,
    required double taxRate,
    required String currencyCode,
  }) {
    final current = state;
    if (current is! PosLoaded) return;
    if (current.isTaxEnabled == isTaxEnabled &&
        current.taxRate == taxRate &&
        current.currencyCode == currencyCode) {
      return;
    }
    emit(
      current.copyWith(
        isTaxEnabled: isTaxEnabled,
        taxRate: taxRate,
        currencyCode: currencyCode,
      ),
    );
  }

  void setSearchQuery(String query) {
    final current = state;
    if (current is! PosLoaded) return;
    emit(current.copyWith(searchQuery: query));
  }

  void setInStockOnly(bool inStockOnly) {
    final current = state;
    if (current is! PosLoaded) return;
    emit(current.copyWith(inStockOnly: inStockOnly));
  }

  PosCartFeedback addItemToCart(ItemEntity item) {
    final current = state;
    if (current is! PosLoaded) return PosCartFeedback.outOfStock;

    if (item.quantity <= 0) {
      return PosCartFeedback.outOfStock;
    }

    final updatedCart = List<CartItemEntity>.from(current.cartItems);
    final existingIndex = updatedCart.indexWhere(
      (entry) => entry.item.id == item.id,
    );

    if (existingIndex != -1) {
      final existing = updatedCart[existingIndex];
      if (existing.quantity >= item.quantity) {
        return PosCartFeedback.stockLimitReached;
      }
      updatedCart[existingIndex] = existing.copyWith(
        item: item,
        quantity: existing.quantity + 1,
      );
    } else {
      updatedCart.add(CartItemEntity(item: item, quantity: 1));
    }

    emit(current.copyWith(cartItems: updatedCart));
    return PosCartFeedback.added;
  }

  PosCartFeedback addByBarcode(String rawCode) {
    final current = state;
    if (current is! PosLoaded) return PosCartFeedback.barcodeNotFound;

    final code = rawCode.trim().toLowerCase();
    if (code.isEmpty) return PosCartFeedback.barcodeNotFound;

    for (final item in current.catalogItems) {
      final matchesBarcode = item.barcodes.any(
        (b) => b.trim().toLowerCase() == code,
      );
      final matchesQr = (item.qrCode ?? '').trim().toLowerCase() == code;
      if (matchesBarcode || matchesQr) {
        return addItemToCart(item);
      }
    }

    return PosCartFeedback.barcodeNotFound;
  }

  PosCartFeedback incrementItem(int itemId) {
    final current = state;
    if (current is! PosLoaded) return PosCartFeedback.outOfStock;

    final index = current.cartItems.indexWhere(
      (entry) => entry.item.id == itemId,
    );
    if (index == -1) return PosCartFeedback.outOfStock;

    final entry = current.cartItems[index];
    if (!entry.canIncrement) {
      return PosCartFeedback.stockLimitReached;
    }

    final updatedCart = List<CartItemEntity>.from(current.cartItems);
    updatedCart[index] = entry.copyWith(quantity: entry.quantity + 1);
    emit(current.copyWith(cartItems: updatedCart));
    return PosCartFeedback.added;
  }

  void decrementItem(int itemId) {
    final current = state;
    if (current is! PosLoaded) return;

    final index = current.cartItems.indexWhere(
      (entry) => entry.item.id == itemId,
    );
    if (index == -1) return;

    final updatedCart = List<CartItemEntity>.from(current.cartItems);
    final entry = updatedCart[index];
    if (entry.quantity <= 1) {
      updatedCart.removeAt(index);
    } else {
      updatedCart[index] = entry.copyWith(quantity: entry.quantity - 1);
    }

    final nextDiscount = updatedCart.isEmpty ? 0.0 : current.discount;
    emit(current.copyWith(cartItems: updatedCart, discount: nextDiscount));
  }

  void removeItem(int itemId) {
    final current = state;
    if (current is! PosLoaded) return;

    final updatedCart = current.cartItems
        .where((entry) => entry.item.id != itemId)
        .toList(growable: false);
    final nextDiscount = updatedCart.isEmpty ? 0.0 : current.discount;
    emit(current.copyWith(cartItems: updatedCart, discount: nextDiscount));
  }

  void clearCart() {
    final current = state;
    if (current is! PosLoaded) return;
    emit(current.copyWith(cartItems: const [], discount: 0.0));
  }

  void setDiscount(double value) {
    final current = state;
    if (current is! PosLoaded) return;
    final sanitized = value.isNaN || value.isInfinite || value < 0
        ? 0.0
        : value;
    emit(current.copyWith(discount: sanitized));
  }

  Future<SaleCompletionResult> completeCashSale({
    required double amountReceived,
    String? cashierName,
    String? customerName,
    String? notes,
  }) async {
    final current = state;
    if (current is! PosLoaded) {
      return const SaleCompletionResult.failure(SaleFailureCode.emptyCart);
    }

    emit(current.copyWith(isSubmitting: true));

    try {
      final result = await _completeSaleUseCase(
        CompleteSaleParams(
          cartItems: current.cartItems,
          discount: current.discount,
          isTaxEnabled: current.isTaxEnabled,
          taxRate: current.taxRate,
          amountReceived: amountReceived,
          paymentMethod: SalePaymentMethod.cash,
          currencyCode: current.currencyCode,
          cashierName: cashierName,
          customerName: customerName,
          notes: notes,
        ),
      );

      final refreshedItems = await _itemsService.getAllItems();

      if (result.isSuccess) {
        emit(
          current.copyWith(
            catalogItems: refreshedItems,
            cartItems: const [],
            discount: 0.0,
            isSubmitting: false,
          ),
        );
      } else {
        emit(
          current.copyWith(catalogItems: refreshedItems, isSubmitting: false),
        );
      }

      return result;
    } catch (_) {
      emit(current.copyWith(isSubmitting: false));
      return const SaleCompletionResult.failure(SaleFailureCode.saveFailed);
    }
  }
}
