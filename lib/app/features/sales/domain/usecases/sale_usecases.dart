import 'package:bokrah_retailer/app/features/document_designer/domain/entities/line_item_product_snapshot.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/cart_item_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/repositories/sales_repository.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/pos_calculator.dart';
import 'package:equatable/equatable.dart';

enum SaleFailureCode {
  emptyCart,
  insufficientPayment,
  itemNotFound,
  insufficientStock,
  stockUpdateFailed,
  saveFailed,
}

class SaleCompletionResult extends Equatable {
  final SaleEntity? sale;
  final SaleFailureCode? failureCode;
  final String? failedItemName;
  final int? availableStock;

  const SaleCompletionResult._({
    this.sale,
    this.failureCode,
    this.failedItemName,
    this.availableStock,
  });

  const SaleCompletionResult.success(SaleEntity sale) : this._(sale: sale);

  const SaleCompletionResult.failure(
    SaleFailureCode code, {
    String? failedItemName,
    int? availableStock,
  }) : this._(
         failureCode: code,
         failedItemName: failedItemName,
         availableStock: availableStock,
       );

  bool get isSuccess => sale != null && failureCode == null;

  @override
  List<Object?> get props => [
    sale,
    failureCode,
    failedItemName,
    availableStock,
  ];
}

class CompleteSaleParams {
  final List<CartItemEntity> cartItems;
  final double discount;
  final bool isTaxEnabled;
  final double taxRate;
  final double amountReceived;
  final SalePaymentMethod paymentMethod;
  final String currencyCode;
  final String? cashierName;
  final String? customerName;
  final String? notes;
  final DateTime? timestamp;

  const CompleteSaleParams({
    required this.cartItems,
    this.discount = 0.0,
    this.isTaxEnabled = false,
    this.taxRate = 0.0,
    required this.amountReceived,
    this.paymentMethod = SalePaymentMethod.cash,
    this.currencyCode = 'YER',
    this.cashierName,
    this.customerName,
    this.notes,
    this.timestamp,
  });
}

class GetAllSalesUseCase {
  final SalesRepository _repository;

  const GetAllSalesUseCase(this._repository);

  Future<List<SaleEntity>> call() => _repository.getAllSales();
}

class GetSaleByIdUseCase {
  final SalesRepository _repository;

  const GetSaleByIdUseCase(this._repository);

  Future<SaleEntity?> call(int id) => _repository.getSaleById(id);
}

class SearchSalesUseCase {
  const SearchSalesUseCase();

  List<SaleEntity> call(List<SaleEntity> sales, String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return sales;

    return sales.where((sale) {
      if (sale.receiptNumber.toLowerCase().contains(normalized)) return true;
      if ((sale.customerName ?? '').toLowerCase().contains(normalized)) {
        return true;
      }
      if ((sale.cashierName ?? '').toLowerCase().contains(normalized)) {
        return true;
      }
      if ((sale.notes ?? '').toLowerCase().contains(normalized)) return true;
      return sale.items.any(
        (line) =>
            line.itemName.toLowerCase().contains(normalized) ||
            (line.barcode ?? '').toLowerCase().contains(normalized),
      );
    }).toList();
  }
}

/// Validates stock, deducts sold quantities from inventory, and persists the sale.
class CompleteSaleUseCase {
  final SalesRepository _salesRepository;
  final ItemsService _itemsService;

  const CompleteSaleUseCase({
    required SalesRepository salesRepository,
    required ItemsService itemsService,
  }) : _salesRepository = salesRepository,
       _itemsService = itemsService;

  Future<SaleCompletionResult> call(CompleteSaleParams params) async {
    if (params.cartItems.isEmpty) {
      return const SaleCompletionResult.failure(SaleFailureCode.emptyCart);
    }

    final totals = PosCalculator.calculate(
      items: params.cartItems,
      discount: params.discount,
      isTaxEnabled: params.isTaxEnabled,
      taxRate: params.taxRate,
    );

    final roundedReceived = PosCalculator.roundMoney(params.amountReceived);
    final changeDue = PosCalculator.calculateChange(
      total: totals.total,
      amountReceived: roundedReceived,
    );

    if (changeDue < -0.001) {
      return const SaleCompletionResult.failure(
        SaleFailureCode.insufficientPayment,
      );
    }

    // Re-validate against latest inventory before deducting stock.
    final freshItems = await _itemsService.getAllItems();
    final itemsById = <int, ItemEntity>{
      for (final item in freshItems)
        if (item.id != null) item.id!: item,
    };

    final updatesToApply = <({ItemEntity original, ItemEntity updated})>[];

    for (final cartEntry in params.cartItems) {
      final itemId = cartEntry.item.id;
      final fresh = itemId != null ? itemsById[itemId] : null;
      if (fresh == null) {
        return SaleCompletionResult.failure(
          SaleFailureCode.itemNotFound,
          failedItemName: cartEntry.item.name,
        );
      }

      if (cartEntry.quantity <= 0 || cartEntry.quantity > fresh.quantity) {
        return SaleCompletionResult.failure(
          SaleFailureCode.insufficientStock,
          failedItemName: fresh.name,
          availableStock: fresh.quantity,
        );
      }

      updatesToApply.add((
        original: fresh,
        updated: fresh.copyWith(quantity: fresh.quantity - cartEntry.quantity),
      ));
    }

    // Deduct stock; rollback any already-updated items on failure.
    final appliedOriginals = <ItemEntity>[];
    for (final pair in updatesToApply) {
      final ok = await _itemsService.updateItem(pair.updated);
      if (!ok) {
        for (final original in appliedOriginals) {
          await _itemsService.updateItem(original);
        }
        return SaleCompletionResult.failure(
          SaleFailureCode.stockUpdateFailed,
          failedItemName: pair.original.name,
        );
      }
      appliedOriginals.add(pair.original);
    }

    final now = params.timestamp ?? DateTime.now();
    final existingSales = await _salesRepository.getAllSales();
    final receiptNumber = _generateReceiptNumber(now, existingSales);

    final saleToSave = SaleEntity(
      receiptNumber: receiptNumber,
      createdAt: now,
      items: params.cartItems
          .map((entry) {
            final freshItem = entry.item.id != null
                ? itemsById[entry.item.id!]
                : null;
            final sourceItem = freshItem ?? entry.item;
            return SaleLineItemEntity(
              itemId: sourceItem.id ?? 0,
              itemName: sourceItem.name,
              unitPrice: entry.unitPrice,
              quantity: entry.quantity,
              barcode: sourceItem.barcodes.isNotEmpty
                  ? sourceItem.barcodes.first
                  : sourceItem.qrCode,
              productSnapshot: LineItemProductSnapshot.fromItem(sourceItem),
            );
          })
          .toList(growable: false),
      subtotal: totals.subtotal,
      discount: totals.discount,
      taxRate: totals.taxRate,
      taxAmount: totals.taxAmount,
      total: totals.total,
      paymentMethod: params.paymentMethod,
      amountReceived: roundedReceived,
      changeDue: changeDue < 0 ? 0.0 : changeDue,
      currencyCode: params.currencyCode.trim().isEmpty
          ? 'YER'
          : params.currencyCode.trim(),
      cashierName: params.cashierName?.trim().isEmpty == true
          ? null
          : params.cashierName?.trim(),
      customerName: params.customerName?.trim().isEmpty == true
          ? null
          : params.customerName?.trim(),
      notes: params.notes?.trim().isEmpty == true ? null : params.notes?.trim(),
    );

    final savedSale = await _salesRepository.saveSale(saleToSave);
    if (savedSale == null) {
      for (final original in appliedOriginals) {
        await _itemsService.updateItem(original);
      }
      return const SaleCompletionResult.failure(SaleFailureCode.saveFailed);
    }

    return SaleCompletionResult.success(savedSale);
  }

  static String _generateReceiptNumber(
    DateTime now,
    List<SaleEntity> existingSales,
  ) {
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final prefix = 'INV-$y$m$d-';

    int maxSeq = 0;
    for (final sale in existingSales) {
      if (sale.receiptNumber.startsWith(prefix)) {
        final suffix = sale.receiptNumber.substring(prefix.length);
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
