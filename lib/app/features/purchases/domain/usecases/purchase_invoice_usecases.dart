import 'package:bokrah_retailer/app/features/document_designer/domain/entities/line_item_product_snapshot.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/repositories/purchase_invoices_repository.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_calculator.dart';
import 'package:equatable/equatable.dart';

enum PurchaseInvoiceFailureCode {
  missingSupplier,
  missingWarehouse,
  emptyItems,
  invalidLineItem,
  itemNotFound,
  stockUpdateFailed,
  saveFailed,
}

class PurchaseInvoiceCreationResult extends Equatable {
  final PurchaseInvoiceEntity? invoice;
  final PurchaseInvoiceFailureCode? failureCode;
  final String? failedItemName;

  const PurchaseInvoiceCreationResult._({
    this.invoice,
    this.failureCode,
    this.failedItemName,
  });

  const PurchaseInvoiceCreationResult.success(PurchaseInvoiceEntity invoice)
    : this._(invoice: invoice);

  const PurchaseInvoiceCreationResult.failure(
    PurchaseInvoiceFailureCode code, {
    String? failedItemName,
  }) : this._(failureCode: code, failedItemName: failedItemName);

  bool get isSuccess => invoice != null && failureCode == null;

  @override
  List<Object?> get props => [invoice, failureCode, failedItemName];
}

class CreatePurchaseInvoiceParams {
  final int? supplierId;
  final String supplierName;
  final String? supplierPhone;
  final String? supplierInvoiceNumber;
  final int? warehouseId;
  final String warehouseName;
  final List<PurchaseInvoiceLineEntity> lines;
  final double discount;
  final bool isTaxEnabled;
  final double taxRate;
  final PurchasePaymentStatus paymentStatus;
  final String currencyCode;
  final String? createdBy;
  final String? notes;
  final DateTime? timestamp;

  const CreatePurchaseInvoiceParams({
    this.supplierId,
    required this.supplierName,
    this.supplierPhone,
    this.supplierInvoiceNumber,
    required this.warehouseId,
    required this.warehouseName,
    required this.lines,
    this.discount = 0.0,
    this.isTaxEnabled = true,
    this.taxRate = 0.0,
    this.paymentStatus = PurchasePaymentStatus.paid,
    this.currencyCode = 'YER',
    this.createdBy,
    this.notes,
    this.timestamp,
  });
}

class GetAllPurchaseInvoicesUseCase {
  final PurchaseInvoicesRepository _repository;

  const GetAllPurchaseInvoicesUseCase(this._repository);

  Future<List<PurchaseInvoiceEntity>> call() =>
      _repository.getAllPurchaseInvoices();
}

class SearchPurchaseInvoicesUseCase {
  const SearchPurchaseInvoicesUseCase();

  List<PurchaseInvoiceEntity> call(
    List<PurchaseInvoiceEntity> invoices,
    String query,
  ) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return invoices;

    return invoices.where((invoice) {
      if (invoice.invoiceNumber.toLowerCase().contains(normalized)) return true;
      if ((invoice.supplierInvoiceNumber ?? '').toLowerCase().contains(
        normalized,
      )) {
        return true;
      }
      if (invoice.supplierName.toLowerCase().contains(normalized)) return true;
      if (invoice.warehouseName.toLowerCase().contains(normalized)) return true;
      if ((invoice.notes ?? '').toLowerCase().contains(normalized)) return true;
      return invoice.items.any(
        (line) =>
            line.itemName.toLowerCase().contains(normalized) ||
            (line.barcode ?? '').toLowerCase().contains(normalized),
      );
    }).toList();
  }
}

/// Validates a supplier Purchase Invoice, increments stock quantities & updates
/// purchase/sell prices and target warehouse on each item, and persists the invoice.
class CreatePurchaseInvoiceUseCase {
  final PurchaseInvoicesRepository _repository;
  final ItemsService _itemsService;

  const CreatePurchaseInvoiceUseCase({
    required PurchaseInvoicesRepository repository,
    required ItemsService itemsService,
  }) : _repository = repository,
       _itemsService = itemsService;

  Future<PurchaseInvoiceCreationResult> call(
    CreatePurchaseInvoiceParams params,
  ) async {
    final trimmedSupplier = params.supplierName.trim();
    if (trimmedSupplier.isEmpty) {
      return const PurchaseInvoiceCreationResult.failure(
        PurchaseInvoiceFailureCode.missingSupplier,
      );
    }

    if (params.warehouseId == null || params.warehouseName.trim().isEmpty) {
      return const PurchaseInvoiceCreationResult.failure(
        PurchaseInvoiceFailureCode.missingWarehouse,
      );
    }

    if (params.lines.isEmpty) {
      return const PurchaseInvoiceCreationResult.failure(
        PurchaseInvoiceFailureCode.emptyItems,
      );
    }

    for (final line in params.lines) {
      if (line.quantity <= 0 || line.unitCost < 0) {
        return PurchaseInvoiceCreationResult.failure(
          PurchaseInvoiceFailureCode.invalidLineItem,
          failedItemName: line.itemName,
        );
      }
    }

    final freshItems = await _itemsService.getAllItems();
    final itemsById = <int, ItemEntity>{
      for (final item in freshItems)
        if (item.id != null) item.id!: item,
    };

    // Aggregate multiple lines referencing the same item cleanly.
    final originalsById = <int, ItemEntity>{};
    final updatedById = <int, ItemEntity>{};

    for (final line in params.lines) {
      final base = updatedById[line.itemId] ?? itemsById[line.itemId];
      if (base == null) {
        return PurchaseInvoiceCreationResult.failure(
          PurchaseInvoiceFailureCode.itemNotFound,
          failedItemName: line.itemName,
        );
      }

      originalsById.putIfAbsent(line.itemId, () => itemsById[line.itemId]!);

      final nextSellPrice =
          (line.updatedSellPrice != null && line.updatedSellPrice! > 0)
          ? PurchaseCalculator.roundMoney(line.updatedSellPrice!)
          : base.sellPrice;

      updatedById[line.itemId] = base.copyWith(
        quantity: base.quantity + line.effectiveBaseQuantityInt,
        purchasePrice: line.effectiveBaseUnitCost,
        sellPrice: nextSellPrice,
        warehouseId: params.warehouseId,
      );
    }

    final appliedOriginals = <ItemEntity>[];
    for (final entry in updatedById.entries) {
      final ok = await _itemsService.updateItem(entry.value);
      if (!ok) {
        for (final original in appliedOriginals) {
          await _itemsService.updateItem(original);
        }
        return PurchaseInvoiceCreationResult.failure(
          PurchaseInvoiceFailureCode.stockUpdateFailed,
          failedItemName: entry.value.name,
        );
      }
      appliedOriginals.add(originalsById[entry.key]!);
    }

    final totals = PurchaseCalculator.calculate(
      lines: params.lines,
      discount: params.discount,
      isTaxEnabled: params.isTaxEnabled,
      taxRate: params.taxRate,
    );

    final now = params.timestamp ?? DateTime.now();
    final existingInvoices = await _repository.getAllPurchaseInvoices();
    final invoiceNumber = _generateInvoiceNumber(now, existingInvoices);

    final invoiceToSave = PurchaseInvoiceEntity(
      invoiceNumber: invoiceNumber,
      supplierId: params.supplierId,
      supplierInvoiceNumber:
          params.supplierInvoiceNumber?.trim().isEmpty == true
          ? null
          : params.supplierInvoiceNumber?.trim(),
      supplierName: trimmedSupplier,
      supplierPhone: params.supplierPhone?.trim().isEmpty == true
          ? null
          : params.supplierPhone?.trim(),
      warehouseId: params.warehouseId!,
      warehouseName: params.warehouseName.trim(),
      createdAt: now,
      items: List.unmodifiable(
        params.lines.map((line) {
          if (line.productSnapshot != null) return line;
          final originalItem = originalsById[line.itemId];
          if (originalItem == null) return line;
          return line.copyWith(
            productSnapshot: LineItemProductSnapshot.fromItem(originalItem),
          );
        }),
      ),
      subtotal: totals.subtotal,
      discount: totals.discount,
      taxRate: totals.taxRate,
      taxAmount: totals.taxAmount,
      total: totals.total,
      paymentStatus: params.paymentStatus,
      currencyCode: params.currencyCode.trim().isEmpty
          ? 'YER'
          : params.currencyCode.trim(),
      createdBy: params.createdBy?.trim().isEmpty == true
          ? null
          : params.createdBy?.trim(),
      notes: params.notes?.trim().isEmpty == true ? null : params.notes?.trim(),
    );

    final saved = await _repository.savePurchaseInvoice(invoiceToSave);
    if (saved == null) {
      for (final original in appliedOriginals) {
        await _itemsService.updateItem(original);
      }
      return const PurchaseInvoiceCreationResult.failure(
        PurchaseInvoiceFailureCode.saveFailed,
      );
    }

    return PurchaseInvoiceCreationResult.success(saved);
  }

  static String _generateInvoiceNumber(
    DateTime now,
    List<PurchaseInvoiceEntity> existing,
  ) {
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final prefix = 'PUR-$y$m$d-';

    int maxSeq = 0;
    for (final invoice in existing) {
      if (invoice.invoiceNumber.startsWith(prefix)) {
        final suffix = invoice.invoiceNumber.substring(prefix.length);
        final parsed = int.tryParse(suffix);
        if (parsed != null && parsed > maxSeq) {
          maxSeq = parsed;
        }
      }
    }

    final nextSeq = (maxSeq + 1).toString().padLeft(4, '0');
    return '$prefix$nextSeq';
  }
}
