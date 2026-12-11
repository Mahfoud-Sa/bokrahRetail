import 'package:equatable/equatable.dart';

/// Filter options for the Suppliers directory.
enum SupplierStatusFilter { all, active, inactive }

/// Immutable domain entity representing a store supplier / vendor.
class SupplierEntity extends Equatable {
  final int? id;
  final String arabicName;
  final String englishName;
  final String? code;
  final String? contactPerson;
  final String? phone;
  final String? email;
  final String? address;
  final String? taxNumber;
  final String? commercialRegistration;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;

  SupplierEntity({
    this.id,
    required this.arabicName,
    required this.englishName,
    this.code,
    this.contactPerson,
    this.phone,
    this.email,
    this.address,
    this.taxNumber,
    this.commercialRegistration,
    this.notes,
    this.isActive = true,
    DateTime? createdAt,
    this.updatedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Returns the preferred localized display name.
  String localizedName(bool isArabic) {
    if (isArabic) {
      return arabicName.trim().isNotEmpty
          ? arabicName.trim()
          : englishName.trim();
    }
    return englishName.trim().isNotEmpty
        ? englishName.trim()
        : arabicName.trim();
  }

  /// Secondary name when both Arabic and English names are provided and differ.
  String? secondaryName(bool isArabic) {
    final primary = localizedName(isArabic);
    final other = isArabic ? englishName.trim() : arabicName.trim();
    if (other.isEmpty || other.toLowerCase() == primary.toLowerCase()) {
      return null;
    }
    return other;
  }

  /// Checks whether any of the supplier's names match [query] exactly.
  bool matchesName(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return arabicName.trim().toLowerCase() == normalized ||
        englishName.trim().toLowerCase() == normalized;
  }

  /// Checks whether the supplier matches a free-text search query.
  bool matches(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return true;

    bool contains(String? value) =>
        value != null && value.toLowerCase().contains(normalized);

    return contains(arabicName) ||
        contains(englishName) ||
        contains(code) ||
        contains(contactPerson) ||
        contains(phone) ||
        contains(email) ||
        contains(address) ||
        contains(taxNumber) ||
        contains(commercialRegistration) ||
        contains(notes);
  }

  SupplierEntity copyWith({
    int? id,
    String? arabicName,
    String? englishName,
    String? code,
    bool clearCode = false,
    String? contactPerson,
    bool clearContactPerson = false,
    String? phone,
    bool clearPhone = false,
    String? email,
    bool clearEmail = false,
    String? address,
    bool clearAddress = false,
    String? taxNumber,
    bool clearTaxNumber = false,
    String? commercialRegistration,
    bool clearCommercialRegistration = false,
    String? notes,
    bool clearNotes = false,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SupplierEntity(
      id: id ?? this.id,
      arabicName: arabicName ?? this.arabicName,
      englishName: englishName ?? this.englishName,
      code: clearCode ? null : (code ?? this.code),
      contactPerson: clearContactPerson
          ? null
          : (contactPerson ?? this.contactPerson),
      phone: clearPhone ? null : (phone ?? this.phone),
      email: clearEmail ? null : (email ?? this.email),
      address: clearAddress ? null : (address ?? this.address),
      taxNumber: clearTaxNumber ? null : (taxNumber ?? this.taxNumber),
      commercialRegistration: clearCommercialRegistration
          ? null
          : (commercialRegistration ?? this.commercialRegistration),
      notes: clearNotes ? null : (notes ?? this.notes),
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    arabicName,
    englishName,
    code,
    contactPerson,
    phone,
    email,
    address,
    taxNumber,
    commercialRegistration,
    notes,
    isActive,
    createdAt,
    updatedAt,
  ];
}
