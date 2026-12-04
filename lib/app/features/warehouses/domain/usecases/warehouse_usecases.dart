import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/repositories/warehouse_repository.dart';

class GetAllWarehousesUseCase {
  final WarehouseRepository repository;

  const GetAllWarehousesUseCase(this.repository);

  Future<List<WarehouseEntity>> call() => repository.getAllWarehouses();
}

class SaveWarehouseUseCase {
  final WarehouseRepository repository;

  const SaveWarehouseUseCase(this.repository);

  Future<WarehouseEntity?> call(WarehouseEntity warehouse) =>
      repository.saveWarehouse(warehouse);
}

class UpdateWarehouseUseCase {
  final WarehouseRepository repository;

  const UpdateWarehouseUseCase(this.repository);

  Future<bool> call(WarehouseEntity warehouse) =>
      repository.updateWarehouse(warehouse);
}

class DeleteWarehouseUseCase {
  final WarehouseRepository repository;

  const DeleteWarehouseUseCase(this.repository);

  Future<bool> call(int id) => repository.deleteWarehouse(id);
}

class SetDefaultWarehouseUseCase {
  final WarehouseRepository repository;

  const SetDefaultWarehouseUseCase(this.repository);

  Future<bool> call(int id) => repository.setDefaultWarehouse(id);
}

/// Filter options for warehouse status.
enum WarehouseStatusFilter { all, active, inactive }

/// Pure search and status filter over a list of warehouses.
class SearchWarehousesUseCase {
  const SearchWarehousesUseCase();

  List<WarehouseEntity> call(
    List<WarehouseEntity> warehouses, {
    String query = '',
    WarehouseStatusFilter statusFilter = WarehouseStatusFilter.all,
  }) {
    final normalized = query.trim().toLowerCase();

    return warehouses.where((warehouse) {
      final matchesStatus = switch (statusFilter) {
        WarehouseStatusFilter.all => true,
        WarehouseStatusFilter.active => warehouse.isActive,
        WarehouseStatusFilter.inactive => !warehouse.isActive,
      };
      if (!matchesStatus) return false;

      if (normalized.isEmpty) return true;
      return warehouse.name.toLowerCase().contains(normalized) ||
          warehouse.code.toLowerCase().contains(normalized) ||
          warehouse.address.toLowerCase().contains(normalized) ||
          warehouse.managerName.toLowerCase().contains(normalized) ||
          warehouse.phone.toLowerCase().contains(normalized);
    }).toList();
  }
}
