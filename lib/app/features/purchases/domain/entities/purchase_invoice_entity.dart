import 'package:bokrah_retailer/app/features/document_designer/domain/entities/line_item_product_snapshot.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_conversion_snapshot.dart';
import 'package:equatable/equatable.dart';

/// Payment settlement status for a supplier Purchase Invoice.
enum PurchasePaymentStatus {
  paid('paid'),
  unpaid('unpaid'),
  partial('partial');

  final String value;
  const PurchasePaymentStatus(this.value);

  static PurchasePaymentStatus fromString(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final status in PurchasePaymentStatus.values) {
      if (status.value == normalized || status.name == normalized) {
        return status;
      }
    }
    return PurchasePaymentStatus.paid;
  }
}

/// Immutable line item on a supplier Purchase Invoice.
class PurchaseInvoiceLineEntity extends Equatable {
  final int itemId;
  final String itemName;
  final int quantity;
  final double unitCost;
  final double? updatedSellPrice;
  final String? barcode;
  final UnitConversionSnapshot? unitSnapshot;
  final LineItemProductSnapshot? productSnapshot;

  const PurchaseInvoiceLineEntity({
    required this.itemId,
    required this.itemName,
    required this.quantity,
    required this.unitCost,
    this.updatedSellPrice,
    this.barcode,
    this.unitSnapshot,
    this.productSnapshot,
  });

  double get lineTotal => ((unitCost * quantity) * 100).roundToDouble() / 100;

  /// Quantity converted into the item's base unit using the locked snapshot.
  double get effectiveBaseQuantity =>
      unitSnapshot != null ? unitSnapshot!.baseQuantity : quantity.toDouble();

  /// Integer base-unit stock increment applied to [ItemEntity.quantity].
  int get effectiveBaseQuantityInt => effectiveBaseQuantity.round();

  /// Purchase cost normalized to a single base unit of the item.
  double get effectiveBaseUnitCost {
    final factor = unitSnapshot?.appliedConversionFactor ?? 1.0;
    if (factor <= 0) return ((unitCost) * 100).roundToDouble() / 100;
    return ((unitCost / factor) * 100).roundToDouble() / 100;
  }

  /// Display label for the selected unit (e.g. `Carton (ctn)`), or empty if unset.
  String get unitDisplayLabel {
    final snap = unitSnapshot;
    if (snap == null || snap.unitName.trim().isEmpty) return '';
    return snap.unitSymbol.trim().isEmpty
        ? snap.unitName
        : '${snap.unitName} (${snap.unitSymbol.trim()})';
  }

  PurchaseInvoiceLineEntity copyWith({
    int? itemId,
    String? itemName,
    int? quantity,
    double? unitCost,
    double? updatedSellPrice,
    bool clearUpdatedSellPrice = false,
    String? barcode,
    UnitConversionSnapshot? unitSnapshot,
    bool clearUnitSnapshot = false,
    LineItemProductSnapshot? productSnapshot,
    bool clearProductSnapshot = false,
  }) {
    return PurchaseInvoiceLineEntity(
      itemId: itemId ?? this.itemId,
      itemName: itemName ?? this.itemName,
      quantity: quantity ?? this.quantity,
      unitCost: unitCost ?? this.unitCost,
      updatedSellPrice: clearUpdatedSellPrice
          ? null
          : (updatedSellPrice ?? this.updatedSellPrice),
      barcode: barcode ?? this.barcode,
      unitSnapshot: clearUnitSnapshot
          ? null
          : (unitSnapshot ?? this.unitSnapshot),
      productSnapshot: clearProductSnapshot
          ? null
          : (productSnapshot ?? this.productSnapshot),
    );
  }

  @override
  List<Object?> get props => [
    itemId,
    itemName,
    quantity,
    unitCost,
    updatedSellPrice,
    barcode,
    unitSnapshot,
    productSnapshot,
  ];
}

/// Immutable supplier Purchase Invoice record that brings inventory stock IN.
class PurchaseInvoiceEntity extends Equatable {
  final int? id;
  final String invoiceNumber;
  final int? supplierId;
  final String? supplierInvoiceNumber;
  final String supplierName;
  final String? supplierPhone;
  final int warehouseId;
  final String warehouseName;
  final DateTime createdAt;
  final List<PurchaseInvoiceLineEntity> items;
  final double subtotal;
  final double discount;
  final double taxRate;
  final double taxAmount;
  final double total;
  final PurchasePaymentStatus paymentStatus;
  final String currencyCode;
  final String? createdBy;
  final String? notes;

  const PurchaseInvoiceEntity({
    this.id,
    required this.invoiceNumber,
    this.supplierId,
    this.supplierInvoiceNumber,
    required this.supplierName,
    this.supplierPhone,
    required this.warehouseId,
    required this.warehouseName,
    required this.createdAt,
    required this.items,
    required this.subtotal,
    this.discount = 0.0,
    this.taxRate = 0.0,
    this.taxAmount = 0.0,
    required this.total,
    this.paymentStatus = PurchasePaymentStatus.paid,
    this.currencyCode = 'YER',
    this.createdBy,
    this.notes,
  });

  int get totalUnitsCount =>
      items.fold<int>(0, (sum, line) => sum + line.effectiveBaseQuantityInt);

  PurchaseInvoiceEntity copyWith({
    int? id,
    String? invoiceNumber,
    int? supplierId,
    String? supplierInvoiceNumber,
    String? supplierName,
    String? supplierPhone,
    int? warehouseId,
    String? warehouseName,
    DateTime? createdAt,
    List<PurchaseInvoiceLineEntity>? items,
    double? subtotal,
    double? discount,
    double? taxRate,
    double? taxAmount,
    double? total,
    PurchasePaymentStatus? paymentStatus,
    String? currencyCode,
    String? createdBy,
    String? notes,
  }) {
    return PurchaseInvoiceEntity(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      supplierId: supplierId ?? this.supplierId,
      supplierInvoiceNumber:
          supplierInvoiceNumber ?? this.supplierInvoiceNumber,
      supplierName: supplierName ?? this.supplierName,
      supplierPhone: supplierPhone ?? this.supplierPhone,
      warehouseId: warehouseId ?? this.warehouseId,
      warehouseName: warehouseName ?? this.warehouseName,
      createdAt: createdAt ?? this.createdAt,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      taxRate: taxRate ?? this.taxRate,
      taxAmount: taxAmount ?? this.taxAmount,
      total: total ?? this.total,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      currencyCode: currencyCode ?? this.currencyCode,
      createdBy: createdBy ?? this.createdBy,
      notes: notes ?? this.notes,
    );
  }

  @override
  List<Object?> get props => [
    id,
    invoiceNumber,
    supplierId,
    supplierInvoiceNumber,
    supplierName,
    supplierPhone,
    warehouseId,
    warehouseName,
    createdAt,
    items,
    subtotal,
    discount,
    taxRate,
    taxAmount,
    total,
    paymentStatus,
    currencyCode,
    createdBy,
    notes,
  ];
}
