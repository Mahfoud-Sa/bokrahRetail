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
    final previousSupplierId = state is PurchaseInvoicesLoaded
        ? (state as PurchaseInvoicesLoaded).selectedSupplierId
        : null;
    emit(const PurchaseInvoicesLoading());
    try {
      final invoices = await _getAllPurchaseInvoices();
      emit(
        PurchaseInvoicesLoaded(
          invoices: invoices,
          searchQuery: previousQuery,
          selectedSupplierId: previousSupplierId,
        ),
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

  void setSupplierFilter(int? supplierId) {
    final current = state;
    if (current is! PurchaseInvoicesLoaded) return;
    emit(
      current.copyWith(
        selectedSupplierId: supplierId,
        clearSupplierFilter: supplierId == null,
      ),
    );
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
      final supplierId = current is PurchaseInvoicesLoaded
          ? current.selectedSupplierId
          : null;
      emit(
        PurchaseInvoicesLoaded(
          invoices: refreshed,
          searchQuery: query,
          selectedSupplierId: supplierId,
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
