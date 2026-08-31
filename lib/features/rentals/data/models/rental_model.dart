import '../../../../core/database/database_constants.dart';

import '../../domain/entities/rental_entity.dart';

/// SQLite persistence model for rental lifecycle entries.
class RentalModel {
  const RentalModel({
    this.id,
    required this.bikeId,
    required this.customerName,
    required this.startTime,
    this.endTime,
    required this.durationMinutes,
    required this.pricePerUnit,
    required this.totalAmount,
    required this.status,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final int bikeId;
  final String customerName;
  final DateTime startTime;
  final DateTime? endTime;
  final int durationMinutes;
  final double pricePerUnit;
  final double totalAmount;
  final String status;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory RentalModel.fromEntity(RentalEntity entity) {
    return RentalModel(
      id: entity.id,
      bikeId: entity.bikeId,
      customerName: entity.customerName,
      startTime: entity.startTime,
      endTime: entity.endTime,
      durationMinutes: entity.durationMinutes,
      pricePerUnit: entity.pricePerUnit,
      totalAmount: entity.totalAmount,
      status: entity.status,
      notes: entity.notes,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory RentalModel.fromMap(Map<String, dynamic> map) {
    return RentalModel(
      id: map[DatabaseConstants.idColumn] as int?,
      bikeId: map[DatabaseConstants.bikeForeignKeyColumn] as int,
      customerName: map[DatabaseConstants.customerNameColumn] as String,
      startTime: DateTime.parse(
        map[DatabaseConstants.startTimeColumn] as String,
      ),
      endTime: map[DatabaseConstants.endTimeColumn] == null
          ? null
          : DateTime.parse(map[DatabaseConstants.endTimeColumn] as String),
      durationMinutes: map[DatabaseConstants.durationMinutesColumn] as int,
      pricePerUnit: map[DatabaseConstants.pricePerUnitColumn] as double,
      totalAmount: map[DatabaseConstants.totalAmountColumn] as double,
      status: map[DatabaseConstants.statusColumn] as String,
      notes: map[DatabaseConstants.notesColumn] as String?,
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
      DatabaseConstants.bikeForeignKeyColumn: bikeId,
      DatabaseConstants.customerNameColumn: customerName,
      DatabaseConstants.startTimeColumn: startTime.toUtc().toIso8601String(),
      DatabaseConstants.endTimeColumn: endTime?.toUtc().toIso8601String(),
      DatabaseConstants.durationMinutesColumn: durationMinutes,
      DatabaseConstants.pricePerUnitColumn: pricePerUnit,
      DatabaseConstants.totalAmountColumn: totalAmount,
      DatabaseConstants.statusColumn: status,
      DatabaseConstants.notesColumn: notes,
      DatabaseConstants.createdAtColumn: createdAt.toUtc().toIso8601String(),
      DatabaseConstants.updatedAtColumn: updatedAt.toUtc().toIso8601String(),
    };
  }

  RentalEntity toEntity() {
    return RentalEntity(
      id: id,
      bikeId: bikeId,
      customerName: customerName,
      startTime: startTime,
      endTime: endTime,
      durationMinutes: durationMinutes,
      pricePerUnit: pricePerUnit,
      totalAmount: totalAmount,
      status: status,
      notes: notes,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
