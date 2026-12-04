import 'package:equatable/equatable.dart';

/// Classification of a retail warehouse or stock location.
enum WarehouseType {
  main,
  branch,
  pos,
  storage;

  static WarehouseType fromName(String? raw) {
    return WarehouseType.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => WarehouseType.main,
    );
  }
}

/// Core domain entity representing a store warehouse / stock location.
class WarehouseEntity extends Equatable {
  final int? id;
  final String name;
  final String code;
  final WarehouseType type;
  final String address;
  final String managerName;
  final String phone;
  final String notes;
  final bool isDefault;
  final bool isActive;
  final DateTime createdAt;

  const WarehouseEntity({
    this.id,
    required this.name,
    this.code = '',
    this.type = WarehouseType.main,
    this.address = '',
    this.managerName = '',
    this.phone = '',
    this.notes = '',
    this.isDefault = false,
    this.isActive = true,
    required this.createdAt,
  });

  WarehouseEntity copyWith({
    int? id,
    String? name,
    String? code,
    WarehouseType? type,
    String? address,
    String? managerName,
    String? phone,
    String? notes,
    bool? isDefault,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return WarehouseEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      type: type ?? this.type,
      address: address ?? this.address,
      managerName: managerName ?? this.managerName,
      phone: phone ?? this.phone,
      notes: notes ?? this.notes,
      isDefault: isDefault ?? this.isDefault,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    code,
    type,
    address,
    managerName,
    phone,
    notes,
    isDefault,
    isActive,
    createdAt,
  ];
}
