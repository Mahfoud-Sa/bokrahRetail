import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/usecases/supplier_usecases.dart';
import 'package:bokrah_retailer/app/features/suppliers/presentation/cubits/suppliers_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SuppliersCubit extends Cubit<SuppliersState> {
  final GetAllSuppliersUseCase _getAllSuppliers;
  final SaveSupplierUseCase _saveSupplier;
  final UpdateSupplierUseCase _updateSupplier;
  final DeleteSupplierUseCase _deleteSupplier;
  final ToggleSupplierStatusUseCase _toggleSupplierStatus;
  final GetAllPurchaseInvoicesUseCase? _getAllPurchaseInvoices;
  final SearchSuppliersUseCase _searchSuppliers;
  final GetSupplierPurchaseInvoicesUseCase _getSupplierInvoices;

  List<SupplierEntity> _allSuppliers = const [];
  List<PurchaseInvoiceEntity> _allPurchaseInvoices = const [];
  String _searchQuery = '';
  SupplierStatusFilter _statusFilter = SupplierStatusFilter.all;

  SuppliersCubit({
    required GetAllSuppliersUseCase getAllSuppliers,
    required SaveSupplierUseCase saveSupplier,
    required UpdateSupplierUseCase updateSupplier,
    required DeleteSupplierUseCase deleteSupplier,
    required ToggleSupplierStatusUseCase toggleSupplierStatus,
    GetAllPurchaseInvoicesUseCase? getAllPurchaseInvoices,
    SearchSuppliersUseCase searchSuppliers = const SearchSuppliersUseCase(),
    GetSupplierPurchaseInvoicesUseCase getSupplierInvoices =
        const GetSupplierPurchaseInvoicesUseCase(),
  }) : _getAllSuppliers = getAllSuppliers,
       _saveSupplier = saveSupplier,
       _updateSupplier = updateSupplier,
       _deleteSupplier = deleteSupplier,
       _toggleSupplierStatus = toggleSupplierStatus,
       _getAllPurchaseInvoices = getAllPurchaseInvoices,
       _searchSuppliers = searchSuppliers,
       _getSupplierInvoices = getSupplierInvoices,
       super(const SuppliersInitial());

  Future<void> loadSuppliers() async {
    emit(const SuppliersLoading());
    try {
      final suppliers = await _getAllSuppliers();
      List<PurchaseInvoiceEntity> invoices = const [];
      if (_getAllPurchaseInvoices != null) {
        try {
          invoices = await _getAllPurchaseInvoices();
        } catch (_) {
          invoices = const [];
        }
      }
      _allSuppliers = suppliers;
      _allPurchaseInvoices = invoices;
      _emitLoaded();
    } catch (e) {
      emit(SuppliersError(e.toString()));
    }
  }

  void search(String query) {
    _searchQuery = query;
    if (state is SuppliersLoaded) {
      _emitLoaded();
    }
  }

  void setStatusFilter(SupplierStatusFilter filter) {
    _statusFilter = filter;
    if (state is SuppliersLoaded) {
      _emitLoaded();
    }
  }

  List<PurchaseInvoiceEntity> invoicesForSupplier(SupplierEntity supplier) {
    return _getSupplierInvoices(supplier, _allPurchaseInvoices);
  }

  Future<SupplierEntity?> addSupplier(SupplierEntity supplier) async {
    try {
      final saved = await _saveSupplier(supplier);
      if (saved != null) {
        await loadSuppliers();
      }
      return saved;
    } catch (e) {
      emit(SuppliersError(e.toString()));
      return null;
    }
  }

  Future<bool> updateSupplier(SupplierEntity supplier) async {
    try {
      final ok = await _updateSupplier(supplier);
      if (ok) {
        await loadSuppliers();
      }
      return ok;
    } catch (e) {
      emit(SuppliersError(e.toString()));
      return false;
    }
  }

  Future<bool> toggleStatus(SupplierEntity supplier) async {
    try {
      final ok = await _toggleSupplierStatus(supplier);
      if (ok) {
        await loadSuppliers();
      }
      return ok;
    } catch (e) {
      emit(SuppliersError(e.toString()));
      return false;
    }
  }

  Future<bool> deleteSupplier(int id) async {
    try {
      final ok = await _deleteSupplier(id);
      if (ok) {
        await loadSuppliers();
      }
      return ok;
    } catch (e) {
      emit(SuppliersError(e.toString()));
      return false;
    }
  }

  void _emitLoaded() {
    final filtered = _searchSuppliers(
      _allSuppliers,
      query: _searchQuery,
      statusFilter: _statusFilter,
    );
    emit(
      SuppliersLoaded(
        suppliers: _allSuppliers,
        filteredSuppliers: filtered,
        purchaseInvoices: _allPurchaseInvoices,
        searchQuery: _searchQuery,
        statusFilter: _statusFilter,
      ),
    );
  }
}
