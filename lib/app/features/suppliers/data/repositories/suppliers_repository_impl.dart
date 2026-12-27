import 'package:bokrah_retailer/app/features/suppliers/data/datasources/suppliers_local_datasource.dart';
import 'package:bokrah_retailer/app/features/suppliers/data/models/supplier_model.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/repositories/suppliers_repository.dart';
import 'package:bokrah_retailer/app/features/sync/data/services/sync_outbox_recorder.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_operation.dart';

class SuppliersRepositoryImpl implements SuppliersRepository {
  final SuppliersLocalDataSource _localDataSource;
  final SyncOutboxRecorder _outboxRecorder;

  SuppliersRepositoryImpl({
    required SuppliersLocalDataSource localDataSource,
    SyncOutboxRecorder? outboxRecorder,
  })  : _localDataSource = localDataSource,
        _outboxRecorder = outboxRecorder ?? SyncOutboxRecorder();

  @override
  Future<List<SupplierEntity>> getAllSuppliers() =>
      _localDataSource.getAllSuppliers();

  @override
  Future<SupplierEntity?> getSupplierById(int id) =>
      _localDataSource.getSupplierById(id);

  @override
  Future<SupplierEntity?> saveSupplier(SupplierEntity supplier) async {
    final saved = await _localDataSource.saveSupplier(
      SupplierModel.fromEntity(supplier),
    );
    if (saved != null && saved.id != null) {
      await _outboxRecorder.record(
        entityType: SyncEntityType.supplier,
        operationType: SyncOperationType.create,
        localEntityId: saved.id!,
        payload: saved.toMap(),
      );
    }
    return saved;
  }

  @override
  Future<bool> updateSupplier(SupplierEntity supplier) async {
    final model = SupplierModel.fromEntity(supplier);
    final updated = await _localDataSource.updateSupplier(model);
    if (updated && model.id != null) {
      await _outboxRecorder.record(
        entityType: SyncEntityType.supplier,
        operationType: SyncOperationType.update,
        localEntityId: model.id!,
        payload: model.toMap(),
      );
    }
    return updated;
  }

  @override
  Future<bool> deleteSupplier(int id) async {
    final deleted = await _localDataSource.deleteSupplier(id);
    if (deleted) {
      await _outboxRecorder.record(
        entityType: SyncEntityType.supplier,
        operationType: SyncOperationType.delete,
        localEntityId: id,
        payload: {'id': id},
      );
    }
    return deleted;
  }
}
