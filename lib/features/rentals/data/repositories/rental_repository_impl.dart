import 'package:sqflite/sqflite.dart' as sqflite;

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_constants.dart';
import '../../../../core/errors/database_exception.dart' as local_db;
import '../../domain/entities/rental_entity.dart';
import '../../domain/repositories/rental_repository.dart';
import '../models/rental_model.dart';

/// SQLite-backed implementation of the rental repository.
class RentalRepositoryImpl implements RentalRepository {
  RentalRepositoryImpl({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  @override
  Future<List<RentalEntity>> getAllRentals() async {
    try {
      final db = await _database.database;
      final result = await db.query(DatabaseConstants.rentalsTable);
      return result.map((row) => RentalModel.fromMap(row).toEntity()).toList();
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to retrieve rentals.',
        cause: error,
      );
    }
  }

  @override
  Future<List<RentalEntity>> getActiveRentals() async {
    try {
      final db = await _database.database;
      final result = await db.query(
        DatabaseConstants.rentalsTable,
        where: '${DatabaseConstants.statusColumn} = ?',
        whereArgs: ['ACTIVE'],
      );
      return result.map((row) => RentalModel.fromMap(row).toEntity()).toList();
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to retrieve active rentals.',
        cause: error,
      );
    }
  }

  @override
  Future<List<RentalEntity>> getCompletedRentals() async {
    return getCompletedRentalsInRange();
  }

  @override
  Future<List<RentalEntity>> getCompletedRentalsInRange({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final db = await _database.database;

      final whereClauses = <String>['${DatabaseConstants.statusColumn} = ?'];
      final whereArgs = <dynamic>['COMPLETED'];

      if (startDate != null) {
        final startUtc = DateTime(
          startDate.year,
          startDate.month,
          startDate.day,
        ).toUtc().toIso8601String();
        whereClauses.add('${DatabaseConstants.endTimeColumn} >= ?');
        whereArgs.add(startUtc);
      }

      if (endDate != null) {
        final endUtc = DateTime(
          endDate.year,
          endDate.month,
          endDate.day,
          23,
          59,
          59,
          999,
        ).toUtc().toIso8601String();
        whereClauses.add('${DatabaseConstants.endTimeColumn} <= ?');
        whereArgs.add(endUtc);
      }

      final result = await db.query(
        DatabaseConstants.rentalsTable,
        where: whereClauses.join(' AND '),
        whereArgs: whereArgs,
        orderBy: '${DatabaseConstants.endTimeColumn} DESC',
      );

      return result.map((row) => RentalModel.fromMap(row).toEntity()).toList();
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to retrieve completed rentals.',
        cause: error,
      );
    }
  }

  @override
  Future<RentalHistoryStats> getHistoryStats({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final rentals = await getCompletedRentalsInRange(
        startDate: startDate,
        endDate: endDate,
      );

      if (rentals.isEmpty) {
        return const RentalHistoryStats(
          completedRentals: 0,
          totalIncome: 0,
          averageDurationMinutes: 0,
        );
      }

      final totalIncome = rentals.fold<double>(
        0,
        (sum, r) => sum + r.totalAmount,
      );
      final totalMinutes = rentals.fold<int>(
        0,
        (sum, r) => sum + r.durationMinutes,
      );
      final averageMinutes = (totalMinutes / rentals.length).round();

      return RentalHistoryStats(
        completedRentals: rentals.length,
        totalIncome: totalIncome,
        averageDurationMinutes: averageMinutes,
      );
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to compute history statistics.',
        cause: error,
      );
    }
  }

  @override
  Future<RentalEntity?> getRentalById(int id) async {
    try {
      final db = await _database.database;
      final result = await db.query(
        DatabaseConstants.rentalsTable,
        where: '${DatabaseConstants.idColumn} = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (result.isEmpty) {
        return null;
      }

      return RentalModel.fromMap(result.first).toEntity();
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to retrieve rental by id.',
        cause: error,
      );
    }
  }

  @override
  Future<int> createRental(RentalEntity rental) async {
    try {
      final db = await _database.database;
      final model = RentalModel.fromEntity(rental);
      return db.insert(
        DatabaseConstants.rentalsTable,
        model.toMap(),
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to create rental.',
        cause: error,
      );
    }
  }

  @override
  Future<int> updateRental(RentalEntity rental) async {
    try {
      final db = await _database.database;
      final model = RentalModel.fromEntity(rental);
      return db.update(
        DatabaseConstants.rentalsTable,
        model.toMap(),
        where: '${DatabaseConstants.idColumn} = ?',
        whereArgs: [rental.id],
      );
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to update rental.',
        cause: error,
      );
    }
  }

  @override
  Future<void> deleteRental(int id) async {
    try {
      final db = await _database.database;
      await db.delete(
        DatabaseConstants.rentalsTable,
        where: '${DatabaseConstants.idColumn} = ?',
        whereArgs: [id],
      );
    } on local_db.DatabaseException catch (_) {
      rethrow;
    } on sqflite.DatabaseException catch (error) {
      throw local_db.DatabaseException(
        message: 'Failed to delete rental.',
        cause: error,
      );
    }
  }
}
