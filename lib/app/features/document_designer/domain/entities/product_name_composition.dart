import 'package:equatable/equatable.dart';

/// Verified [ItemEntity] fields that can be composed into a document line's
/// displayed product name.
///
/// Only fields present in the current [ItemEntity] model are included.
/// Unavailable attributes (SKU, Model, custom attributes) are intentionally
/// omitted.
enum ProductNameField {
  productName('product_name'),
  subname('subname'),
  popularName('popular_name'),
  companyName('company_name'),
  brand('brand'),
  shortDescription('short_description'),
  fullDescription('full_description'),
  manufactureYear('manufacture_year'),
  color('color'),
  size('size'),
  barcode('barcode');

  final String key;
  const ProductNameField(this.key);

  static ProductNameField? tryFromKey(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return null;
    for (final field in ProductNameField.values) {
      if (field.key == normalized || field.name.toLowerCase() == normalized) {
        return field;
      }
    }
    return null;
  }
}

/// Ordered list of [ProductNameField] tokens and separator used to compose
/// an item's display name on rendered documents.
class ProductNameComposition extends Equatable {
  final List<ProductNameField> fields;
  final String separator;

  const ProductNameComposition({
    this.fields = const [ProductNameField.productName],
    this.separator = ' - ',
  });

  factory ProductNameComposition.fromMap(Map<String, dynamic> map) {
    final rawFields = map['fields'];
    final parsed = <ProductNameField>[];
    if (rawFields is List) {
      for (final entry in rawFields) {
        final field = ProductNameField.tryFromKey(entry?.toString());
        if (field != null && !parsed.contains(field)) {
          parsed.add(field);
        }
      }
    }
    return ProductNameComposition(
      fields: parsed.isEmpty ? const [ProductNameField.productName] : parsed,
      separator: map['separator']?.toString() ?? ' - ',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fields': fields.map((f) => f.key).toList(growable: false),
      'separator': separator,
    };
  }

  ProductNameComposition copyWith({
    List<ProductNameField>? fields,
    String? separator,
  }) {
    return ProductNameComposition(
      fields: fields ?? this.fields,
      separator: separator ?? this.separator,
    );
  }

  @override
  List<Object?> get props => [fields, separator];
}
