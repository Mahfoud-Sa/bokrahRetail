import 'package:bokrah_retailer/app/features/sales/domain/usecases/sale_usecases.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/cubits/sales_history_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SalesHistoryCubit extends Cubit<SalesHistoryState> {
  final GetAllSalesUseCase _getAllSalesUseCase;

  SalesHistoryCubit({required GetAllSalesUseCase getAllSalesUseCase})
    : _getAllSalesUseCase = getAllSalesUseCase,
      super(const SalesHistoryInitial());

  Future<void> loadSales() async {
    final previousQuery = state is SalesHistoryLoaded
        ? (state as SalesHistoryLoaded).searchQuery
        : '';
    emit(const SalesHistoryLoading());
    try {
      final sales = await _getAllSalesUseCase();
      emit(SalesHistoryLoaded(sales: sales, searchQuery: previousQuery));
    } catch (e) {
      emit(SalesHistoryError(e.toString()));
    }
  }

  void setSearchQuery(String query) {
    final current = state;
    if (current is! SalesHistoryLoaded) return;
    emit(current.copyWith(searchQuery: query));
  }
}
