import 'package:bokrah_retailer/app/features/warehouses/data/datasources/warehouse_local_datasource.dart';
import 'package:bokrah_retailer/app/features/warehouses/data/models/warehouse_model.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/repositories/warehouse_repository.dart';

class WarehouseRepositoryImpl implements WarehouseRepository {
  final WarehouseLocalDataSource localDataSource;

  const WarehouseRepositoryImpl({required this.localDataSource});

  @override
  Future<List<WarehouseEntity>> getAllWarehouses() =>
      localDataSource.getAllWarehouses();

  @override
  Future<WarehouseEntity?> getWarehouseById(int id) =>
      localDataSource.getWarehouseById(id);

  @override
  Future<WarehouseEntity?> saveWarehouse(WarehouseEntity warehouse) =>
      localDataSource.saveWarehouse(WarehouseModel.fromEntity(warehouse));

  @override
  Future<bool> updateWarehouse(WarehouseEntity warehouse) =>
      localDataSource.updateWarehouse(WarehouseModel.fromEntity(warehouse));

  @override
  Future<bool> deleteWarehouse(int id) => localDataSource.deleteWarehouse(id);

  @override
  Future<bool> setDefaultWarehouse(int id) =>
      localDataSource.setDefaultWarehouse(id);
}
