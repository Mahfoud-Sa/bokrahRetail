import 'package:equatable/equatable.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_conversion_snapshot.dart';

/// Rounds a numeric quantity or conversion factor to 6 decimal places to prevent
/// IEEE 754 `double` floating-point drift during repeated stock calculations.
double roundUnitValue(double value) => (value * 1000000).round() / 1000000;

/// Normalizes a unit name for case-insensitive, whitespace-trimmed uniqueness checks.
String normalizeUnitName(String name) => name.trim().toLowerCase();

/// Returns `true` if any unit in [existingUnits] (excluding [excludeUnitId])
/// has the same normalized name as [candidateName].
bool hasDuplicateUnitName(
  Iterable<UnitEntity> existingUnits,
  String candidateName, {
  int? excludeUnitId,
}) {
  final normalized = normalizeUnitName(candidateName);
  if (normalized.isEmpty) return false;
  return existingUnits.any(
    (u) =>
        (excludeUnitId == null || u.id != excludeUnitId) &&
        normalizeUnitName(u.name) == normalized,
  );
}

/// Represents a unit of measurement (e.g. Piece, Kilogram, Liter, Carton).
///
/// - When [itemId] is `0`, the unit is a system-defined catalog unit belonging
///   to a global [MeasurementEntity] via [measurementId], with [factor]
///   relative to that measurement's base unit (`factor == 1.0`).
/// - When [itemId] is greater than `0` (or attached to an item in the editor),
///   [isItemBaseUnit] marks the item's primary base unit (`factor == 1.0`),
///   and every sibling unit on that item stores its [factor] relative to the
///   item's base unit — enabling cross-measurement combinations (e.g.
///   `1 Carton [Count] = 12 Bottles [Volume]`, `1 Sack [Count] = 25 kg [Weight]`).
class UnitEntity extends Equatable {
  final int? id;
  final String name;
  final String symbol;
  final int? measurementId;

  /// Conversion factor to the relevant base unit (base unit has factor 1.0).
  final double factor;

  /// Foreign key to ItemEntity (`0` for system-defined catalog units).
  final int itemId;

  /// Whether this unit is the designated primary base unit of its owning item.
  final bool isItemBaseUnit;

  /// Optional reference to the system catalog [UnitEntity.id] this item unit
  /// was derived from.
  final int? sourceUnitId;

  /// Optional parent unit ID when defined as a chain (e.g. Carton = 12 Rolls,
  /// Roll = 360 Meters). `null` means directly relative to the item's base unit.
  final int? parentUnitId;

  /// Quantity of [parentUnitId] contained in 1 of this unit (e.g. `12` for
  /// `1 Carton = 12 Rolls`).
  final double? parentQuantity;

  /// Optional user-chosen general/friendly label (e.g. `لفة كبيرة` or
  /// `لفة شبكات`) used to disambiguate units sharing the same [name].
  final String? generalName;

  final List<String> barcodes;

  const UnitEntity({
    this.id,
    required this.name,
    this.symbol = '',
    this.measurementId,
    required this.factor,
    required this.itemId,
    this.isItemBaseUnit = false,
    this.sourceUnitId,
    this.parentUnitId,
    this.parentQuantity,
    this.generalName,
    this.barcodes = const [],
  });

  bool get isBaseUnit => roundUnitValue(factor) == 1.0;

  bool get isSystemUnit => itemId == 0;

  /// Display label combining name and symbol when a symbol is set (e.g. `Kilogram (kg)`).
  String get displayLabel =>
      symbol.trim().isEmpty ? name : '$name (${symbol.trim()})';

  /// Converts a quantity expressed in this unit into the base unit quantity,
  /// rounded to 6 decimal places.
  double convertToBase(double quantity) => roundUnitValue(quantity * factor);

  /// Converts a quantity entered in this item unit directly into the owning
  /// item's base unit quantity, rounded to 6 decimal places.
  double toItemBaseQuantity(double qty) {
    if (factor <= 0) {
      throw ArgumentError('Conversion factor must be greater than zero.');
    }
    return roundUnitValue(qty * factor);
  }

  /// Creates an immutable invoice/receipt conversion snapshot locking in
  /// `unitId`, `enteredQuantity`, `appliedConversionFactor`, and `baseQuantity`.
  UnitConversionSnapshot toInvoiceSnapshot(double enteredQuantity) {
    final roundedEntered = roundUnitValue(enteredQuantity);
    final appliedFactor = roundUnitValue(factor);
    final baseQty = toItemBaseQuantity(roundedEntered);
    return UnitConversionSnapshot(
      unitId: id ?? sourceUnitId,
      unitName: name,
      unitSymbol: symbol,
      enteredQuantity: roundedEntered,
      appliedConversionFactor: appliedFactor,
      baseQuantity: baseQty,
    );
  }

  /// Converts a quantity expressed in this unit into [target] unit,
  /// rounded to 6 decimal places.
  ///
  /// Throws [ArgumentError] if [target] has a non-positive factor or belongs to
  /// a different measurement when both units are system units with different
  /// [measurementId] values.
  double convertTo(double quantity, UnitEntity target) {
    if (target.factor <= 0 || factor <= 0) {
      throw ArgumentError('Conversion factors must be greater than zero.');
    }
    if (isSystemUnit &&
        target.isSystemUnit &&
        measurementId != null &&
        target.measurementId != null &&
        measurementId != target.measurementId) {
      throw ArgumentError(
        'Cannot convert between units of different measurements '
        '($measurementId vs ${target.measurementId}).',
      );
    }
    return roundUnitValue((quantity * factor) / target.factor);
  }

  /// Returns a copy of this unit with the given fields replaced.
  UnitEntity copyWith({
    int? id,
    String? name,
    String? symbol,
    int? measurementId,
    bool clearMeasurementId = false,
    double? factor,
    int? itemId,
    bool? isItemBaseUnit,
    int? sourceUnitId,
    bool clearSourceUnitId = false,
    int? parentUnitId,
    bool clearParentUnitId = false,
    double? parentQuantity,
    bool clearParentQuantity = false,
    String? generalName,
    bool clearGeneralName = false,
    List<String>? barcodes,
  }) {
    return UnitEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      symbol: symbol ?? this.symbol,
      measurementId: clearMeasurementId
          ? null
          : (measurementId ?? this.measurementId),
      factor: factor ?? this.factor,
      itemId: itemId ?? this.itemId,
      isItemBaseUnit: isItemBaseUnit ?? this.isItemBaseUnit,
      sourceUnitId: clearSourceUnitId
          ? null
          : (sourceUnitId ?? this.sourceUnitId),
      parentUnitId: clearParentUnitId
          ? null
          : (parentUnitId ?? this.parentUnitId),
      parentQuantity: clearParentQuantity
          ? null
          : (parentQuantity ?? this.parentQuantity),
      generalName: clearGeneralName ? null : (generalName ?? this.generalName),
      barcodes: barcodes ?? this.barcodes,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    symbol,
    measurementId,
    factor,
    itemId,
    isItemBaseUnit,
    sourceUnitId,
    parentUnitId,
    parentQuantity,
    generalName,
    barcodes,
  ];
}
