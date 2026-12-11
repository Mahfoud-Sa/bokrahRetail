import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'package:equatable/equatable.dart';

sealed class PurchaseInvoicesState extends Equatable {
  const PurchaseInvoicesState();

  @override
  List<Object?> get props => [];
}

class PurchaseInvoicesInitial extends PurchaseInvoicesState {
  const PurchaseInvoicesInitial();
}

class PurchaseInvoicesLoading extends PurchaseInvoicesState {
  const PurchaseInvoicesLoading();
}

class PurchaseInvoicesLoaded extends PurchaseInvoicesState {
  final List<PurchaseInvoiceEntity> invoices;
  final String searchQuery;
  final int? selectedSupplierId;
  final bool isSubmitting;

  const PurchaseInvoicesLoaded({
    required this.invoices,
    this.searchQuery = '',
    this.selectedSupplierId,
    this.isSubmitting = false,
  });

  List<PurchaseInvoiceEntity> get filteredInvoices {
    final bySupplier = selectedSupplierId == null
        ? invoices
        : invoices
              .where((inv) => inv.supplierId == selectedSupplierId)
              .toList(growable: false);
    return const SearchPurchaseInvoicesUseCase()(bySupplier, searchQuery);
  }

  double get totalSpent =>
      invoices.fold<double>(0.0, (sum, inv) => sum + inv.total);

  int get totalUnitsReceived =>
      invoices.fold<int>(0, (sum, inv) => sum + inv.totalUnitsCount);

  String get displayCurrency =>
      invoices.isNotEmpty ? invoices.first.currencyCode : 'YER';

  PurchaseInvoicesLoaded copyWith({
    List<PurchaseInvoiceEntity>? invoices,
    String? searchQuery,
    int? selectedSupplierId,
    bool clearSupplierFilter = false,
    bool? isSubmitting,
  }) {
    return PurchaseInvoicesLoaded(
      invoices: invoices ?? this.invoices,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedSupplierId: clearSupplierFilter
          ? null
          : (selectedSupplierId ?? this.selectedSupplierId),
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }

  @override
  List<Object?> get props => [
    invoices,
    searchQuery,
    selectedSupplierId,
    isSubmitting,
  ];
}

class PurchaseInvoicesError extends PurchaseInvoicesState {
  final String message;

  const PurchaseInvoicesError(this.message);

  @override
  List<Object?> get props => [message];
}
