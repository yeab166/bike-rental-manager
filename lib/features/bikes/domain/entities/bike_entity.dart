import 'package:equatable/equatable.dart';

/// Immutable bike inventory entity used by the domain layer.
class BikeEntity extends Equatable {
  const BikeEntity({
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

  @override
  List<Object?> get props => [
    id,
    bikeId,
    availabilityStatus,
    note,
    createdAt,
    updatedAt,
  ];
}
