import '../../../../core/database/database_constants.dart';

import '../../domain/entities/bike_entity.dart';

/// SQLite persistence model for bike inventory records.
class BikeModel {
  const BikeModel({
    this.id,
    required this.bikeId,
    required this.availabilityStatus,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String bikeId;
  final String availabilityStatus;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory BikeModel.fromEntity(BikeEntity entity) {
    return BikeModel(
      id: entity.id,
      bikeId: entity.bikeId,
      availabilityStatus: entity.availabilityStatus,
      note: entity.note,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory BikeModel.fromMap(Map<String, dynamic> map) {
    return BikeModel(
      id: map[DatabaseConstants.idColumn] as int?,
      bikeId: map[DatabaseConstants.bikeIdColumn] as String,
      availabilityStatus:
          map[DatabaseConstants.availabilityStatusColumn] as String,
      note: map[DatabaseConstants.noteColumn] as String?,
      createdAt: DateTime.parse(
        map[DatabaseConstants.createdAtColumn] as String,
      ),
      updatedAt: DateTime.parse(
        map[DatabaseConstants.updatedAtColumn] as String,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      DatabaseConstants.bikeIdColumn: bikeId,
      DatabaseConstants.availabilityStatusColumn: availabilityStatus,
      DatabaseConstants.noteColumn: note,
      DatabaseConstants.createdAtColumn: createdAt.toUtc().toIso8601String(),
      DatabaseConstants.updatedAtColumn: updatedAt.toUtc().toIso8601String(),
    };
  }

  BikeEntity toEntity() {
    return BikeEntity(
      id: id,
      bikeId: bikeId,
      availabilityStatus: availabilityStatus,
      note: note,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
