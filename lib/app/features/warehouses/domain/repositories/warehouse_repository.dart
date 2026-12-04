import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';

/// Repository contract for managing store warehouses.
abstract class WarehouseRepository {
  Future<List<WarehouseEntity>> getAllWarehouses();
  Future<WarehouseEntity?> getWarehouseById(int id);
  Future<WarehouseEntity?> saveWarehouse(WarehouseEntity warehouse);
  Future<bool> updateWarehouse(WarehouseEntity warehouse);
  Future<bool> deleteWarehouse(int id);
  Future<bool> setDefaultWarehouse(int id);
}
