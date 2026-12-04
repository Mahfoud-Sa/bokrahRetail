import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';

/// Filter options for item stock health inside a warehouse.
enum WarehouseStockFilter { all, inStock, lowStock, outOfStock }

/// Aggregated inventory statistics and item membership for a [WarehouseEntity].
class WarehouseStatistics {
  static const int defaultLowStockThreshold = 5;

  final List<ItemEntity> items;
  final int totalItemsCount;
  final int totalQuantity;
  final double totalRetailValue;
  final double totalCostValue;
  final double estimatedProfit;
  final int inStockCount;
  final int lowStockCount;
  final int outOfStockCount;
  final int lowStockThreshold;

  const WarehouseStatistics({
    required this.items,
    required this.totalItemsCount,
    required this.totalQuantity,
    required this.totalRetailValue,
    required this.totalCostValue,
    required this.estimatedProfit,
    required this.inStockCount,
    required this.lowStockCount,
    required this.outOfStockCount,
    this.lowStockThreshold = defaultLowStockThreshold,
  });

  double get inStockRatio =>
      totalItemsCount == 0 ? 0.0 : inStockCount / totalItemsCount;

  double get lowStockRatio =>
      totalItemsCount == 0 ? 0.0 : lowStockCount / totalItemsCount;

  double get outOfStockRatio =>
      totalItemsCount == 0 ? 0.0 : outOfStockCount / totalItemsCount;

  /// Computes warehouse membership and inventory statistics.
  ///
  /// Items with `item.warehouseId == warehouse.id` belong to this warehouse.
  /// Unassigned items (`item.warehouseId == null`) are attributed to the
  /// default warehouse (`warehouse.isDefault == true`).
  factory WarehouseStatistics.fromItems({
    required WarehouseEntity warehouse,
    required List<ItemEntity> allItems,
    int lowStockThreshold = defaultLowStockThreshold,
  }) {
    final warehouseItems = allItems.where((item) {
      if (warehouse.id != null && item.warehouseId == warehouse.id) {
        return true;
      }
      if (warehouse.isDefault && item.warehouseId == null) {
        return true;
      }
      return false;
    }).toList();

    var totalQty = 0;
    var retailValue = 0.0;
    var costValue = 0.0;
    var inStock = 0;
    var lowStock = 0;
    var outOfStock = 0;

    for (final item in warehouseItems) {
      final qty = item.quantity < 0 ? 0 : item.quantity;
      totalQty += qty;
      retailValue += item.sellPrice * qty;
      costValue += item.purchasePrice * qty;

      if (qty <= 0) {
        outOfStock++;
      } else if (qty <= lowStockThreshold) {
        lowStock++;
      } else {
        inStock++;
      }
    }

    return WarehouseStatistics(
      items: warehouseItems,
      totalItemsCount: warehouseItems.length,
      totalQuantity: totalQty,
      totalRetailValue: retailValue,
      totalCostValue: costValue,
      estimatedProfit: retailValue - costValue,
      inStockCount: inStock,
      lowStockCount: lowStock,
      outOfStockCount: outOfStock,
      lowStockThreshold: lowStockThreshold,
    );
  }

  /// Filters [items] by search query and stock health.
  List<ItemEntity> filterItems({
    String query = '',
    WarehouseStockFilter stockFilter = WarehouseStockFilter.all,
  }) {
    final normalized = query.trim().toLowerCase();
    return items.where((item) {
      final qty = item.quantity < 0 ? 0 : item.quantity;
      final matchesStock = switch (stockFilter) {
        WarehouseStockFilter.all => true,
        WarehouseStockFilter.inStock => qty > lowStockThreshold,
        WarehouseStockFilter.lowStock => qty > 0 && qty <= lowStockThreshold,
        WarehouseStockFilter.outOfStock => qty <= 0,
      };
      if (!matchesStock) return false;
      if (normalized.isEmpty) return true;
      return item.name.toLowerCase().contains(normalized) ||
          (item.brand?.toLowerCase().contains(normalized) ?? false) ||
          (item.company?.toLowerCase().contains(normalized) ?? false) ||
          item.barcodes.any((b) => b.toLowerCase().contains(normalized));
    }).toList();
  }
}
