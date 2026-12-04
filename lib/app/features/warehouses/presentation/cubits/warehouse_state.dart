import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:equatable/equatable.dart';

abstract class WarehouseState extends Equatable {
  const WarehouseState();

  @override
  List<Object?> get props => [];
}

class WarehouseInitial extends WarehouseState {
  const WarehouseInitial();
}

class WarehouseLoading extends WarehouseState {
  const WarehouseLoading();
}

class WarehouseLoaded extends WarehouseState {
  final List<WarehouseEntity> warehouses;

  const WarehouseLoaded(this.warehouses);

  int get totalCount => warehouses.length;
  int get activeCount => warehouses.where((w) => w.isActive).length;

  WarehouseEntity? get defaultWarehouse {
    for (final w in warehouses) {
      if (w.isDefault) return w;
    }
    return warehouses.isNotEmpty ? warehouses.first : null;
  }

  @override
  List<Object?> get props => [warehouses];
}

class WarehouseError extends WarehouseState {
  final String message;

  const WarehouseError(this.message);

  @override
  List<Object?> get props => [message];
}
