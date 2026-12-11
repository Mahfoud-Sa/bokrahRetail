import 'package:bokrah_retailer/app/features/document_designer/domain/entities/line_item_product_snapshot.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_conversion_snapshot.dart';

class PurchaseInvoiceLineModel extends PurchaseInvoiceLineEntity {
  const PurchaseInvoiceLineModel({
    required super.itemId,
    required super.itemName,
    required super.quantity,
    required super.unitCost,
    super.updatedSellPrice,
    super.barcode,
    super.unitSnapshot,
    super.productSnapshot,
  });

  factory PurchaseInvoiceLineModel.fromEntity(
    PurchaseInvoiceLineEntity entity,
  ) {
    return PurchaseInvoiceLineModel(
      itemId: entity.itemId,
      itemName: entity.itemName,
      quantity: entity.quantity,
      unitCost: entity.unitCost,
      updatedSellPrice: entity.updatedSellPrice,
      barcode: entity.barcode,
      unitSnapshot: entity.unitSnapshot,
      productSnapshot: entity.productSnapshot,
    );
  }

  factory PurchaseInvoiceLineModel.fromMap(Map<String, dynamic> map) {
    final rawSnapshot = map['unitSnapshot'];
    final rawProductSnapshot = map['productSnapshot'];
    return PurchaseInvoiceLineModel(
      itemId: (map['itemId'] as num?)?.toInt() ?? 0,
      itemName: map['itemName']?.toString() ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      unitCost: (map['unitCost'] as num?)?.toDouble() ?? 0.0,
      updatedSellPrice: (map['updatedSellPrice'] as num?)?.toDouble(),
      barcode: map['barcode']?.toString(),
      unitSnapshot: rawSnapshot is Map
          ? UnitConversionSnapshot.fromMap(
              Map<String, dynamic>.from(rawSnapshot),
            )
          : null,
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
      'quantity': quantity,
      'unitCost': unitCost,
      'updatedSellPrice': updatedSellPrice,
      'barcode': barcode,
      if (unitSnapshot != null) 'unitSnapshot': unitSnapshot!.toMap(),
      if (productSnapshot != null) 'productSnapshot': productSnapshot!.toMap(),
    };
  }
}

class PurchaseInvoiceModel extends PurchaseInvoiceEntity {
  const PurchaseInvoiceModel({
    super.id,
    required super.invoiceNumber,
    super.supplierId,
    super.supplierInvoiceNumber,
    required super.supplierName,
    super.supplierPhone,
    required super.warehouseId,
    required super.warehouseName,
    required super.createdAt,
    required super.items,
    required super.subtotal,
    super.discount = 0.0,
    super.taxRate = 0.0,
    super.taxAmount = 0.0,
    required super.total,
    super.paymentStatus = PurchasePaymentStatus.paid,
    super.currencyCode = 'YER',
    super.createdBy,
    super.notes,
  });

  factory PurchaseInvoiceModel.fromEntity(PurchaseInvoiceEntity entity) {
    return PurchaseInvoiceModel(
      id: entity.id,
      invoiceNumber: entity.invoiceNumber,
      supplierId: entity.supplierId,
      supplierInvoiceNumber: entity.supplierInvoiceNumber,
      supplierName: entity.supplierName,
      supplierPhone: entity.supplierPhone,
      warehouseId: entity.warehouseId,
      warehouseName: entity.warehouseName,
      createdAt: entity.createdAt,
      items: entity.items
          .map(PurchaseInvoiceLineModel.fromEntity)
          .toList(growable: false),
      subtotal: entity.subtotal,
      discount: entity.discount,
      taxRate: entity.taxRate,
      taxAmount: entity.taxAmount,
      total: entity.total,
      paymentStatus: entity.paymentStatus,
      currencyCode: entity.currencyCode,
      createdBy: entity.createdBy,
      notes: entity.notes,
    );
  }

  factory PurchaseInvoiceModel.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'];
    final parsedItems = <PurchaseInvoiceLineEntity>[];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is Map) {
          parsedItems.add(
            PurchaseInvoiceLineModel.fromMap(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }

    return PurchaseInvoiceModel(
      id: (map['id'] as num?)?.toInt(),
      invoiceNumber: map['invoiceNumber']?.toString() ?? '',
      supplierId: (map['supplierId'] as num?)?.toInt(),
      supplierInvoiceNumber: map['supplierInvoiceNumber']?.toString(),
      supplierName: map['supplierName']?.toString() ?? '',
      supplierPhone: map['supplierPhone']?.toString(),
      warehouseId: (map['warehouseId'] as num?)?.toInt() ?? 0,
      warehouseName: map['warehouseName']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      items: parsedItems,
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      taxRate: (map['taxRate'] as num?)?.toDouble() ?? 0.0,
      taxAmount: (map['taxAmount'] as num?)?.toDouble() ?? 0.0,
      total: (map['total'] as num?)?.toDouble() ?? 0.0,
      paymentStatus: PurchasePaymentStatus.fromString(
        map['paymentStatus']?.toString(),
      ),
      currencyCode: map['currencyCode']?.toString() ?? 'YER',
      createdBy: map['createdBy']?.toString(),
      notes: map['notes']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoiceNumber': invoiceNumber,
      'supplierId': supplierId,
      'supplierInvoiceNumber': supplierInvoiceNumber,
      'supplierName': supplierName,
      'supplierPhone': supplierPhone,
      'warehouseId': warehouseId,
      'warehouseName': warehouseName,
      'createdAt': createdAt.toIso8601String(),
      'items': items
          .map((line) => PurchaseInvoiceLineModel.fromEntity(line).toMap())
          .toList(growable: false),
      'subtotal': subtotal,
      'discount': discount,
      'taxRate': taxRate,
      'taxAmount': taxAmount,
      'total': total,
      'paymentStatus': paymentStatus.value,
      'currencyCode': currencyCode,
      'createdBy': createdBy,
      'notes': notes,
    };
  }
}
