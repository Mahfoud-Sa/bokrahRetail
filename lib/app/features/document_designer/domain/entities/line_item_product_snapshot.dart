import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:equatable/equatable.dart';

/// Immutable snapshot of verified [ItemEntity] attributes captured at
/// transaction creation time so historical reprints remain unchanged
/// even if the catalog item is edited later.
class LineItemProductSnapshot extends Equatable {
  final String name;
  final String? subname;
  final String? popularName;
  final String? company;
  final String? brand;
  final String? shortDescription;
  final String? fullDescription;
  final int? manufactureYear;
  final String? color;
  final String? size;
  final String? barcode;

  const LineItemProductSnapshot({
    required this.name,
    this.subname,
    this.popularName,
    this.company,
    this.brand,
    this.shortDescription,
    this.fullDescription,
    this.manufactureYear,
    this.color,
    this.size,
    this.barcode,
  });

  factory LineItemProductSnapshot.fromItem(ItemEntity item) {
    final popular = item.popularNames.isNotEmpty
        ? item.popularNames.first.trim()
        : item.popularName?.trim();
    final primaryColor = item.effectiveColors.isNotEmpty
        ? item.effectiveColors.first.trim()
        : item.color?.trim();
    final primaryBarcode = item.barcodes.isNotEmpty
        ? item.barcodes.first.trim()
        : item.qrCode?.trim();

    return LineItemProductSnapshot(
      name: item.name.trim(),
      subname: _normalize(item.effectiveSubname),
      popularName: _normalize(popular),
      company: _normalize(item.effectiveCompany),
      brand: _normalize(item.brand),
      shortDescription: _normalize(item.shortDescription),
      fullDescription: _normalize(item.effectiveFullDescription),
      manufactureYear: item.manufactureYear,
      color: _normalize(primaryColor),
      size: _normalize(item.size),
      barcode: _normalize(primaryBarcode),
    );
  }

  /// Fallback snapshot for legacy transaction lines created before snapshots
  /// were persisted.
  factory LineItemProductSnapshot.legacyFallback({
    required String itemName,
    String? barcode,
  }) {
    return LineItemProductSnapshot(
      name: itemName.trim(),
      barcode: _normalize(barcode),
    );
  }

  factory LineItemProductSnapshot.fromMap(Map<String, dynamic> map) {
    return LineItemProductSnapshot(
      name: map['name']?.toString().trim() ?? '',
      subname: _normalize(map['subname']?.toString()),
      popularName: _normalize(map['popularName']?.toString()),
      company: _normalize(map['company']?.toString()),
      brand: _normalize(map['brand']?.toString()),
      shortDescription: _normalize(map['shortDescription']?.toString()),
      fullDescription: _normalize(map['fullDescription']?.toString()),
      manufactureYear: (map['manufactureYear'] as num?)?.toInt(),
      color: _normalize(map['color']?.toString()),
      size: _normalize(map['size']?.toString()),
      barcode: _normalize(map['barcode']?.toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      if (subname != null) 'subname': subname,
      if (popularName != null) 'popularName': popularName,
      if (company != null) 'company': company,
      if (brand != null) 'brand': brand,
      if (shortDescription != null) 'shortDescription': shortDescription,
      if (fullDescription != null) 'fullDescription': fullDescription,
      if (manufactureYear != null) 'manufactureYear': manufactureYear,
      if (color != null) 'color': color,
      if (size != null) 'size': size,
      if (barcode != null) 'barcode': barcode,
    };
  }

  static String? _normalize(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  List<Object?> get props => [
    name,
    subname,
    popularName,
    company,
    brand,
    shortDescription,
    fullDescription,
    manufactureYear,
    color,
    size,
    barcode,
  ];
}
