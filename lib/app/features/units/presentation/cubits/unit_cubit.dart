import 'package:bokrah_retailer/app/features/units/domain/entities/measurement_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/usecases/unit_usecases.dart';
import 'package:bokrah_retailer/app/features/units/presentation/cubits/unit_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UnitCubit extends Cubit<UnitState> {
  final GetAllMeasurementsUseCase getAllMeasurementsUseCase;
  final SaveMeasurementUseCase saveMeasurementUseCase;
  final UpdateMeasurementUseCase updateMeasurementUseCase;
  final DeleteMeasurementUseCase deleteMeasurementUseCase;
  final CheckCanDeleteMeasurementUseCase checkCanDeleteMeasurementUseCase;
  final GetAllUnitsUseCase getAllUnitsUseCase;
  final GetUnitsByItemIdUseCase getUnitsByItemIdUseCase;
  final SaveUnitUseCase saveUnitUseCase;
  final UpdateUnitUseCase updateUnitUseCase;
  final DeleteUnitUseCase deleteUnitUseCase;
  final CheckCanDeleteUnitUseCase checkCanDeleteUnitUseCase;
  final SwitchMeasurementBaseUnitUseCase switchMeasurementBaseUnitUseCase;
  final SaveUnitsUseCase saveUnitsUseCase;
  final DeleteUnitsByItemIdUseCase deleteUnitsByItemIdUseCase;

  UnitCubit({
    required this.getAllMeasurementsUseCase,
    required this.saveMeasurementUseCase,
    required this.updateMeasurementUseCase,
    required this.deleteMeasurementUseCase,
    required this.checkCanDeleteMeasurementUseCase,
    required this.getAllUnitsUseCase,
    required this.getUnitsByItemIdUseCase,
    required this.saveUnitUseCase,
    required this.updateUnitUseCase,
    required this.deleteUnitUseCase,
    required this.checkCanDeleteUnitUseCase,
    required this.switchMeasurementBaseUnitUseCase,
    required this.saveUnitsUseCase,
    required this.deleteUnitsByItemIdUseCase,
  }) : super(UnitInitial());

  Future<void> loadAllUnits() async {
    emit(UnitLoading());
    try {
      final results = await Future.wait([
        getAllMeasurementsUseCase(),
        getAllUnitsUseCase(),
      ]);
      final measurements = results[0] as List<MeasurementEntity>;
      final units = results[1] as List<UnitEntity>;
      emit(UnitLoaded(units, measurements: measurements));
    } catch (e) {
      emit(UnitError(e.toString()));
    }
  }

  Future<void> refresh() => loadAllUnits();

  Future<void> loadUnitsByItemId(int itemId) async {
    emit(UnitLoading());
    try {
      final results = await Future.wait([
        getAllMeasurementsUseCase(),
        getUnitsByItemIdUseCase(itemId),
      ]);
      final measurements = results[0] as List<MeasurementEntity>;
      final units = results[1] as List<UnitEntity>;
      emit(UnitLoaded(units, measurements: measurements));
    } catch (e) {
      emit(UnitError(e.toString()));
    }
  }

  // ---------------------------------------------------------------------------
  // Measurements
  // ---------------------------------------------------------------------------

  Future<MeasurementEntity?> saveMeasurement(
    MeasurementEntity measurement,
  ) async {
    try {
      final saved = await saveMeasurementUseCase(measurement);
      if (saved != null) {
        await loadAllUnits();
      }
      return saved;
    } catch (e) {
      emit(UnitError(e.toString()));
      return null;
    }
  }

  Future<bool> updateMeasurement(MeasurementEntity measurement) async {
    try {
      final success = await updateMeasurementUseCase(measurement);
      if (success) {
        await loadAllUnits();
        return true;
      }
      return false;
    } catch (e) {
      emit(UnitError(e.toString()));
      return false;
    }
  }

  Future<UnitDeletionCheckResult> checkCanDeleteMeasurement(int id) async {
    return await checkCanDeleteMeasurementUseCase(id);
  }

  Future<bool> deleteMeasurement(int id) async {
    try {
      final success = await deleteMeasurementUseCase(id);
      if (success) {
        await loadAllUnits();
        return true;
      }
      return false;
    } catch (e) {
      emit(UnitError(e.toString()));
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Units
  // ---------------------------------------------------------------------------

  Future<bool> saveUnit(UnitEntity unit) async {
    try {
      final saved = await saveUnitUseCase(unit);
      if (saved != null) {
        await loadAllUnits();
        return true;
      }
      return false;
    } catch (e) {
      emit(UnitError(e.toString()));
      return false;
    }
  }

  Future<bool> updateUnit(UnitEntity unit) async {
    try {
      final success = await updateUnitUseCase(unit);
      if (success) {
        await loadAllUnits();
        return true;
      }
      return false;
    } catch (e) {
      emit(UnitError(e.toString()));
      return false;
    }
  }

  Future<bool> switchMeasurementBaseUnit({
    required UnitEntity newBaseUnit,
    required double ratioToPreviousBase,
  }) async {
    try {
      final success = await switchMeasurementBaseUnitUseCase(
        newBaseUnit: newBaseUnit,
        ratioToPreviousBase: ratioToPreviousBase,
      );
      if (success) {
        await loadAllUnits();
        return true;
      }
      return false;
    } catch (e) {
      emit(UnitError(e.toString()));
      return false;
    }
  }

  Future<UnitDeletionCheckResult> checkCanDeleteUnit(int id) async {
    return await checkCanDeleteUnitUseCase(id);
  }

  Future<bool> deleteUnit(int id) async {
    try {
      final success = await deleteUnitUseCase(id);
      if (success) {
        await loadAllUnits();
        return true;
      }
      return false;
    } catch (e) {
      emit(UnitError(e.toString()));
      return false;
    }
  }

  Future<void> saveUnits(List<UnitEntity> units) async {
    try {
      final success = await saveUnitsUseCase(units);
      if (success) {
        await loadAllUnits();
      } else {
        emit(const UnitError('فشل حفظ الوحدات'));
      }
    } catch (e) {
      emit(UnitError(e.toString()));
    }
  }

  Future<void> deleteUnits(int itemId) async {
    try {
      final success = await deleteUnitsByItemIdUseCase(itemId);
      if (success) {
        await loadAllUnits();
      } else {
        emit(const UnitError('فشل حذف الوحدات'));
      }
    } catch (e) {
      emit(UnitError(e.toString()));
    }
  }
}
