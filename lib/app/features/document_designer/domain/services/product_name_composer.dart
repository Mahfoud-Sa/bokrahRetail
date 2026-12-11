import 'package:bokrah_retailer/app/features/document_designer/domain/entities/line_item_product_snapshot.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/product_name_composition.dart';

/// Pure service that composes a line item's displayed product name from a
/// [LineItemProductSnapshot] using a template's [ProductNameComposition].
///
/// Empty or null attributes are omitted cleanly without leaving duplicate or
/// trailing separators. Always falls back to [fallbackName] if all selected
/// fields are empty.
class ProductNameComposer {
  const ProductNameComposer._();

  static String compose({
    required ProductNameComposition composition,
    required String fallbackName,
    LineItemProductSnapshot? snapshot,
    String? fallbackBarcode,
  }) {
    final effectiveSnapshot =
        snapshot ??
        LineItemProductSnapshot.legacyFallback(
          itemName: fallbackName,
          barcode: fallbackBarcode,
        );

    final parts = <String>[];
    for (final field in composition.fields) {
      final value = _extractField(effectiveSnapshot, field);
      if (value != null && value.isNotEmpty) {
        parts.add(value);
      }
    }

    if (parts.isEmpty) {
      return fallbackName.trim();
    }

    return parts.join(composition.separator);
  }

  static String? _extractField(
    LineItemProductSnapshot snapshot,
    ProductNameField field,
  ) {
    switch (field) {
      case ProductNameField.productName:
        return _clean(snapshot.name);
      case ProductNameField.subname:
        return _clean(snapshot.subname);
      case ProductNameField.popularName:
        return _clean(snapshot.popularName);
      case ProductNameField.companyName:
        return _clean(snapshot.company);
      case ProductNameField.brand:
        return _clean(snapshot.brand);
      case ProductNameField.shortDescription:
        return _clean(snapshot.shortDescription);
      case ProductNameField.fullDescription:
        return _clean(snapshot.fullDescription);
      case ProductNameField.manufactureYear:
        return snapshot.manufactureYear?.toString();
      case ProductNameField.color:
        return _clean(snapshot.color);
      case ProductNameField.size:
        return _clean(snapshot.size);
      case ProductNameField.barcode:
        return _clean(snapshot.barcode);
    }
  }

  static String? _clean(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
