import '../../../../core/database/database_constants.dart';

import '../../domain/entities/settings_entity.dart';

/// SQLite persistence model for application settings.
class SettingsModel {
  const SettingsModel({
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

  factory SettingsModel.fromEntity(SettingsEntity entity) {
    return SettingsModel(
      id: entity.id,
      businessName: entity.businessName,
      currency: entity.currency,
      rentalUnit: entity.rentalUnit,
      defaultPrice: entity.defaultPrice,
      phoneNumber: entity.phoneNumber,
      address: entity.address,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory SettingsModel.fromMap(Map<String, dynamic> map) {
    return SettingsModel(
      id: map[DatabaseConstants.idColumn] as int?,
      businessName: map[DatabaseConstants.businessNameColumn] as String,
      currency: map[DatabaseConstants.currencyColumn] as String,
      rentalUnit: map[DatabaseConstants.rentalUnitColumn] as String,
      defaultPrice: map[DatabaseConstants.defaultPriceColumn] as double,
      phoneNumber: map[DatabaseConstants.phoneNumberColumn] as String?,
      address: map[DatabaseConstants.addressColumn] as String?,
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
      DatabaseConstants.businessNameColumn: businessName,
      DatabaseConstants.currencyColumn: currency,
      DatabaseConstants.rentalUnitColumn: rentalUnit,
      DatabaseConstants.defaultPriceColumn: defaultPrice,
      DatabaseConstants.phoneNumberColumn: phoneNumber,
      DatabaseConstants.addressColumn: address,
      DatabaseConstants.createdAtColumn: createdAt.toUtc().toIso8601String(),
      DatabaseConstants.updatedAtColumn: updatedAt.toUtc().toIso8601String(),
    };
  }

  SettingsEntity toEntity() {
    return SettingsEntity(
      id: id,
      businessName: businessName,
      currency: currency,
      rentalUnit: rentalUnit,
      defaultPrice: defaultPrice,
      phoneNumber: phoneNumber,
      address: address,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
