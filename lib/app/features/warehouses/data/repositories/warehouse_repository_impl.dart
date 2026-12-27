import 'package:bokrah_retailer/app/features/sync/data/services/sync_outbox_recorder.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_operation.dart';
import 'package:bokrah_retailer/app/features/warehouses/data/datasources/warehouse_local_datasource.dart';
import 'package:bokrah_retailer/app/features/warehouses/data/models/warehouse_model.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/repositories/warehouse_repository.dart';

class WarehouseRepositoryImpl implements WarehouseRepository {
  final WarehouseLocalDataSource localDataSource;
  final SyncOutboxRecorder _outboxRecorder;

  WarehouseRepositoryImpl({
    required this.localDataSource,
    SyncOutboxRecorder? outboxRecorder,
  }) : _outboxRecorder = outboxRecorder ?? SyncOutboxRecorder();

  @override
  Future<List<WarehouseEntity>> getAllWarehouses() =>
      localDataSource.getAllWarehouses();

  @override
  Future<WarehouseEntity?> getWarehouseById(int id) =>
      localDataSource.getWarehouseById(id);

  @override
  Future<WarehouseEntity?> saveWarehouse(WarehouseEntity warehouse) async {
    final saved = await localDataSource.saveWarehouse(
      WarehouseModel.fromEntity(warehouse),
    );
    if (saved != null && saved.id != null) {
      await _outboxRecorder.record(
        entityType: SyncEntityType.warehouse,
        operationType: SyncOperationType.create,
        localEntityId: saved.id!,
        payload: saved.toMap(),
      );
    }
    return saved;
  }

  @override
  Future<bool> updateWarehouse(WarehouseEntity warehouse) async {
    final model = WarehouseModel.fromEntity(warehouse);
    final updated = await localDataSource.updateWarehouse(model);
    if (updated && model.id != null) {
      await _outboxRecorder.record(
        entityType: SyncEntityType.warehouse,
        operationType: SyncOperationType.update,
        localEntityId: model.id!,
        payload: model.toMap(),
      );
    }
    return updated;
  }

  @override
  Future<bool> deleteWarehouse(int id) async {
    final deleted = await localDataSource.deleteWarehouse(id);
    if (deleted) {
      await _outboxRecorder.record(
        entityType: SyncEntityType.warehouse,
        operationType: SyncOperationType.delete,
        localEntityId: id,
        payload: {'id': id},
      );
    }
    return deleted;
  }

  @override
  Future<bool> setDefaultWarehouse(int id) async {
    final updated = await localDataSource.setDefaultWarehouse(id);
    if (updated) {
      final warehouse = await localDataSource.getWarehouseById(id);
      if (warehouse != null) {
        await _outboxRecorder.record(
          entityType: SyncEntityType.warehouse,
          operationType: SyncOperationType.update,
          localEntityId: id,
          payload: warehouse.toMap(),
        );
      }
    }
    return updated;
  }
}
