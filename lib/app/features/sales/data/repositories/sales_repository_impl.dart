import 'package:bokrah_retailer/app/features/sales/data/datasources/sales_local_datasource.dart';
import 'package:bokrah_retailer/app/features/sales/data/models/sale_model.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/repositories/sales_repository.dart';
import 'package:bokrah_retailer/app/features/sync/data/services/sync_outbox_recorder.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_operation.dart';

class SalesRepositoryImpl implements SalesRepository {
  final SalesLocalDataSource _localDataSource;
  final SyncOutboxRecorder _outboxRecorder;

  SalesRepositoryImpl({
    required SalesLocalDataSource localDataSource,
    SyncOutboxRecorder? outboxRecorder,
  })  : _localDataSource = localDataSource,
        _outboxRecorder = outboxRecorder ?? SyncOutboxRecorder();

  @override
  Future<List<SaleEntity>> getAllSales() async {
    return _localDataSource.getAllSales();
  }

  @override
  Future<SaleEntity?> getSaleById(int id) async {
    return _localDataSource.getSaleById(id);
  }

  @override
  Future<SaleEntity?> saveSale(SaleEntity sale) async {
    final saved = await _localDataSource.saveSale(SaleModel.fromEntity(sale));
    if (saved != null && saved.id != null) {
      await _outboxRecorder.record(
        entityType: SyncEntityType.sale,
        operationType: SyncOperationType.create,
        localEntityId: saved.id!,
        payload: saved.toMap(),
      );
    }
    return saved;
  }
}
