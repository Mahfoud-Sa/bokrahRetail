import 'package:bokrah_retailer/app/features/units/domain/entities/measurement_entity.dart';

class MeasurementModel extends MeasurementEntity {
  const MeasurementModel({super.id, required super.name, super.description});

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      if (description != null) 'description': description,
    };
  }

  factory MeasurementModel.fromMap(Map<String, dynamic> map) {
    return MeasurementModel(
      id: map['id'] is int ? map['id'] as int : int.tryParse('${map['id']}'),
      name: (map['name'] ?? '').toString(),
      description: map['description']?.toString(),
    );
  }

  factory MeasurementModel.fromEntity(MeasurementEntity entity) {
    return MeasurementModel(
      id: entity.id,
      name: entity.name,
      description: entity.description,
    );
  }
}
