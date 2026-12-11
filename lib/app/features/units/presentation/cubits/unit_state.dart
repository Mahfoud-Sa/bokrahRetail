import 'package:bokrah_retailer/app/features/units/domain/entities/measurement_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:equatable/equatable.dart';

abstract class UnitState extends Equatable {
  const UnitState();

  @override
  List<Object?> get props => [];
}

class UnitInitial extends UnitState {}

class UnitLoading extends UnitState {}

class UnitLoaded extends UnitState {
  final List<UnitEntity> units;
  final List<MeasurementEntity> measurements;

  const UnitLoaded(this.units, {this.measurements = const []});

  List<UnitEntity> get systemUnits =>
      units.where((u) => u.isSystemUnit).toList();

  Map<int, MeasurementEntity> get measurementById => {
    for (final m in measurements)
      if (m.id != null) m.id!: m,
  };

  @override
  List<Object?> get props => [units, measurements];
}

class UnitError extends UnitState {
  final String message;
  const UnitError(this.message);

  @override
  List<Object?> get props => [message];
}
