import 'package:sqflite/sqflite.dart';

import 'database_constants.dart';

/// Defines the database bootstrap and migration operations.
class DatabaseMigrations {
  const DatabaseMigrations._();

  /// Creates the initial schema for the three-table offline-first model.
  static Future<void> createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DatabaseConstants.settingsTable} (
        ${DatabaseConstants.idColumn} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseConstants.businessNameColumn} TEXT NOT NULL,
        ${DatabaseConstants.currencyColumn} TEXT NOT NULL,
        ${DatabaseConstants.rentalUnitColumn} TEXT NOT NULL CHECK (
          ${DatabaseConstants.rentalUnitColumn} IN ('Minute', 'Hour', 'Day')
        ),
        ${DatabaseConstants.defaultPriceColumn} REAL NOT NULL CHECK (
          ${DatabaseConstants.defaultPriceColumn} > 0
        ),
        ${DatabaseConstants.phoneNumberColumn} TEXT,
        ${DatabaseConstants.addressColumn} TEXT,
        ${DatabaseConstants.createdAtColumn} TEXT NOT NULL,
        ${DatabaseConstants.updatedAtColumn} TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DatabaseConstants.bikesTable} (
        ${DatabaseConstants.idColumn} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseConstants.bikeIdColumn} TEXT NOT NULL UNIQUE,
        ${DatabaseConstants.availabilityStatusColumn} TEXT NOT NULL CHECK (
          ${DatabaseConstants.availabilityStatusColumn} IN ('AVAILABLE', 'RENTED', 'MAINTENANCE')
        ),
        ${DatabaseConstants.noteColumn} TEXT,
        ${DatabaseConstants.createdAtColumn} TEXT NOT NULL,
        ${DatabaseConstants.updatedAtColumn} TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DatabaseConstants.rentalsTable} (
        ${DatabaseConstants.idColumn} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseConstants.bikeForeignKeyColumn} INTEGER NOT NULL,
        ${DatabaseConstants.customerNameColumn} TEXT NOT NULL,
        ${DatabaseConstants.startTimeColumn} TEXT NOT NULL,
        ${DatabaseConstants.endTimeColumn} TEXT,
        ${DatabaseConstants.durationMinutesColumn} INTEGER NOT NULL DEFAULT 0,
        ${DatabaseConstants.pricePerUnitColumn} REAL NOT NULL CHECK (
          ${DatabaseConstants.pricePerUnitColumn} > 0
        ),
        ${DatabaseConstants.totalAmountColumn} REAL NOT NULL CHECK (
          ${DatabaseConstants.totalAmountColumn} >= 0
        ),
        ${DatabaseConstants.statusColumn} TEXT NOT NULL CHECK (
          ${DatabaseConstants.statusColumn} IN ('ACTIVE', 'COMPLETED')
        ),
        ${DatabaseConstants.notesColumn} TEXT,
        ${DatabaseConstants.createdAtColumn} TEXT NOT NULL,
        ${DatabaseConstants.updatedAtColumn} TEXT NOT NULL,
        FOREIGN KEY (${DatabaseConstants.bikeForeignKeyColumn}) REFERENCES ${DatabaseConstants.bikesTable}(${DatabaseConstants.idColumn})
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_${DatabaseConstants.rentalsTable}_${DatabaseConstants.bikeForeignKeyColumn}
      ON ${DatabaseConstants.rentalsTable}(${DatabaseConstants.bikeForeignKeyColumn})
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_${DatabaseConstants.rentalsTable}_${DatabaseConstants.statusColumn}
      ON ${DatabaseConstants.rentalsTable}(${DatabaseConstants.statusColumn})
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_${DatabaseConstants.rentalsTable}_${DatabaseConstants.startTimeColumn}
      ON ${DatabaseConstants.rentalsTable}(${DatabaseConstants.startTimeColumn})
    ''');
  }

  /// Executes the migration for the provided database version.
  static Future<void> runMigration(Database db, int version) async {
    switch (version) {
      case 2:
        // Future migration placeholder for QR code and customer history
        break;
      case 3:
        // Future migration placeholder for employees, branches, and sync
        break;
      default:
        break;
    }
  }
}
