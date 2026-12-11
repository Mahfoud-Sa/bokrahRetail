import 'package:bokrah_retailer/app/features/suppliers/data/datasources/suppliers_local_datasource.dart';
import 'package:bokrah_retailer/app/features/suppliers/data/models/supplier_model.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/repositories/suppliers_repository.dart';

class SuppliersRepositoryImpl implements SuppliersRepository {
  final SuppliersLocalDataSource _localDataSource;

  const SuppliersRepositoryImpl({
    required SuppliersLocalDataSource localDataSource,
  }) : _localDataSource = localDataSource;

  @override
  Future<List<SupplierEntity>> getAllSuppliers() =>
      _localDataSource.getAllSuppliers();

  @override
  Future<SupplierEntity?> getSupplierById(int id) =>
      _localDataSource.getSupplierById(id);

  @override
  Future<SupplierEntity?> saveSupplier(SupplierEntity supplier) =>
      _localDataSource.saveSupplier(SupplierModel.fromEntity(supplier));

  @override
  Future<bool> updateSupplier(SupplierEntity supplier) =>
      _localDataSource.updateSupplier(SupplierModel.fromEntity(supplier));

  @override
  Future<bool> deleteSupplier(int id) => _localDataSource.deleteSupplier(id);
}
