import 'package:bokrah_retailer/app/features/sales/data/datasources/sales_local_datasource.dart';
import 'package:bokrah_retailer/app/features/sales/data/models/sale_model.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/repositories/sales_repository.dart';

class SalesRepositoryImpl implements SalesRepository {
  final SalesLocalDataSource _localDataSource;

  SalesRepositoryImpl({required SalesLocalDataSource localDataSource})
    : _localDataSource = localDataSource;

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
    return _localDataSource.saveSale(SaleModel.fromEntity(sale));
  }
}
