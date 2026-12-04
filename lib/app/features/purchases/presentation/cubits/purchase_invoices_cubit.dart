import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/cubits/purchase_invoices_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PurchaseInvoicesCubit extends Cubit<PurchaseInvoicesState> {
  final GetAllPurchaseInvoicesUseCase _getAllPurchaseInvoices;
  final CreatePurchaseInvoiceUseCase _createPurchaseInvoice;

  PurchaseInvoicesCubit({
    required GetAllPurchaseInvoicesUseCase getAllPurchaseInvoices,
    required CreatePurchaseInvoiceUseCase createPurchaseInvoice,
  }) : _getAllPurchaseInvoices = getAllPurchaseInvoices,
       _createPurchaseInvoice = createPurchaseInvoice,
       super(const PurchaseInvoicesInitial());

  Future<void> loadInvoices() async {
    final previousQuery = state is PurchaseInvoicesLoaded
        ? (state as PurchaseInvoicesLoaded).searchQuery
        : '';
    emit(const PurchaseInvoicesLoading());
    try {
      final invoices = await _getAllPurchaseInvoices();
      emit(
        PurchaseInvoicesLoaded(invoices: invoices, searchQuery: previousQuery),
      );
    } catch (e) {
      emit(PurchaseInvoicesError(e.toString()));
    }
  }

  void setSearchQuery(String query) {
    final current = state;
    if (current is! PurchaseInvoicesLoaded) return;
    emit(current.copyWith(searchQuery: query));
  }

  Future<PurchaseInvoiceCreationResult> createInvoice(
    CreatePurchaseInvoiceParams params,
  ) async {
    final current = state;
    if (current is PurchaseInvoicesLoaded) {
      emit(current.copyWith(isSubmitting: true));
    }

    try {
      final result = await _createPurchaseInvoice(params);
      final refreshed = await _getAllPurchaseInvoices();
      final query = current is PurchaseInvoicesLoaded
          ? current.searchQuery
          : '';
      emit(
        PurchaseInvoicesLoaded(
          invoices: refreshed,
          searchQuery: query,
          isSubmitting: false,
        ),
      );
      return result;
    } catch (_) {
      if (current is PurchaseInvoicesLoaded) {
        emit(current.copyWith(isSubmitting: false));
      }
      return const PurchaseInvoiceCreationResult.failure(
        PurchaseInvoiceFailureCode.saveFailed,
      );
    }
  }
}
