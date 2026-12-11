import 'package:equatable/equatable.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/measurement_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_conversion_snapshot.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/repositories/unit_repository.dart';

enum UnitDeletionBlockReason { none, assignedToItem, baseUnitWithDependents }

class UnitDeletionCheckResult extends Equatable {
  final UnitDeletionBlockReason reason;
  final int dependentCount;

  const UnitDeletionCheckResult({
    required this.reason,
    this.dependentCount = 0,
  });

  const UnitDeletionCheckResult.allowed()
    : reason = UnitDeletionBlockReason.none,
      dependentCount = 0;

  bool get canDelete => reason == UnitDeletionBlockReason.none;

  @override
  List<Object?> get props => [reason, dependentCount];
}

class GetAllMeasurementsUseCase {
  final UnitRepository repository;
  GetAllMeasurementsUseCase(this.repository);

  Future<List<MeasurementEntity>> call() async {
    return await repository.getAllMeasurements();
  }
}

class SaveMeasurementUseCase {
  final UnitRepository repository;
  SaveMeasurementUseCase(this.repository);

  Future<MeasurementEntity?> call(MeasurementEntity measurement) async {
    return await repository.saveMeasurement(measurement);
  }
}

class UpdateMeasurementUseCase {
  final UnitRepository repository;
  UpdateMeasurementUseCase(this.repository);

  Future<bool> call(MeasurementEntity measurement) async {
    return await repository.updateMeasurement(measurement);
  }
}

class DeleteMeasurementUseCase {
  final UnitRepository repository;
  DeleteMeasurementUseCase(this.repository);

  Future<bool> call(int id) async {
    return await repository.deleteMeasurement(id);
  }
}

class CheckCanDeleteMeasurementUseCase {
  final UnitRepository repository;
  CheckCanDeleteMeasurementUseCase(this.repository);

  Future<UnitDeletionCheckResult> call(int measurementId) async {
    final allUnits = await repository.getAllUnits();
    final systemUnitsInMeasurement = allUnits
        .where((u) => u.isSystemUnit && u.measurementId == measurementId)
        .toList();
    final systemUnitIds = systemUnitsInMeasurement
        .map((u) => u.id)
        .whereType<int>()
        .toSet();

    final assignedItemUnits = allUnits.where((u) {
      if (u.isSystemUnit) return false;
      if (u.measurementId == measurementId) return true;
      if (u.sourceUnitId != null && systemUnitIds.contains(u.sourceUnitId)) {
        return true;
      }
      return false;
    }).toList();

    if (assignedItemUnits.isNotEmpty) {
      return UnitDeletionCheckResult(
        reason: UnitDeletionBlockReason.assignedToItem,
        dependentCount: assignedItemUnits.map((u) => u.itemId).toSet().length,
      );
    }

    final hasBaseUnit = systemUnitsInMeasurement.any((u) => u.isBaseUnit);
    if (hasBaseUnit && systemUnitsInMeasurement.length > 1) {
      return UnitDeletionCheckResult(
        reason: UnitDeletionBlockReason.baseUnitWithDependents,
        dependentCount: systemUnitsInMeasurement.length - 1,
      );
    }

    return const UnitDeletionCheckResult.allowed();
  }
}

class GetAllUnitsUseCase {
  final UnitRepository repository;
  GetAllUnitsUseCase(this.repository);

  Future<List<UnitEntity>> call() async {
    return await repository.getAllUnits();
  }
}

class GetSystemUnitsUseCase {
  final UnitRepository repository;
  GetSystemUnitsUseCase(this.repository);

  Future<List<UnitEntity>> call() async {
    return await repository.getSystemUnits();
  }
}

class GetUnitsByItemIdUseCase {
  final UnitRepository repository;
  GetUnitsByItemIdUseCase(this.repository);

  Future<List<UnitEntity>> call(int itemId) async {
    return await repository.getUnitsByItemId(itemId);
  }
}

class GetUnitsByMeasurementIdUseCase {
  final UnitRepository repository;
  GetUnitsByMeasurementIdUseCase(this.repository);

  Future<List<UnitEntity>> call(int measurementId) async {
    return await repository.getUnitsByMeasurementId(measurementId);
  }
}

class SaveUnitUseCase {
  final UnitRepository repository;
  SaveUnitUseCase(this.repository);

  Future<UnitEntity?> call(UnitEntity unit) async {
    return await repository.saveUnit(unit);
  }
}

class UpdateUnitUseCase {
  final UnitRepository repository;
  UpdateUnitUseCase(this.repository);

  Future<bool> call(UnitEntity unit) async {
    return await repository.updateUnit(unit);
  }
}

class DeleteUnitUseCase {
  final UnitRepository repository;
  DeleteUnitUseCase(this.repository);

  Future<bool> call(int id) async {
    return await repository.deleteUnit(id);
  }
}

class CheckCanDeleteUnitUseCase {
  final UnitRepository repository;
  CheckCanDeleteUnitUseCase(this.repository);

  Future<UnitDeletionCheckResult> call(int unitId) async {
    final allUnits = await repository.getAllUnits();
    final target = allUnits.where((u) => u.id == unitId).firstOrNull;
    if (target == null) return const UnitDeletionCheckResult.allowed();

    if (target.isSystemUnit) {
      final assignedItemUnits = allUnits.where((u) {
        if (u.isSystemUnit) return false;
        if (u.sourceUnitId != null && u.sourceUnitId == target.id) return true;
        return u.sourceUnitId == null &&
            u.name.trim().toLowerCase() == target.name.trim().toLowerCase() &&
            u.measurementId == target.measurementId;
      }).toList();

      if (assignedItemUnits.isNotEmpty) {
        return UnitDeletionCheckResult(
          reason: UnitDeletionBlockReason.assignedToItem,
          dependentCount: assignedItemUnits.map((u) => u.itemId).toSet().length,
        );
      }

      if (target.isBaseUnit && target.measurementId != null) {
        final dependentSiblings = allUnits
            .where(
              (u) =>
                  u.isSystemUnit &&
                  u.measurementId == target.measurementId &&
                  u.id != target.id,
            )
            .toList();
        if (dependentSiblings.isNotEmpty) {
          return UnitDeletionCheckResult(
            reason: UnitDeletionBlockReason.baseUnitWithDependents,
            dependentCount: dependentSiblings.length,
          );
        }
      }
    }

    return const UnitDeletionCheckResult.allowed();
  }
}

/// Safely switches the base unit of a measurement by recalculating all sibling
/// system units in that measurement so only one unit has `factor == 1.0`.
class SwitchMeasurementBaseUnitUseCase {
  final UnitRepository repository;
  SwitchMeasurementBaseUnitUseCase(this.repository);

  /// Pure recalculation helper: divides each sibling unit's factor by
  /// [ratioToPreviousBase] and rounds to 6 decimal places.
  static List<UnitEntity> recalculateSiblingFactors(
    List<UnitEntity> siblings,
    double ratioToPreviousBase,
  ) {
    if (ratioToPreviousBase <= 0) {
      throw ArgumentError('Conversion ratio must be greater than zero.');
    }
    return siblings
        .map(
          (sibling) => sibling.copyWith(
            factor: roundUnitValue(sibling.factor / ratioToPreviousBase),
          ),
        )
        .toList();
  }

  /// Promotes [newBaseUnit] to `factor == 1.0` within its measurement and
  /// divides all sibling system units' factors by [ratioToPreviousBase].
  Future<bool> call({
    required UnitEntity newBaseUnit,
    required double ratioToPreviousBase,
  }) async {
    if (newBaseUnit.measurementId == null || ratioToPreviousBase <= 0) {
      return false;
    }

    final systemUnits = await repository.getSystemUnits();
    if (normalizeUnitName(newBaseUnit.name).isEmpty ||
        hasDuplicateUnitName(
          systemUnits,
          newBaseUnit.name,
          excludeUnitId: newBaseUnit.id,
        )) {
      return false;
    }

    final siblings = systemUnits
        .where(
          (u) =>
              u.measurementId == newBaseUnit.measurementId &&
              u.id != newBaseUnit.id,
        )
        .toList();

    final recalculatedSiblings = recalculateSiblingFactors(
      siblings,
      ratioToPreviousBase,
    );

    for (final sibling in recalculatedSiblings) {
      final ok = await repository.updateUnit(sibling);
      if (!ok) return false;
    }

    final promotedBase = newBaseUnit.copyWith(factor: 1.0);
    if (promotedBase.id != null) {
      return await repository.updateUnit(promotedBase);
    } else {
      final saved = await repository.saveUnit(promotedBase);
      return saved != null;
    }
  }
}

/// Manages item-level base unit designation and cross-measurement factor
/// normalization relative to the item's primary base unit.
class SetItemBaseUnitUseCase {
  /// Ensures an item unit list has exactly one [UnitEntity.isItemBaseUnit]
  /// with `factor == 1.0`, defaulting to the first unit with `factor == 1.0`
  /// or the first attached unit.
  List<UnitEntity> ensureBaseUnit(List<UnitEntity> itemUnits) {
    if (itemUnits.isEmpty) return const [];
    final existingBaseIdx = itemUnits.indexWhere((u) => u.isItemBaseUnit);
    if (existingBaseIdx != -1) {
      return call(itemUnits, existingBaseIdx);
    }
    final factorOneIdx = itemUnits.indexWhere(
      (u) => roundUnitValue(u.factor) == 1.0,
    );
    return call(itemUnits, factorOneIdx != -1 ? factorOneIdx : 0);
  }

  /// Designates `itemUnits[newBaseIndex]` as the item's primary base unit
  /// (`isItemBaseUnit: true, factor: 1.0`) and recalculates every sibling
  /// unit's factor relative to it, rounded to 6 decimal places.
  List<UnitEntity> call(List<UnitEntity> itemUnits, int newBaseIndex) {
    if (itemUnits.isEmpty) return const [];
    if (newBaseIndex < 0 || newBaseIndex >= itemUnits.length) {
      throw RangeError.index(newBaseIndex, itemUnits, 'newBaseIndex');
    }

    final baseFactor = itemUnits[newBaseIndex].factor;
    if (baseFactor <= 0) {
      throw ArgumentError('Base unit factor must be greater than zero.');
    }

    return List<UnitEntity>.generate(itemUnits.length, (i) {
      final unit = itemUnits[i];
      if (i == newBaseIndex) {
        return unit.copyWith(factor: 1.0, isItemBaseUnit: true);
      }
      return unit.copyWith(
        factor: roundUnitValue(unit.factor / baseFactor),
        isItemBaseUnit: false,
      );
    });
  }
}

class SaveUnitsUseCase {
  final UnitRepository repository;
  SaveUnitsUseCase(this.repository);

  Future<bool> call(List<UnitEntity> units) async {
    return await repository.saveUnits(units);
  }
}

class DeleteUnitsByItemIdUseCase {
  final UnitRepository repository;
  DeleteUnitsByItemIdUseCase(this.repository);

  Future<bool> call(int itemId) async {
    return await repository.deleteUnitsByItemId(itemId);
  }
}

/// Converts a numeric quantity from one [UnitEntity] to another, rounded to
/// 6 decimal places to prevent floating-point drift.
class ConvertUnitQuantityUseCase {
  double call({
    required double quantity,
    required UnitEntity from,
    required UnitEntity to,
  }) {
    return from.convertTo(quantity, to);
  }
}

/// Converts an item unit quantity directly to the item's base unit and builds
/// an immutable [UnitConversionSnapshot] for POS/Sales and Purchase Invoices.
class ConvertItemUnitToBaseUseCase {
  double toItemBaseQuantity(UnitEntity itemUnit, double quantity) {
    return itemUnit.toItemBaseQuantity(quantity);
  }

  UnitConversionSnapshot createInvoiceSnapshot({
    required UnitEntity itemUnit,
    required double enteredQuantity,
  }) {
    return itemUnit.toInvoiceSnapshot(enteredQuantity);
  }
}

/// Filters units by name, symbol, measurement name, conversion factor, or barcodes.
class SearchUnitsUseCase {
  List<UnitEntity> call(
    List<UnitEntity> units,
    String query, {
    Map<int, String> measurementNames = const {},
    int? measurementIdFilter,
  }) {
    final byMeasurement = measurementIdFilter == null
        ? units
        : units.where((u) => u.measurementId == measurementIdFilter).toList();

    final q = query.trim().toLowerCase();
    if (q.isEmpty) return byMeasurement;

    return byMeasurement.where((unit) {
      if (unit.name.toLowerCase().contains(q)) return true;
      if (unit.symbol.toLowerCase().contains(q)) return true;
      if (unit.factor.toString().contains(q)) return true;
      if (unit.measurementId != null) {
        final mName = measurementNames[unit.measurementId!];
        if (mName != null && mName.toLowerCase().contains(q)) return true;
      }
      return unit.barcodes.any((b) => b.toLowerCase().contains(q));
    }).toList();
  }
}
