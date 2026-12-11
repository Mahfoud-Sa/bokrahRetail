import 'package:bokrah_retailer/app/features/document_designer/domain/entities/line_item_product_snapshot.dart';
import 'package:equatable/equatable.dart';

/// Supported payment methods for Point of Sale transactions.
enum SalePaymentMethod {
  cash('cash');

  final String value;
  const SalePaymentMethod(this.value);

  static SalePaymentMethod fromString(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final method in SalePaymentMethod.values) {
      if (method.value == normalized || method.name == normalized) {
        return method;
      }
    }
    return SalePaymentMethod.cash;
  }
}

/// Immutable snapshot of a single sold item line on a completed receipt.
class SaleLineItemEntity extends Equatable {
  final int itemId;
  final String itemName;
  final double unitPrice;
  final int quantity;
  final String? barcode;
  final LineItemProductSnapshot? productSnapshot;

  const SaleLineItemEntity({
    required this.itemId,
    required this.itemName,
    required this.unitPrice,
    required this.quantity,
    this.barcode,
    this.productSnapshot,
  });

  double get lineTotal => ((unitPrice * quantity) * 100).roundToDouble() / 100;

  @override
  List<Object?> get props => [
    itemId,
    itemName,
    unitPrice,
    quantity,
    barcode,
    productSnapshot,
  ];
}

/// Immutable completed retail sale / simplified tax receipt record.
class SaleEntity extends Equatable {
  final int? id;
  final String receiptNumber;
  final DateTime createdAt;
  final List<SaleLineItemEntity> items;
  final double subtotal;
  final double discount;
  final double taxRate;
  final double taxAmount;
  final double total;
  final SalePaymentMethod paymentMethod;
  final double amountReceived;
  final double changeDue;
  final String currencyCode;
  final String? cashierName;
  final String? customerName;
  final String? notes;

  const SaleEntity({
    this.id,
    required this.receiptNumber,
    required this.createdAt,
    required this.items,
    required this.subtotal,
    this.discount = 0.0,
    this.taxRate = 0.0,
    this.taxAmount = 0.0,
    required this.total,
    this.paymentMethod = SalePaymentMethod.cash,
    required this.amountReceived,
    required this.changeDue,
    this.currencyCode = 'YER',
    this.cashierName,
    this.customerName,
    this.notes,
  });

  int get totalItemsCount =>
      items.fold<int>(0, (sum, line) => sum + line.quantity);

  SaleEntity copyWith({
    int? id,
    String? receiptNumber,
    DateTime? createdAt,
    List<SaleLineItemEntity>? items,
    double? subtotal,
    double? discount,
    double? taxRate,
    double? taxAmount,
    double? total,
    SalePaymentMethod? paymentMethod,
    double? amountReceived,
    double? changeDue,
    String? currencyCode,
    String? cashierName,
    String? customerName,
    String? notes,
  }) {
    return SaleEntity(
      id: id ?? this.id,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      createdAt: createdAt ?? this.createdAt,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      taxRate: taxRate ?? this.taxRate,
      taxAmount: taxAmount ?? this.taxAmount,
      total: total ?? this.total,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      amountReceived: amountReceived ?? this.amountReceived,
      changeDue: changeDue ?? this.changeDue,
      currencyCode: currencyCode ?? this.currencyCode,
      cashierName: cashierName ?? this.cashierName,
      customerName: customerName ?? this.customerName,
      notes: notes ?? this.notes,
    );
  }

  @override
  List<Object?> get props => [
    id,
    receiptNumber,
    createdAt,
    items,
    subtotal,
    discount,
    taxRate,
    taxAmount,
    total,
    paymentMethod,
    amountReceived,
    changeDue,
    currencyCode,
    cashierName,
    customerName,
    notes,
  ];
}
