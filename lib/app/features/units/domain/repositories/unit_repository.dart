import 'package:bokrah_retailer/app/features/units/domain/entities/measurement_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';

abstract class UnitRepository {
  // Measurements
  Future<List<MeasurementEntity>> getAllMeasurements();
  Future<MeasurementEntity?> saveMeasurement(MeasurementEntity measurement);
  Future<bool> updateMeasurement(MeasurementEntity measurement);
  Future<bool> deleteMeasurement(int id);

  // Units
  Future<List<UnitEntity>> getAllUnits();
  Future<List<UnitEntity>> getSystemUnits();
  Future<List<UnitEntity>> getUnitsByItemId(int itemId);
  Future<List<UnitEntity>> getUnitsByMeasurementId(int measurementId);
  Future<UnitEntity?> saveUnit(UnitEntity unit);
  Future<bool> updateUnit(UnitEntity unit);
  Future<bool> deleteUnit(int id);
  Future<bool> saveUnits(List<UnitEntity> units);
  Future<bool> deleteUnitsByItemId(int itemId);
}
