import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/repositories/suppliers_repository.dart';

class GetAllSuppliersUseCase {
  final SuppliersRepository _repository;

  const GetAllSuppliersUseCase(this._repository);

  Future<List<SupplierEntity>> call() => _repository.getAllSuppliers();
}

class SaveSupplierUseCase {
  final SuppliersRepository _repository;

  const SaveSupplierUseCase(this._repository);

  Future<SupplierEntity?> call(SupplierEntity supplier) async {
    final normalized = _normalize(supplier);
    if (normalized.arabicName.isEmpty && normalized.englishName.isEmpty) {
      throw ArgumentError('Supplier name is required');
    }
    return _repository.saveSupplier(normalized);
  }
}

class UpdateSupplierUseCase {
  final SuppliersRepository _repository;

  const UpdateSupplierUseCase(this._repository);

  Future<bool> call(SupplierEntity supplier) async {
    if (supplier.id == null) {
      throw ArgumentError('Supplier id is required for update');
    }
    final normalized = _normalize(supplier).copyWith(updatedAt: DateTime.now());
    if (normalized.arabicName.isEmpty && normalized.englishName.isEmpty) {
      throw ArgumentError('Supplier name is required');
    }
    return _repository.updateSupplier(normalized);
  }
}

class DeleteSupplierUseCase {
  final SuppliersRepository _repository;

  const DeleteSupplierUseCase(this._repository);

  Future<bool> call(int id) => _repository.deleteSupplier(id);
}

class ToggleSupplierStatusUseCase {
  final SuppliersRepository _repository;

  const ToggleSupplierStatusUseCase(this._repository);

  Future<bool> call(SupplierEntity supplier) {
    if (supplier.id == null) {
      throw ArgumentError('Supplier id is required to toggle status');
    }
    return _repository.updateSupplier(
      supplier.copyWith(
        isActive: !supplier.isActive,
        updatedAt: DateTime.now(),
      ),
    );
  }
}

class SearchSuppliersUseCase {
  const SearchSuppliersUseCase();

  List<SupplierEntity> call(
    List<SupplierEntity> suppliers, {
    String query = '',
    SupplierStatusFilter statusFilter = SupplierStatusFilter.all,
  }) {
    return suppliers.where((supplier) {
      switch (statusFilter) {
        case SupplierStatusFilter.active:
          if (!supplier.isActive) return false;
        case SupplierStatusFilter.inactive:
          if (supplier.isActive) return false;
        case SupplierStatusFilter.all:
          break;
      }
      return supplier.matches(query);
    }).toList();
  }
}

/// Resolves all Purchase Invoices associated with a given [SupplierEntity].
///
/// Matches by explicit `supplierId` first, and falls back to exact name
/// matching for legacy invoices created before the Suppliers directory existed.
class GetSupplierPurchaseInvoicesUseCase {
  const GetSupplierPurchaseInvoicesUseCase();

  List<PurchaseInvoiceEntity> call(
    SupplierEntity supplier,
    List<PurchaseInvoiceEntity> invoices,
  ) {
    return invoices.where((invoice) {
      if (supplier.id != null && invoice.supplierId != null) {
        return invoice.supplierId == supplier.id;
      }
      return invoice.supplierId == null &&
          supplier.matchesName(invoice.supplierName);
    }).toList();
  }
}

SupplierEntity _normalize(SupplierEntity supplier) {
  String? cleanOptional(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  final arabic = supplier.arabicName.trim();
  final english = supplier.englishName.trim();

  return supplier.copyWith(
    arabicName: arabic.isNotEmpty ? arabic : english,
    englishName: english.isNotEmpty ? english : arabic,
    code: cleanOptional(supplier.code),
    clearCode: cleanOptional(supplier.code) == null,
    contactPerson: cleanOptional(supplier.contactPerson),
    clearContactPerson: cleanOptional(supplier.contactPerson) == null,
    phone: cleanOptional(supplier.phone),
    clearPhone: cleanOptional(supplier.phone) == null,
    email: cleanOptional(supplier.email),
    clearEmail: cleanOptional(supplier.email) == null,
    address: cleanOptional(supplier.address),
    clearAddress: cleanOptional(supplier.address) == null,
    taxNumber: cleanOptional(supplier.taxNumber),
    clearTaxNumber: cleanOptional(supplier.taxNumber) == null,
    commercialRegistration: cleanOptional(supplier.commercialRegistration),
    clearCommercialRegistration:
        cleanOptional(supplier.commercialRegistration) == null,
    notes: cleanOptional(supplier.notes),
    clearNotes: cleanOptional(supplier.notes) == null,
  );
}
