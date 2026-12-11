import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';

class UnitModel extends UnitEntity {
  const UnitModel({
    super.id,
    required super.name,
    super.symbol = '',
    super.measurementId,
    required super.factor,
    required super.itemId,
    super.isItemBaseUnit = false,
    super.sourceUnitId,
    super.barcodes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'symbol': symbol,
      if (measurementId != null) 'measurementId': measurementId,
      'factor': factor,
      'itemId': itemId,
      'isItemBaseUnit': isItemBaseUnit,
      if (sourceUnitId != null) 'sourceUnitId': sourceUnitId,
      'barcodes': barcodes,
    };
  }

  factory UnitModel.fromMap(Map<String, dynamic> map) {
    final rawMeasurementId = map['measurementId'];
    final parsedMeasurementId = rawMeasurementId is int
        ? rawMeasurementId
        : (rawMeasurementId != null ? int.tryParse('$rawMeasurementId') : null);
    final rawItemId = map['itemId'];
    final parsedItemId = rawItemId is int
        ? rawItemId
        : (int.tryParse('$rawItemId') ?? 0);
    final rawSourceUnitId = map['sourceUnitId'];
    final parsedSourceUnitId = rawSourceUnitId is int
        ? rawSourceUnitId
        : (rawSourceUnitId != null ? int.tryParse('$rawSourceUnitId') : null);
    final parsedFactor = (map['factor'] is num)
        ? (map['factor'] as num).toDouble()
        : (double.tryParse('${map['factor']}') ?? 1.0);
    final rawIsItemBase = map['isItemBaseUnit'];
    final parsedIsItemBase = rawIsItemBase is bool
        ? rawIsItemBase
        : (parsedItemId > 0 && roundUnitValue(parsedFactor) == 1.0);

    return UnitModel(
      id: map['id'] is int ? map['id'] as int : int.tryParse('${map['id']}'),
      name: (map['name'] ?? '').toString(),
      symbol: (map['symbol'] ?? '').toString(),
      measurementId: parsedMeasurementId,
      factor: parsedFactor,
      itemId: parsedItemId,
      isItemBaseUnit: parsedIsItemBase,
      sourceUnitId: parsedSourceUnitId,
      barcodes: List<String>.from(map['barcodes'] ?? const []),
    );
  }

  factory UnitModel.fromEntity(UnitEntity entity) {
    return UnitModel(
      id: entity.id,
      name: entity.name,
      symbol: entity.symbol,
      measurementId: entity.measurementId,
      factor: entity.factor,
      itemId: entity.itemId,
      isItemBaseUnit: entity.isItemBaseUnit,
      sourceUnitId: entity.sourceUnitId,
      barcodes: entity.barcodes,
    );
  }
}
