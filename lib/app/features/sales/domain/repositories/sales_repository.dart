import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';

/// Persistence contract for completed retail sales.
abstract class SalesRepository {
  Future<List<SaleEntity>> getAllSales();
  Future<SaleEntity?> getSaleById(int id);
  Future<SaleEntity?> saveSale(SaleEntity sale);
}
