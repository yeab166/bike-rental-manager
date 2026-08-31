import 'package:sqflite/sqflite.dart' as sqflite;

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_constants.dart';
import '../../../../core/errors/database_exception.dart' as local_db;
import '../../domain/entities/bike_entity.dart';
import '../../domain/repositories/bike_repository.dart';
import '../models/bike_model.dart';

/// SQLite-backed implementation of the bike repository.
class BikeRepositoryImpl implements BikeRepository {
  BikeRepositoryImpl({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  @override
  Future<List<BikeEntity>> getAllBikes() async {
    try {
      final db = await _database.database;
      final result = await db.query(DatabaseConstants.bikesTable);
      return result.map((row) => BikeModel.fromMap(row).toEntity()).toList();
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to retrieve bikes.',
        cause: error,
      );
    }
  }

  @override
  Future<BikeEntity?> getBikeById(int id) async {
    try {
      final db = await _database.database;
      final result = await db.query(
        DatabaseConstants.bikesTable,
        where: '${DatabaseConstants.idColumn} = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (result.isEmpty) {
        return null;
      }

      return BikeModel.fromMap(result.first).toEntity();
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to retrieve bike by id.',
        cause: error,
      );
    }
  }

  @override
  Future<BikeEntity?> getBikeByBikeId(String bikeId) async {
    try {
      final db = await _database.database;
      final result = await db.query(
        DatabaseConstants.bikesTable,
        where: '${DatabaseConstants.bikeIdColumn} = ?',
        whereArgs: [bikeId],
        limit: 1,
      );

      if (result.isEmpty) {
        return null;
      }

      return BikeModel.fromMap(result.first).toEntity();
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to retrieve bike by bikeId.',
        cause: error,
      );
    }
  }

  @override
  Future<int> createBike(BikeEntity bike) async {
    try {
      final db = await _database.database;
      final model = BikeModel.fromEntity(bike);
      return db.insert(
        DatabaseConstants.bikesTable,
        model.toMap(),
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to create bike.',
        cause: error,
      );
    }
  }

  @override
  Future<int> updateBike(BikeEntity bike) async {
    try {
      final db = await _database.database;
      final model = BikeModel.fromEntity(bike);
      return db.update(
        DatabaseConstants.bikesTable,
        model.toMap(),
        where: '${DatabaseConstants.idColumn} = ?',
        whereArgs: [bike.id],
      );
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to update bike.',
        cause: error,
      );
    }
  }

  @override
  Future<void> deleteBike(int id) async {
    try {
      final db = await _database.database;
      await db.delete(
        DatabaseConstants.bikesTable,
        where: '${DatabaseConstants.idColumn} = ?',
        whereArgs: [id],
      );
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to delete bike.',
        cause: error,
      );
    }
  }
}
