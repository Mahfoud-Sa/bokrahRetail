import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:equatable/equatable.dart';

abstract class SuppliersState extends Equatable {
  const SuppliersState();

  @override
  List<Object?> get props => [];
}

class SuppliersInitial extends SuppliersState {
  const SuppliersInitial();
}

class SuppliersLoading extends SuppliersState {
  const SuppliersLoading();
}

class SuppliersLoaded extends SuppliersState {
  final List<SupplierEntity> suppliers;
  final List<SupplierEntity> filteredSuppliers;
  final List<PurchaseInvoiceEntity> purchaseInvoices;
  final String searchQuery;
  final SupplierStatusFilter statusFilter;

  const SuppliersLoaded({
    required this.suppliers,
    required this.filteredSuppliers,
    this.purchaseInvoices = const [],
    this.searchQuery = '',
    this.statusFilter = SupplierStatusFilter.all,
  });

  int get totalCount => suppliers.length;
  int get activeCount => suppliers.where((s) => s.isActive).length;

  int get linkedInvoicesCount {
    final ids = suppliers.map((s) => s.id).whereType<int>().toSet();
    return purchaseInvoices.where((inv) {
      if (inv.supplierId != null && ids.contains(inv.supplierId)) return true;
      return inv.supplierId == null &&
          suppliers.any((s) => s.matchesName(inv.supplierName));
    }).length;
  }

  @override
  List<Object?> get props => [
    suppliers,
    filteredSuppliers,
    purchaseInvoices,
    searchQuery,
    statusFilter,
  ];
}

class SuppliersError extends SuppliersState {
  final String message;

  const SuppliersError(this.message);

  @override
  List<Object?> get props => [message];
}
