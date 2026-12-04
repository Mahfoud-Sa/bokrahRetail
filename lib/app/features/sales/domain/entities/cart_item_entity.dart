import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:equatable/equatable.dart';

/// Represents an item currently staged in the active POS cart.
class CartItemEntity extends Equatable {
  final ItemEntity item;
  final int quantity;

  const CartItemEntity({required this.item, required this.quantity});

  int get itemId => item.id ?? 0;
  double get unitPrice => item.sellPrice;
  int get availableStock => item.quantity;
  bool get canIncrement => quantity < availableStock;
  double get lineTotal => ((unitPrice * quantity) * 100).roundToDouble() / 100;

  CartItemEntity copyWith({ItemEntity? item, int? quantity}) {
    return CartItemEntity(
      item: item ?? this.item,
      quantity: quantity ?? this.quantity,
    );
  }

  @override
  List<Object?> get props => [
    item.id,
    item.name,
    item.sellPrice,
    item.quantity,
    quantity,
  ];
}
