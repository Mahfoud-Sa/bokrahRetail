import 'package:equatable/equatable.dart';

/// Immutable snapshot of a unit conversion locked at transaction time for
/// POS/Sales receipts and Purchase Invoice lines.
///
/// Storing this snapshot prevents historical stock or pricing records from
/// drifting if a unit's conversion factor is later modified.
class UnitConversionSnapshot extends Equatable {
  final int? unitId;
  final String unitName;
  final String unitSymbol;
  final double enteredQuantity;
  final double appliedConversionFactor;
  final double baseQuantity;

  const UnitConversionSnapshot({
    required this.unitId,
    this.unitName = '',
    this.unitSymbol = '',
    required this.enteredQuantity,
    required this.appliedConversionFactor,
    required this.baseQuantity,
  });

  Map<String, dynamic> toMap() {
    return {
      'unitId': unitId,
      'unitName': unitName,
      'unitSymbol': unitSymbol,
      'enteredQuantity': enteredQuantity,
      'appliedConversionFactor': appliedConversionFactor,
      'baseQuantity': baseQuantity,
    };
  }

  factory UnitConversionSnapshot.fromMap(Map<String, dynamic> map) {
    final rawUnitId = map['unitId'];
    final parsedUnitId = rawUnitId is int
        ? rawUnitId
        : (rawUnitId != null ? int.tryParse('$rawUnitId') : null);

    double parseDouble(dynamic val, [double fallback = 0.0]) {
      if (val is num) return val.toDouble();
      return double.tryParse('$val') ?? fallback;
    }

    return UnitConversionSnapshot(
      unitId: parsedUnitId,
      unitName: (map['unitName'] ?? '').toString(),
      unitSymbol: (map['unitSymbol'] ?? '').toString(),
      enteredQuantity: parseDouble(map['enteredQuantity']),
      appliedConversionFactor: parseDouble(map['appliedConversionFactor'], 1.0),
      baseQuantity: parseDouble(map['baseQuantity']),
    );
  }

  @override
  List<Object?> get props => [
    unitId,
    unitName,
    unitSymbol,
    enteredQuantity,
    appliedConversionFactor,
    baseQuantity,
  ];
}
