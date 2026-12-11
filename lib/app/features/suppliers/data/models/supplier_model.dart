import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';

class SupplierModel extends SupplierEntity {
  SupplierModel({
    super.id,
    required super.arabicName,
    required super.englishName,
    super.code,
    super.contactPerson,
    super.phone,
    super.email,
    super.address,
    super.taxNumber,
    super.commercialRegistration,
    super.notes,
    super.isActive,
    super.createdAt,
    super.updatedAt,
  });

  factory SupplierModel.fromEntity(SupplierEntity entity) {
    return SupplierModel(
      id: entity.id,
      arabicName: entity.arabicName,
      englishName: entity.englishName,
      code: entity.code,
      contactPerson: entity.contactPerson,
      phone: entity.phone,
      email: entity.email,
      address: entity.address,
      taxNumber: entity.taxNumber,
      commercialRegistration: entity.commercialRegistration,
      notes: entity.notes,
      isActive: entity.isActive,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory SupplierModel.fromMap(Map<String, dynamic> map) {
    return SupplierModel(
      id: map['id'] is int
          ? map['id'] as int
          : int.tryParse(map['id']?.toString() ?? ''),
      arabicName: map['arabicName']?.toString() ?? '',
      englishName: map['englishName']?.toString() ?? '',
      code: map['code']?.toString(),
      contactPerson: map['contactPerson']?.toString(),
      phone: map['phone']?.toString(),
      email: map['email']?.toString(),
      address: map['address']?.toString(),
      taxNumber: map['taxNumber']?.toString(),
      commercialRegistration: map['commercialRegistration']?.toString(),
      notes: map['notes']?.toString(),
      isActive: map['isActive'] is bool ? map['isActive'] as bool : true,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'arabicName': arabicName,
      'englishName': englishName,
      'code': code,
      'contactPerson': contactPerson,
      'phone': phone,
      'email': email,
      'address': address,
      'taxNumber': taxNumber,
      'commercialRegistration': commercialRegistration,
      'notes': notes,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
}
