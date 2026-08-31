import 'dart:io';

import 'package:sqflite/sqflite.dart' as sqflite;

/// Validates a chosen backup file before restore begins.
class BackupValidationService {
  BackupValidationService._();

  static final BackupValidationService instance = BackupValidationService._();

  Future<String?> validateBackupFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return 'Backup file was not found.';
    }

    if (!filePath.toLowerCase().endsWith('.db')) {
      return 'Backup files must use the .db extension.';
    }

    if (!await file.length().then((value) => value > 0)) {
      return 'The backup file is empty or unreadable.';
    }

    try {
      final db = await sqflite.openDatabase(filePath, readOnly: true);

      final tableNames = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
      );

      final names = tableNames.map((row) => row['name'] as String).toList();
      final expected = <String>{'settings', 'bikes', 'rentals'};
      final valid = expected.every(names.contains);

      await db.close();

      if (!valid) {
        return 'The selected backup does not match the Bike Rental Manager schema.';
      }

      return null;
    } on sqflite.DatabaseException catch (_) {
      return 'The selected backup file is not a valid SQLite database.';
    } on FileSystemException {
      return 'The backup file cannot be read on this device.';
    }
  }
}
