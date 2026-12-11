import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';

/// Persistence contract for store suppliers.
abstract class SuppliersRepository {
  Future<List<SupplierEntity>> getAllSuppliers();
  Future<SupplierEntity?> getSupplierById(int id);
  Future<SupplierEntity?> saveSupplier(SupplierEntity supplier);
  Future<bool> updateSupplier(SupplierEntity supplier);
  Future<bool> deleteSupplier(int id);
}
