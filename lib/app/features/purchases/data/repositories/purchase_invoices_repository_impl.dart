import 'package:bokrah_retailer/app/features/purchases/data/datasources/purchase_invoices_local_datasource.dart';
import 'package:bokrah_retailer/app/features/purchases/data/models/purchase_invoice_model.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/repositories/purchase_invoices_repository.dart';

class PurchaseInvoicesRepositoryImpl implements PurchaseInvoicesRepository {
  final PurchaseInvoicesLocalDataSource _localDataSource;

  PurchaseInvoicesRepositoryImpl({
    required PurchaseInvoicesLocalDataSource localDataSource,
  }) : _localDataSource = localDataSource;

  @override
  Future<List<PurchaseInvoiceEntity>> getAllPurchaseInvoices() =>
      _localDataSource.getAllPurchaseInvoices();

  @override
  Future<PurchaseInvoiceEntity?> getPurchaseInvoiceById(int id) =>
      _localDataSource.getPurchaseInvoiceById(id);

  @override
  Future<PurchaseInvoiceEntity?> savePurchaseInvoice(
    PurchaseInvoiceEntity invoice,
  ) => _localDataSource.savePurchaseInvoice(
    PurchaseInvoiceModel.fromEntity(invoice),
  );
}
