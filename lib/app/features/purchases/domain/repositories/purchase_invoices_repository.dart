import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';

/// Persistence contract for supplier Purchase Invoices.
abstract class PurchaseInvoicesRepository {
  Future<List<PurchaseInvoiceEntity>> getAllPurchaseInvoices();
  Future<PurchaseInvoiceEntity?> getPurchaseInvoiceById(int id);
  Future<PurchaseInvoiceEntity?> savePurchaseInvoice(
    PurchaseInvoiceEntity invoice,
  );
}
