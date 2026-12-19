import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/sale_usecases.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_statistics.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum DashboardPeriod { today, last7Days, thisMonth, allTime }

class DashboardCubit extends Cubit<DashboardState> {
  final GetAllSalesUseCase _getSales;
  final GetAllPurchaseInvoicesUseCase _getPurchases;
  final ItemsService _itemsService;

  DashboardCubit({
    required GetAllSalesUseCase getSales,
    required GetAllPurchaseInvoicesUseCase getPurchases,
    required ItemsService itemsService,
  }) : _getSales = getSales,
       _getPurchases = getPurchases,
       _itemsService = itemsService,
       super(const DashboardLoading());
  DashboardPeriod _selectedPeriod = DashboardPeriod.thisMonth;

  Future<void> load() async {
    emit(const DashboardLoading());
    try {
      final results = await Future.wait([
        _getSales(),
        _getPurchases(),
        _itemsService.getAllItems(),
      ]);
      emit(
        DashboardLoaded(
          sales: results[0] as List<SaleEntity>,
          purchases: results[1] as List<PurchaseInvoiceEntity>,
          items: results[2] as List<ItemEntity>,
          period: _selectedPeriod,
        ),
      );
    } catch (error) {
      emit(DashboardError(error.toString()));
    }
  }

  void selectPeriod(DashboardPeriod period) {
    final current = state;
    if (current is DashboardLoaded) {
      _selectedPeriod = period;
      emit(current.copyWith(period: period));
    }
  }
}

sealed class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardError extends DashboardState {
  final String message;

  const DashboardError(this.message);

  @override
  List<Object?> get props => [message];
}

class DashboardLoaded extends DashboardState {
  final List<SaleEntity> sales;
  final List<PurchaseInvoiceEntity> purchases;
  final List<ItemEntity> items;
  final DashboardPeriod period;

  const DashboardLoaded({
    required this.sales,
    required this.purchases,
    required this.items,
    this.period = DashboardPeriod.thisMonth,
  });

  DateTime? get _startDate {
    final now = DateTime.now();
    return switch (period) {
      DashboardPeriod.today => DateTime(now.year, now.month, now.day),
      DashboardPeriod.last7Days => DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(const Duration(days: 6)),
      DashboardPeriod.thisMonth => DateTime(now.year, now.month),
      DashboardPeriod.allTime => null,
    };
  }

  bool _isInPeriod(DateTime value) {
    final start = _startDate;
    if (start != null && value.isBefore(start)) return false;
    final now = DateTime.now();
    final endExclusive = DateTime(now.year, now.month, now.day + 1);
    return value.isBefore(endExclusive);
  }

  List<SaleEntity> get periodSales =>
      sales.where((sale) => _isInPeriod(sale.createdAt)).toList();

  List<PurchaseInvoiceEntity> get periodPurchases =>
      purchases.where((invoice) => _isInPeriod(invoice.createdAt)).toList();

  Map<String, double> get salesTotalsByCurrency => _sumByCurrency(
    periodSales.map((sale) => (sale.currencyCode, sale.total)),
  );

  Map<String, double> get purchasesTotalsByCurrency => _sumByCurrency(
    periodPurchases.map((invoice) => (invoice.currencyCode, invoice.total)),
  );

  Map<String, double> _sumByCurrency(Iterable<(String, double)> rows) {
    final totals = <String, double>{};
    for (final (currency, amount) in rows) {
      totals.update(
        currency,
        (value) => value + amount,
        ifAbsent: () => amount,
      );
    }
    return totals;
  }

  int get unitsSold =>
      periodSales.fold(0, (sum, sale) => sum + sale.totalItemsCount);

  int get lowStockItemsCount => items
      .where(
        (item) =>
            item.quantity > 0 &&
            item.quantity <= WarehouseStatistics.defaultLowStockThreshold,
      )
      .length;

  int get outOfStockItemsCount =>
      items.where((item) => item.quantity <= 0).length;

  List<ItemEntity> get currentStockAlerts {
    final alerts = items
        .where(
          (item) =>
              item.quantity <= WarehouseStatistics.defaultLowStockThreshold,
        )
        .toList();
    alerts.sort((a, b) => a.quantity.compareTo(b.quantity));
    return alerts.take(5).toList();
  }

  List<DashboardOperation> get recentOperations {
    final operations = <DashboardOperation>[
      ...sales.map(
        (sale) => DashboardOperation(
          date: sale.createdAt,
          isSale: true,
          reference: sale.receiptNumber,
          counterparty: sale.customerName,
          total: sale.total,
          currencyCode: sale.currencyCode,
        ),
      ),
      ...purchases.map(
        (invoice) => DashboardOperation(
          date: invoice.createdAt,
          isSale: false,
          reference: invoice.invoiceNumber,
          counterparty: invoice.supplierName,
          total: invoice.total,
          currencyCode: invoice.currencyCode,
        ),
      ),
    ];
    operations.sort((a, b) => b.date.compareTo(a.date));
    return operations.take(5).toList();
  }

  bool get hasOutOfStockItems => outOfStockItemsCount > 0;
  bool get hasLowStockItems => lowStockItemsCount > 0;

  double get estimatedInventoryCost => items.fold<double>(
    0,
    (sum, item) =>
        sum + item.purchasePrice * (item.quantity < 0 ? 0 : item.quantity),
  );

  String get currencyCode {
    if (periodSales.isNotEmpty) return periodSales.first.currencyCode;
    if (periodPurchases.isNotEmpty) return periodPurchases.first.currencyCode;
    if (sales.isNotEmpty) return sales.first.currencyCode;
    if (purchases.isNotEmpty) return purchases.first.currencyCode;
    return 'YER';
  }

  DashboardLoaded copyWith({DashboardPeriod? period}) => DashboardLoaded(
    sales: sales,
    purchases: purchases,
    items: items,
    period: period ?? this.period,
  );

  @override
  List<Object?> get props => [sales, purchases, items, period];
}

class DashboardOperation extends Equatable {
  final DateTime date;
  final bool isSale;
  final String reference;
  final String? counterparty;
  final double total;
  final String currencyCode;

  const DashboardOperation({
    required this.date,
    required this.isSale,
    required this.reference,
    required this.counterparty,
    required this.total,
    required this.currencyCode,
  });

  @override
  List<Object?> get props => [
    date,
    isSale,
    reference,
    counterparty,
    total,
    currencyCode,
  ];
}
