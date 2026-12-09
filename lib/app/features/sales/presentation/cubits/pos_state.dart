import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/cart_item_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/pos_calculator.dart';
import 'package:equatable/equatable.dart';

sealed class PosState extends Equatable {
  const PosState();

  @override
  List<Object?> get props => [];
}

class PosInitial extends PosState {
  const PosInitial();
}

class PosLoading extends PosState {
  const PosLoading();
}

class PosLoaded extends PosState {
  final List<ItemEntity> catalogItems;
  final List<CartItemEntity> cartItems;
  final String searchQuery;
  final bool inStockOnly;
  final double discount;
  final bool isTaxEnabled;
  final double taxRate;
  final String currencyCode;
  final bool isSubmitting;

  const PosLoaded({
    required this.catalogItems,
    this.cartItems = const [],
    this.searchQuery = '',
    this.inStockOnly = false,
    this.discount = 0.0,
    this.isTaxEnabled = true,
    this.taxRate = 0.0,
    this.currencyCode = 'YER',
    this.isSubmitting = false,
  });

  PosTotals get totals => PosCalculator.calculate(
    items: cartItems,
    discount: discount,
    isTaxEnabled: isTaxEnabled,
    taxRate: taxRate,
  );

  List<ItemEntity> get filteredCatalogItems {
    final normalized = searchQuery.trim().toLowerCase();
    return catalogItems
        .where((item) {
          if (inStockOnly && item.quantity <= 0) return false;
          if (normalized.isEmpty) return true;

          if (item.name.toLowerCase().contains(normalized)) return true;
          if ((item.effectiveSubname ?? '').toLowerCase().contains(
            normalized,
          )) {
            return true;
          }
          if ((item.brand ?? '').toLowerCase().contains(normalized)) {
            return true;
          }
          if ((item.effectiveCompany ?? '').toLowerCase().contains(
            normalized,
          )) {
            return true;
          }
          if ((item.qrCode ?? '').toLowerCase().contains(normalized)) {
            return true;
          }
          if (item.barcodes.any((b) => b.toLowerCase().contains(normalized))) {
            return true;
          }
          if (item.popularNames.any(
            (p) => p.toLowerCase().contains(normalized),
          )) {
            return true;
          }
          return false;
        })
        .toList(growable: false);
  }

  int quantityInCart(int? itemId) {
    if (itemId == null) return 0;
    for (final entry in cartItems) {
      if (entry.item.id == itemId) return entry.quantity;
    }
    return 0;
  }

  PosLoaded copyWith({
    List<ItemEntity>? catalogItems,
    List<CartItemEntity>? cartItems,
    String? searchQuery,
    bool? inStockOnly,
    double? discount,
    bool? isTaxEnabled,
    double? taxRate,
    String? currencyCode,
    bool? isSubmitting,
  }) {
    return PosLoaded(
      catalogItems: catalogItems ?? this.catalogItems,
      cartItems: cartItems ?? this.cartItems,
      searchQuery: searchQuery ?? this.searchQuery,
      inStockOnly: inStockOnly ?? this.inStockOnly,
      discount: discount ?? this.discount,
      isTaxEnabled: isTaxEnabled ?? this.isTaxEnabled,
      taxRate: taxRate ?? this.taxRate,
      currencyCode: currencyCode ?? this.currencyCode,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }

  @override
  List<Object?> get props => [
    catalogItems,
    cartItems,
    searchQuery,
    inStockOnly,
    discount,
    isTaxEnabled,
    taxRate,
    currencyCode,
    isSubmitting,
  ];
}

class PosError extends PosState {
  final String message;

  const PosError(this.message);

  @override
  List<Object?> get props => [message];
}
