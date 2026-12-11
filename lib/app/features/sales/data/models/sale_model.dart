import 'package:bokrah_retailer/app/features/document_designer/domain/entities/line_item_product_snapshot.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';

class SaleLineItemModel extends SaleLineItemEntity {
  const SaleLineItemModel({
    required super.itemId,
    required super.itemName,
    required super.unitPrice,
    required super.quantity,
    super.barcode,
    super.productSnapshot,
  });

  factory SaleLineItemModel.fromEntity(SaleLineItemEntity entity) {
    return SaleLineItemModel(
      itemId: entity.itemId,
      itemName: entity.itemName,
      unitPrice: entity.unitPrice,
      quantity: entity.quantity,
      barcode: entity.barcode,
      productSnapshot: entity.productSnapshot,
    );
  }

  factory SaleLineItemModel.fromMap(Map<String, dynamic> map) {
    final rawProductSnapshot = map['productSnapshot'];
    return SaleLineItemModel(
      itemId: (map['itemId'] as num?)?.toInt() ?? 0,
      itemName: map['itemName']?.toString() ?? '',
      unitPrice: (map['unitPrice'] as num?)?.toDouble() ?? 0.0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      barcode: map['barcode']?.toString(),
      productSnapshot: rawProductSnapshot is Map
          ? LineItemProductSnapshot.fromMap(
              Map<String, dynamic>.from(rawProductSnapshot),
            )
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'itemId': itemId,
      'itemName': itemName,
      'unitPrice': unitPrice,
      'quantity': quantity,
      'barcode': barcode,
      if (productSnapshot != null) 'productSnapshot': productSnapshot!.toMap(),
    };
  }
}

class SaleModel extends SaleEntity {
  const SaleModel({
    super.id,
    required super.receiptNumber,
    required super.createdAt,
    required super.items,
    required super.subtotal,
    super.discount = 0.0,
    super.taxRate = 0.0,
    super.taxAmount = 0.0,
    required super.total,
    super.paymentMethod = SalePaymentMethod.cash,
    required super.amountReceived,
    required super.changeDue,
    super.currencyCode = 'YER',
    super.cashierName,
    super.customerName,
    super.notes,
  });

  factory SaleModel.fromEntity(SaleEntity entity) {
    return SaleModel(
      id: entity.id,
      receiptNumber: entity.receiptNumber,
      createdAt: entity.createdAt,
      items: entity.items
          .map(SaleLineItemModel.fromEntity)
          .toList(growable: false),
      subtotal: entity.subtotal,
      discount: entity.discount,
      taxRate: entity.taxRate,
      taxAmount: entity.taxAmount,
      total: entity.total,
      paymentMethod: entity.paymentMethod,
      amountReceived: entity.amountReceived,
      changeDue: entity.changeDue,
      currencyCode: entity.currencyCode,
      cashierName: entity.cashierName,
      customerName: entity.customerName,
      notes: entity.notes,
    );
  }

  factory SaleModel.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'];
    final parsedItems = <SaleLineItemEntity>[];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is Map) {
          parsedItems.add(
            SaleLineItemModel.fromMap(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }

    return SaleModel(
      id: (map['id'] as num?)?.toInt(),
      receiptNumber: map['receiptNumber']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      items: parsedItems,
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      taxRate: (map['taxRate'] as num?)?.toDouble() ?? 0.0,
      taxAmount: (map['taxAmount'] as num?)?.toDouble() ?? 0.0,
      total: (map['total'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: SalePaymentMethod.fromString(
        map['paymentMethod']?.toString(),
      ),
      amountReceived: (map['amountReceived'] as num?)?.toDouble() ?? 0.0,
      changeDue: (map['changeDue'] as num?)?.toDouble() ?? 0.0,
      currencyCode: map['currencyCode']?.toString() ?? 'YER',
      cashierName: map['cashierName']?.toString(),
      customerName: map['customerName']?.toString(),
      notes: map['notes']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'receiptNumber': receiptNumber,
      'createdAt': createdAt.toIso8601String(),
      'items': items
          .map((item) => SaleLineItemModel.fromEntity(item).toMap())
          .toList(growable: false),
      'subtotal': subtotal,
      'discount': discount,
      'taxRate': taxRate,
      'taxAmount': taxAmount,
      'total': total,
      'paymentMethod': paymentMethod.value,
      'amountReceived': amountReceived,
      'changeDue': changeDue,
      'currencyCode': currencyCode,
      'cashierName': cashierName,
      'customerName': customerName,
      'notes': notes,
    };
  }
}
