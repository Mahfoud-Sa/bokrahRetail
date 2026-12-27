import 'package:bokrah_retailer/app/features/purchases/data/datasources/purchase_invoices_local_datasource.dart';
import 'package:bokrah_retailer/app/features/purchases/data/models/purchase_invoice_model.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/repositories/purchase_invoices_repository.dart';
import 'package:bokrah_retailer/app/features/sync/data/services/sync_outbox_recorder.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_operation.dart';

class PurchaseInvoicesRepositoryImpl implements PurchaseInvoicesRepository {
  final PurchaseInvoicesLocalDataSource _localDataSource;
  final SyncOutboxRecorder _outboxRecorder;

  PurchaseInvoicesRepositoryImpl({
    required PurchaseInvoicesLocalDataSource localDataSource,
    SyncOutboxRecorder? outboxRecorder,
  })  : _localDataSource = localDataSource,
        _outboxRecorder = outboxRecorder ?? SyncOutboxRecorder();

  @override
  Future<List<PurchaseInvoiceEntity>> getAllPurchaseInvoices() =>
      _localDataSource.getAllPurchaseInvoices();

  @override
  Future<PurchaseInvoiceEntity?> getPurchaseInvoiceById(int id) =>
      _localDataSource.getPurchaseInvoiceById(id);

  @override
  Future<PurchaseInvoiceEntity?> savePurchaseInvoice(
    PurchaseInvoiceEntity invoice,
  ) async {
    final saved = await _localDataSource.savePurchaseInvoice(
      PurchaseInvoiceModel.fromEntity(invoice),
    );
    if (saved != null && saved.id != null) {
      await _outboxRecorder.record(
        entityType: SyncEntityType.purchaseInvoice,
        operationType: SyncOperationType.create,
        localEntityId: saved.id!,
        payload: saved.toMap(),
      );
    }
    return saved;
  }
}
