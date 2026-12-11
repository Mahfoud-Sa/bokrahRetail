import 'package:equatable/equatable.dart';

/// Represents a physical or commercial measurement dimension (e.g. Weight, Volume, Count, Length).
///
/// Users can define custom measurements and attach one or more [UnitEntity] definitions
/// under each measurement, with conversion factors relative to that measurement's base unit.
class MeasurementEntity extends Equatable {
  final int? id;
  final String name;
  final String? description;

  const MeasurementEntity({this.id, required this.name, this.description});

  MeasurementEntity copyWith({
    int? id,
    String? name,
    String? description,
    bool clearDescription = false,
  }) {
    return MeasurementEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      description: clearDescription ? null : (description ?? this.description),
    );
  }

  @override
  List<Object?> get props => [id, name, description];
}
