import 'dart:convert';
import 'package:bokrah_retailer/app/features/units/data/models/measurement_model.dart';
import 'package:bokrah_retailer/app/features/units/data/models/unit_model.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class UnitLocalDataSource {
  // Measurements
  Future<List<MeasurementModel>> getAllMeasurements();
  Future<MeasurementModel?> saveMeasurement(MeasurementModel measurement);
  Future<bool> updateMeasurement(MeasurementModel measurement);
  Future<bool> deleteMeasurement(int id);

  // Units
  Future<List<UnitModel>> getAllUnits();
  Future<UnitModel?> saveUnit(UnitModel unit);
  Future<bool> updateUnit(UnitModel unit);
  Future<bool> deleteUnit(int id);
  Future<bool> saveUnits(List<UnitModel> units);
  Future<bool> deleteUnitsByItemId(int itemId);
}

class UnitLocalDataSourceImpl implements UnitLocalDataSource {
  static const String _unitsKey = 'units_list';
  static const String _measurementsKey = 'measurements_list';
  static const String _seededKey = 'units_measurements_seeded_v1';

  final SharedPreferences sharedPreferences;
  final bool seedDefaults;

  UnitLocalDataSourceImpl({
    required this.sharedPreferences,
    this.seedDefaults = true,
  });

  static const List<MeasurementModel> _defaultMeasurements = [
    MeasurementModel(id: 1, name: 'العدد', description: 'وحدات العدّ والتعبئة'),
    MeasurementModel(
      id: 2,
      name: 'الوزن',
      description: 'وحدات قياس الكتلة والوزن',
    ),
    MeasurementModel(
      id: 3,
      name: 'الحجم',
      description: 'وحدات قياس السوائل والحجم',
    ),
    MeasurementModel(
      id: 4,
      name: 'الطول',
      description: 'وحدات قياس الطول والمسافة',
    ),
  ];

  static const List<UnitModel> _defaultUnits = [
    // Count (measurementId: 1)
    UnitModel(
      id: 1,
      name: 'حبة',
      symbol: 'pcs',
      measurementId: 1,
      factor: 1.0,
      itemId: 0,
    ),
    UnitModel(
      id: 2,
      name: 'درزن',
      symbol: 'dz',
      measurementId: 1,
      factor: 12.0,
      itemId: 0,
    ),
    UnitModel(
      id: 3,
      name: 'كرتون',
      symbol: 'ctn',
      measurementId: 1,
      factor: 24.0,
      itemId: 0,
    ),
    // Weight (measurementId: 2)
    UnitModel(
      id: 4,
      name: 'جرام',
      symbol: 'g',
      measurementId: 2,
      factor: 1.0,
      itemId: 0,
    ),
    UnitModel(
      id: 5,
      name: 'كيلوجرام',
      symbol: 'kg',
      measurementId: 2,
      factor: 1000.0,
      itemId: 0,
    ),
    // Volume (measurementId: 3)
    UnitModel(
      id: 6,
      name: 'ملليلتر',
      symbol: 'mL',
      measurementId: 3,
      factor: 1.0,
      itemId: 0,
    ),
    UnitModel(
      id: 7,
      name: 'لتر',
      symbol: 'L',
      measurementId: 3,
      factor: 1000.0,
      itemId: 0,
    ),
    // Length (measurementId: 4)
    UnitModel(
      id: 8,
      name: 'سنتيمتر',
      symbol: 'cm',
      measurementId: 4,
      factor: 1.0,
      itemId: 0,
    ),
    UnitModel(
      id: 9,
      name: 'متر',
      symbol: 'm',
      measurementId: 4,
      factor: 100.0,
      itemId: 0,
    ),
  ];

  Future<void> _ensureDefaultsSeeded() async {
    if (!seedDefaults) return;
    if (sharedPreferences.getBool(_seededKey) == true) return;

    final existingMeasurements =
        sharedPreferences.getStringList(_measurementsKey) ?? [];
    final existingUnits = sharedPreferences.getStringList(_unitsKey) ?? [];

    if (existingMeasurements.isEmpty) {
      await sharedPreferences.setStringList(
        _measurementsKey,
        _defaultMeasurements.map((m) => json.encode(m.toMap())).toList(),
      );
    }

    if (existingUnits.isEmpty) {
      await sharedPreferences.setStringList(
        _unitsKey,
        _defaultUnits.map((u) => json.encode(u.toMap())).toList(),
      );
    }

    await sharedPreferences.setBool(_seededKey, true);
  }

  List<MeasurementModel> _readMeasurementsSync() {
    final measurementsJson =
        sharedPreferences.getStringList(_measurementsKey) ?? [];
    return measurementsJson.map((jsonString) {
      final map = json.decode(jsonString) as Map<String, dynamic>;
      return MeasurementModel.fromMap(map);
    }).toList();
  }

  List<UnitModel> _readUnitsSync() {
    final unitsJson = sharedPreferences.getStringList(_unitsKey) ?? [];
    return unitsJson.map((jsonString) {
      final map = json.decode(jsonString) as Map<String, dynamic>;
      return UnitModel.fromMap(map);
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // Measurements
  // ---------------------------------------------------------------------------

  @override
  Future<List<MeasurementModel>> getAllMeasurements() async {
    await _ensureDefaultsSeeded();
    return _readMeasurementsSync();
  }

  @override
  Future<MeasurementModel?> saveMeasurement(
    MeasurementModel measurement,
  ) async {
    try {
      await _ensureDefaultsSeeded();
      final all = _readMeasurementsSync();
      final nextId =
          measurement.id ??
          (all.fold<int>(
                0,
                (max, m) => (m.id != null && m.id! > max) ? m.id! : max,
              ) +
              1);
      final trimmedDesc = measurement.description?.trim();
      final saved = MeasurementModel(
        id: nextId,
        name: measurement.name.trim(),
        description: (trimmedDesc == null || trimmedDesc.isEmpty)
            ? null
            : trimmedDesc,
      );
      all.add(saved);
      final ok = await sharedPreferences.setStringList(
        _measurementsKey,
        all.map((m) => json.encode(m.toMap())).toList(),
      );
      return ok ? saved : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> updateMeasurement(MeasurementModel measurement) async {
    try {
      if (measurement.id == null) return false;
      await _ensureDefaultsSeeded();
      final all = _readMeasurementsSync();
      final index = all.indexWhere((m) => m.id == measurement.id);
      if (index == -1) return false;

      final trimmedDesc = measurement.description?.trim();
      all[index] = MeasurementModel(
        id: measurement.id,
        name: measurement.name.trim(),
        description: (trimmedDesc == null || trimmedDesc.isEmpty)
            ? null
            : trimmedDesc,
      );
      return await sharedPreferences.setStringList(
        _measurementsKey,
        all.map((m) => json.encode(m.toMap())).toList(),
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> deleteMeasurement(int id) async {
    try {
      await _ensureDefaultsSeeded();
      final all = _readMeasurementsSync();
      final initialLength = all.length;
      all.removeWhere((m) => m.id == id);
      if (all.length == initialLength) return false;

      final ok = await sharedPreferences.setStringList(
        _measurementsKey,
        all.map((m) => json.encode(m.toMap())).toList(),
      );
      if (!ok) return false;

      // Clear dangling measurementId references on existing units without losing them.
      final allUnits = _readUnitsSync();
      var unitsModified = false;
      final updatedUnits = allUnits.map((u) {
        if (u.measurementId == id) {
          unitsModified = true;
          return UnitModel(
            id: u.id,
            name: u.name,
            symbol: u.symbol,
            measurementId: null,
            factor: u.factor,
            itemId: u.itemId,
            isItemBaseUnit: u.isItemBaseUnit,
            sourceUnitId: u.sourceUnitId,
            barcodes: u.barcodes,
          );
        }
        return u;
      }).toList();

      if (unitsModified) {
        await sharedPreferences.setStringList(
          _unitsKey,
          updatedUnits.map((u) => json.encode(u.toMap())).toList(),
        );
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Units
  // ---------------------------------------------------------------------------

  @override
  Future<List<UnitModel>> getAllUnits() async {
    await _ensureDefaultsSeeded();
    return _readUnitsSync();
  }

  @override
  Future<UnitModel?> saveUnit(UnitModel unit) async {
    try {
      final trimmedName = unit.name.trim();
      if (trimmedName.isEmpty) return null;

      await _ensureDefaultsSeeded();
      final allUnits = _readUnitsSync();
      final sameScopeUnits = allUnits.where((u) => u.itemId == unit.itemId);
      if (hasDuplicateUnitName(sameScopeUnits, trimmedName)) {
        return null;
      }

      final nextId =
          unit.id ??
          (allUnits.fold<int>(
                0,
                (max, u) => (u.id != null && u.id! > max) ? u.id! : max,
              ) +
              1);
      final saved = UnitModel(
        id: nextId,
        name: unit.name.trim(),
        symbol: unit.symbol.trim(),
        measurementId: unit.measurementId,
        factor: roundUnitValue(unit.factor),
        itemId: unit.itemId,
        isItemBaseUnit: unit.isItemBaseUnit,
        sourceUnitId: unit.sourceUnitId,
        barcodes: unit.barcodes,
      );
      allUnits.add(saved);
      final unitsJson = allUnits.map((u) => json.encode(u.toMap())).toList();
      final ok = await sharedPreferences.setStringList(_unitsKey, unitsJson);
      return ok ? saved : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> updateUnit(UnitModel unit) async {
    try {
      if (unit.id == null) return false;
      final trimmedName = unit.name.trim();
      if (trimmedName.isEmpty) return false;

      await _ensureDefaultsSeeded();
      final allUnits = _readUnitsSync();
      final index = allUnits.indexWhere((u) => u.id == unit.id);
      if (index == -1) return false;

      final sameScopeUnits = allUnits.where((u) => u.itemId == unit.itemId);
      if (hasDuplicateUnitName(
        sameScopeUnits,
        trimmedName,
        excludeUnitId: unit.id,
      )) {
        return false;
      }

      allUnits[index] = UnitModel(
        id: unit.id,
        name: unit.name.trim(),
        symbol: unit.symbol.trim(),
        measurementId: unit.measurementId,
        factor: roundUnitValue(unit.factor),
        itemId: unit.itemId,
        isItemBaseUnit: unit.isItemBaseUnit,
        sourceUnitId: unit.sourceUnitId,
        barcodes: unit.barcodes,
      );
      final unitsJson = allUnits.map((u) => json.encode(u.toMap())).toList();
      return await sharedPreferences.setStringList(_unitsKey, unitsJson);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> deleteUnit(int id) async {
    try {
      await _ensureDefaultsSeeded();
      final allUnits = _readUnitsSync();
      final initialLength = allUnits.length;
      allUnits.removeWhere((u) => u.id == id);
      if (allUnits.length == initialLength) return false;

      final unitsJson = allUnits.map((u) => json.encode(u.toMap())).toList();
      return await sharedPreferences.setStringList(_unitsKey, unitsJson);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> saveUnits(List<UnitModel> units) async {
    try {
      final seenNamesByItem = <int, Set<String>>{};
      for (final u in units) {
        final normalized = normalizeUnitName(u.name);
        if (normalized.isEmpty) return false;
        final names = seenNamesByItem.putIfAbsent(u.itemId, () => <String>{});
        if (!names.add(normalized)) {
          return false;
        }
      }

      await _ensureDefaultsSeeded();
      final allUnits = _readUnitsSync();

      // Remove old units for the items affected to prevent duplicates
      final itemIds = units.map((u) => u.itemId).toSet();
      allUnits.removeWhere((u) => itemIds.contains(u.itemId));

      var maxId = allUnits.fold<int>(
        0,
        (max, u) => (u.id != null && u.id! > max) ? u.id! : max,
      );

      // Add new units with sequential IDs if missing
      final unitsToSave = units.map((u) {
        if (u.id == null) {
          maxId += 1;
          return UnitModel(
            id: maxId,
            name: u.name.trim(),
            symbol: u.symbol.trim(),
            measurementId: u.measurementId,
            factor: roundUnitValue(u.factor),
            itemId: u.itemId,
            isItemBaseUnit: u.isItemBaseUnit,
            sourceUnitId: u.sourceUnitId,
            barcodes: u.barcodes,
          );
        }
        return UnitModel(
          id: u.id,
          name: u.name.trim(),
          symbol: u.symbol.trim(),
          measurementId: u.measurementId,
          factor: roundUnitValue(u.factor),
          itemId: u.itemId,
          isItemBaseUnit: u.isItemBaseUnit,
          sourceUnitId: u.sourceUnitId,
          barcodes: u.barcodes,
        );
      }).toList();

      allUnits.addAll(unitsToSave);

      final unitsJson = allUnits.map((u) => json.encode(u.toMap())).toList();
      return await sharedPreferences.setStringList(_unitsKey, unitsJson);
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> deleteUnitsByItemId(int itemId) async {
    try {
      await _ensureDefaultsSeeded();
      final allUnits = _readUnitsSync();
      allUnits.removeWhere((u) => u.itemId == itemId);

      final unitsJson = allUnits.map((u) => json.encode(u.toMap())).toList();
      return await sharedPreferences.setStringList(_unitsKey, unitsJson);
    } catch (e) {
      return false;
    }
  }
}
