import 'package:sqflite/sqflite.dart' as sqflite;

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_constants.dart';
import '../../../../core/errors/database_exception.dart' as local_db;
import '../../domain/entities/settings_entity.dart';
import '../../domain/repositories/settings_repository.dart';
import '../models/settings_model.dart';

/// SQLite-backed implementation of the settings repository.
class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  @override
  Future<SettingsEntity?> getSettings() async {
    try {
      final db = await _database.database;
      final result = await db.query(
        DatabaseConstants.settingsTable,
        orderBy: '${DatabaseConstants.idColumn} DESC',
        limit: 1,
      );

      if (result.isEmpty) {
        return null;
      }

      return SettingsModel.fromMap(result.first).toEntity();
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to fetch settings.',
        cause: error,
      );
    }
  }

  @override
  Future<int> saveSettings(SettingsEntity settings) async {
    try {
      final db = await _database.database;
      final model = SettingsModel.fromEntity(settings);
      final existing = await getSettings();

      if (existing == null) {
        return db.insert(
          DatabaseConstants.settingsTable,
          model.toMap(),
          conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
        );
      }

      return db.update(
        DatabaseConstants.settingsTable,
        model.toMap(),
        where: '${DatabaseConstants.idColumn} = ?',
        whereArgs: [existing.id],
      );
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to save settings.',
        cause: error,
      );
    }
  }

  @override
  Future<void> deleteSettings() async {
    try {
      final db = await _database.database;
      await db.delete(DatabaseConstants.settingsTable);
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to delete settings.',
        cause: error,
      );
    }
  }
}
