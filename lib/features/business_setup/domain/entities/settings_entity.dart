import 'package:equatable/equatable.dart';

/// Immutable business settings entity used by the domain layer.
class SettingsEntity extends Equatable {
  const SettingsEntity({
    this.id,
    required this.businessName,
    required this.currency,
    required this.rentalUnit,
    required this.defaultPrice,
    this.phoneNumber,
    this.address,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String businessName;
  final String currency;
  final String rentalUnit;
  final double defaultPrice;
  final String? phoneNumber;
  final String? address;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    id,
    businessName,
    currency,
    rentalUnit,
    defaultPrice,
    phoneNumber,
    address,
    createdAt,
    updatedAt,
  ];
}
