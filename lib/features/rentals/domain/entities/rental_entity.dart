import 'package:equatable/equatable.dart';

/// Immutable rental lifecycle entity used by the domain layer.
class RentalEntity extends Equatable {
  const RentalEntity({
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

  @override
  List<Object?> get props => [
    id,
    bikeId,
    customerName,
    startTime,
    endTime,
    durationMinutes,
    pricePerUnit,
    totalAmount,
    status,
    notes,
    createdAt,
    updatedAt,
  ];
}
