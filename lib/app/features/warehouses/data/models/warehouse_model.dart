import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';

/// Serializable data model for [WarehouseEntity].
class WarehouseModel extends WarehouseEntity {
  const WarehouseModel({
    super.id,
    required super.name,
    super.code = '',
    super.type = WarehouseType.main,
    super.address = '',
    super.managerName = '',
    super.phone = '',
    super.notes = '',
    super.isDefault = false,
    super.isActive = true,
    required super.createdAt,
  });

  factory WarehouseModel.fromEntity(WarehouseEntity entity) {
    return WarehouseModel(
      id: entity.id,
      name: entity.name,
      code: entity.code,
      type: entity.type,
      address: entity.address,
      managerName: entity.managerName,
      phone: entity.phone,
      notes: entity.notes,
      isDefault: entity.isDefault,
      isActive: entity.isActive,
      createdAt: entity.createdAt,
    );
  }

  factory WarehouseModel.fromMap(Map<String, dynamic> map) {
    return WarehouseModel(
      id: map['id'] as int?,
      name: (map['name'] as String?) ?? '',
      code: (map['code'] as String?) ?? '',
      type: WarehouseType.fromName(map['type'] as String?),
      address: (map['address'] as String?) ?? '',
      managerName: (map['managerName'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      isDefault: (map['isDefault'] as bool?) ?? false,
      isActive: (map['isActive'] as bool?) ?? true,
      createdAt:
          DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'type': type.name,
      'address': address,
      'managerName': managerName,
      'phone': phone,
      'notes': notes,
      'isDefault': isDefault,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
