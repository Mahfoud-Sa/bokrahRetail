import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/sale_usecases.dart';
import 'package:equatable/equatable.dart';

sealed class SalesHistoryState extends Equatable {
  const SalesHistoryState();

  @override
  List<Object?> get props => [];
}

class SalesHistoryInitial extends SalesHistoryState {
  const SalesHistoryInitial();
}

class SalesHistoryLoading extends SalesHistoryState {
  const SalesHistoryLoading();
}

class SalesHistoryLoaded extends SalesHistoryState {
  final List<SaleEntity> sales;
  final String searchQuery;

  const SalesHistoryLoaded({required this.sales, this.searchQuery = ''});

  List<SaleEntity> get filteredSales =>
      const SearchSalesUseCase()(sales, searchQuery);

  double get totalRevenue =>
      sales.fold<double>(0.0, (sum, sale) => sum + sale.total);

  int get totalUnitsSold =>
      sales.fold<int>(0, (sum, sale) => sum + sale.totalItemsCount);

  String get displayCurrency =>
      sales.isNotEmpty ? sales.first.currencyCode : 'JOD';

  SalesHistoryLoaded copyWith({List<SaleEntity>? sales, String? searchQuery}) {
    return SalesHistoryLoaded(
      sales: sales ?? this.sales,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  @override
  List<Object?> get props => [sales, searchQuery];
}

class SalesHistoryError extends SalesHistoryState {
  final String message;

  const SalesHistoryError(this.message);

  @override
  List<Object?> get props => [message];
}
