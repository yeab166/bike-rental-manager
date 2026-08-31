import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;

import 'database_constants.dart';
import 'database_migrations.dart';
import '../errors/database_exception.dart' as local_db;

/// Central SQLite database bootstrapper for the application.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static sqflite.Database? _database;

  /// Returns the singleton application database instance.
  Future<sqflite.Database> get database async {
    if (_database != null) {
      return _database!;
    }

    try {
      final databasesPath = await sqflite.getDatabasesPath();
      final path = p.join(databasesPath, DatabaseConstants.databaseName);

      _database = await sqflite.openDatabase(
        path,
        version: DatabaseConstants.databaseVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onDowngrade: _onDowngrade,
      );

      return _database!;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Unable to open database.',
        cause: error,
      );
    }
  }

  static Future<void> _onCreate(sqflite.Database db, int version) async {
    await DatabaseMigrations.createSchema(db);
  }

  static Future<void> _onUpgrade(
    sqflite.Database db,
    int oldVersion,
    int newVersion,
  ) async {
    for (var version = oldVersion + 1; version <= newVersion; version++) {
      await DatabaseMigrations.runMigration(db, version);
    }
  }

  static Future<void> _onDowngrade(
    sqflite.Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // The app currently keeps the database version simple and does not use
    // destructive downgrade logic during the milestone scope.
  }

  /// Closes the active database instance when it is no longer needed.
  Future<void> close() async {
    final database = _database;
    if (database != null) {
      await database.close();
      _database = null;
    }
  }
}
