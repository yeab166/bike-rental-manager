import 'dart:io';

import 'package:path/path.dart' as p;

import '../database/app_database.dart';
import '../models/backup/backup_result.dart';
import 'backup_service.dart';
import 'backup_validation_service.dart';
import 'database_file_service.dart';
import 'storage_service.dart';

class RestoreService {
  RestoreService({
    DatabaseFileService? databaseFileService,
    StorageService? storageService,
    BackupValidationService? validationService,
  }) : _databaseFileService =
           databaseFileService ?? DatabaseFileService.instance,
       _storageService = storageService ?? StorageService.instance,
       _validationService =
           validationService ?? BackupValidationService.instance;

  final DatabaseFileService _databaseFileService;
  final StorageService _storageService;
  final BackupValidationService _validationService;

  Future<BackupResult> restoreFromBackup(String backupFilePath) async {
    String? emergencyBackupPath;

    try {
      final error = await _validationService.validateBackupFile(backupFilePath);
      if (error != null) {
        return BackupResult.failure(message: error);
      }

      final emergencyBackupResult = await _createEmergencyBackup();
      if (!emergencyBackupResult.success) {
        return BackupResult.failure(
          message:
              'Restore could not start because the emergency backup could not be created.',
        );
      }
      emergencyBackupPath = emergencyBackupResult.filePath;

      final sourceFile = File(backupFilePath);
      final destinationFile = await _databaseFileService.databaseFile;
      await destinationFile.parent.create(recursive: true);

      await AppDatabase.instance.close();
      await sourceFile.copy(destinationFile.path);
      return BackupResult.success(message: 'Database restored successfully.');
    } on FileSystemException catch (error) {
      final recovered = await _recoverFromEmergencyBackup(emergencyBackupPath);
      if (recovered) {
        return BackupResult.failure(
          message:
              'Restore failed and your previous database was recovered from the emergency backup.',
        );
      }
      return BackupResult.failure(
        message:
            'Restore failed because the file could not be written: ${error.message}',
      );
    } catch (_) {
      final recovered = await _recoverFromEmergencyBackup(emergencyBackupPath);
      if (recovered) {
        return BackupResult.failure(
          message:
              'Restore failed and your previous database was recovered from the emergency backup.',
        );
      }
      return BackupResult.failure(
        message: 'Restore failed. Please try again with a valid backup file.',
      );
    }
  }

  Future<bool> _recoverFromEmergencyBackup(String? emergencyBackupPath) async {
    if (emergencyBackupPath == null || emergencyBackupPath.trim().isEmpty) {
      return false;
    }

    String effectiveSource = emergencyBackupPath;
    File? temporaryFile;
    try {
      if (emergencyBackupPath.startsWith('content://')) {
        final fileName = p.basename(emergencyBackupPath);
        try {
          effectiveSource = await _storageService.copyBackupToCache(
            backupFilePathOrUri: emergencyBackupPath,
            fileName: fileName,
          );
          temporaryFile = File(effectiveSource);
        } catch (_) {
          return false;
        }
      }

      final emergencyFile = File(effectiveSource);
      if (!await emergencyFile.exists()) {
        return false;
      }

      final destinationFile = await _databaseFileService.databaseFile;
      await AppDatabase.instance.close();
      await emergencyFile.copy(destinationFile.path);
      return true;
    } catch (_) {
      return false;
    } finally {
      try {
        if (temporaryFile != null && await temporaryFile.exists()) {
          await temporaryFile.delete();
        }
      } catch (_) {}
    }
  }

  Future<BackupResult> _createEmergencyBackup() async {
    try {
      final hasRoot = await _storageService.hasPersistedBackupRoot;
      final databaseFile = await _databaseFileService.databaseFile;
      final timestamp = DateTime.now();
      final emergencyFileName =
          'auto_backup_before_restore_${BackupService.formatBackupFilename(timestamp)}';

      if (hasRoot) {
        try {
          final path = await _storageService.createEmergencyBackupFile(
            sourceFilePath: databaseFile.path,
            fileName: emergencyFileName,
          );
          return BackupResult.success(
            message: 'Emergency backup created.',
            filePath: path,
          );
        } catch (_) {
          // Fall through to temporary directory backup below.
        }
      }

      final tempDir = Directory.systemTemp;
      final emergencyDir = Directory(
        p.join(tempDir.path, 'BikeRentalEmergencyBackups'),
      );
      if (!await emergencyDir.exists()) {
        await emergencyDir.create(recursive: true);
      }
      final emergencyFile = File(p.join(emergencyDir.path, emergencyFileName));
      await databaseFile.copy(emergencyFile.path);
      return BackupResult.success(
        message: 'Emergency backup created.',
        filePath: emergencyFile.path,
      );
    } catch (_) {
      return BackupResult.failure(message: 'Emergency backup creation failed.');
    }
  }
}
