/// Central database constants for the offline-first SQLite foundation.
class DatabaseConstants {
  const DatabaseConstants._();

  static const String databaseName = 'bike_rental_manager.db';
  static const int databaseVersion = 1;

  static const String settingsTable = 'settings';
  static const String bikesTable = 'bikes';
  static const String rentalsTable = 'rentals';

  static const String idColumn = 'id';
  static const String businessNameColumn = 'businessName';
  static const String currencyColumn = 'currency';
  static const String rentalUnitColumn = 'rentalUnit';
  static const String defaultPriceColumn = 'defaultPrice';
  static const String phoneNumberColumn = 'phoneNumber';
  static const String addressColumn = 'address';
  static const String createdAtColumn = 'createdAt';
  static const String updatedAtColumn = 'updatedAt';

  static const String bikeIdColumn = 'bikeId';
  static const String availabilityStatusColumn = 'availabilityStatus';
  static const String noteColumn = 'note';
  static const String notesColumn = 'notes';

  static const String customerNameColumn = 'customerName';
  static const String startTimeColumn = 'startTime';
  static const String endTimeColumn = 'endTime';
  static const String durationMinutesColumn = 'durationMinutes';
  static const String pricePerUnitColumn = 'pricePerUnit';
  static const String totalAmountColumn = 'totalAmount';
  static const String statusColumn = 'status';
  static const String bikeForeignKeyColumn = 'bikeId';
}
