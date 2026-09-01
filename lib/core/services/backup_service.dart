import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../features/business_setup/data/repositories/settings_repository_impl.dart';
import '../models/backup/backup_info.dart';
import '../models/backup/backup_result.dart';
import 'database_file_service.dart';
import 'storage_service.dart' show BackupEntry, StorageService;

class BackupService {
  BackupService({
    DatabaseFileService? databaseFileService,
    StorageService? storageService,
    SettingsRepositoryImpl? settingsRepository,
  }) : _databaseFileService =
           databaseFileService ?? DatabaseFileService.instance,
       _storageService = storageService ?? StorageService.instance,
       _settingsRepository = settingsRepository ?? SettingsRepositoryImpl();

  final DatabaseFileService _databaseFileService;
  final StorageService _storageService;
  final SettingsRepositoryImpl _settingsRepository;

  static String formatBackupFilename(DateTime timestamp) {
    final year = timestamp.year.toString().padLeft(4, '0');
    final month = timestamp.month.toString().padLeft(2, '0');
    final day = timestamp.day.toString().padLeft(2, '0');
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    final second = timestamp.second.toString().padLeft(2, '0');
    return 'bike_rental_backup_$year-$month-$day-$hour$minute$second.db';
  }

  Future<BackupResult> createBackup() async {
    try {
      final databaseFile = await _databaseFileService.databaseFile;
      if (!await databaseFile.exists()) {
        return BackupResult.failure(
          message: 'Database file was not found on this device.',
        );
      }

      final backupRoot = await _storageService.persistedBackupRoot;
      if (backupRoot == null || backupRoot.trim().isEmpty) {
        return BackupResult.failure(
          message: 'No backup location has been selected yet.',
        );
      }

      final timestamp = DateTime.now();
      final backupFileName = formatBackupFilename(timestamp);

      final resolvedBackupPath = await _storageService.copyDatabaseFileToBackup(
        sourceFilePath: databaseFile.path,
        fileName: backupFileName,
      );

      final settings = await _settingsRepository.getSettings();
      final sizeInfo = await _probeBackupSize(resolvedBackupPath);

      final metadata = {
        'businessName': settings?.businessName ?? 'Bike Rental Manager',
        'backupDate': DateTime.now().toUtc().toIso8601String(),
        'appVersion': '1.0.0+1',
        'databaseVersion': 1,
        'fileSize': sizeInfo,
        'backupFormatVersion': 1,
      };

      await _storageService.writeMetadataFile(
        backupFileName: backupFileName,
        jsonContent: jsonEncode(metadata),
      );

      await _cleanupOldBackups();

      return BackupResult.success(
        message: 'Backup created successfully.',
        filePath: resolvedBackupPath,
      );
    } on FileSystemException catch (error) {
      return BackupResult.failure(
        message: 'Unable to write backup file: ${error.message}',
      );
    } on IOException catch (error) {
      final text = error.toString();
      final prefix = 'IOException: ';
      final clean = text.startsWith(prefix)
          ? text.substring(prefix.length)
          : text;
      return BackupResult.failure(
        message: 'Unable to write backup file: $clean',
      );
    } on StateError catch (error) {
      return BackupResult.failure(message: error.message);
    } catch (_) {
      return BackupResult.failure(
        message: 'Unable to create backup right now. Please try again.',
      );
    }
  }

  Future<int> _probeBackupSize(String resolvedBackupPath) async {
    try {
      if (resolvedBackupPath.startsWith('content://')) {
        final entries = await _storageService.listBackupEntries();
        final match = entries.firstWhere(
          (entry) => entry.path == resolvedBackupPath,
          orElse: () => entries.firstWhere(
            (entry) => entry.size > 0,
            orElse: () => entries.first,
          ),
        );
        return match.size;
      }
      final file = File(resolvedBackupPath);
      if (await file.exists()) return await file.length();
      return 0;
    } catch (_) {
      return 0;
    }
  }

  Future<List<BackupInfo>> listBackupInfos() async {
    final entries = await _storageService.listBackupEntries();
    final result = <BackupInfo>[];
    for (final entry in entries) {
      final info = _entryToInfo(entry);
      if (info != null) result.add(info);
    }
    result.sort((a, b) => b.backupDate.compareTo(a.backupDate));
    return result;
  }

  Future<List<FileSystemEntity>> listBackupFiles() async {
    final entries = await _storageService.listBackupEntries();
    final list = <FileSystemEntity>[];
    for (final entry in entries) {
      if (entry.path.startsWith('content://')) {
        list.add(
          _VirtualBackupFile(
            path: entry.path,
            name: entry.name,
            sizeBytes: entry.size,
            lastModified: entry.lastModified,
          ),
        );
      } else {
        final file = File(entry.path);
        if (await file.exists()) list.add(file);
      }
    }
    list.sort((left, right) => right.uri.path.compareTo(left.uri.path));
    return list;
  }

  Future<void> deleteBackupFile(String filePath) async {
    String? fileName;
    if (filePath.startsWith('content://')) {
      final entries = await _storageService.listBackupEntries();
      for (final entry in entries) {
        if (entry.path == filePath) {
          fileName = entry.name;
          break;
        }
      }
    }
    fileName ??= p.basename(filePath);
    await _storageService.deleteBackupFile(filePath, fileName);
  }

  BackupInfo? _entryToInfo(dynamic entry) {
    final name = entry.name;
    final path = entry.path;
    final sizeBytes = entry.size;
    final lastModifiedMs = entry.lastModified;

    final timestampMatch = RegExp(
      r'^bike_rental_backup_(\d{4})-(\d{2})-(\d{2})-(\d{6})\.db$',
    ).firstMatch(name);

    DateTime date;
    try {
      if (timestampMatch != null) {
        final timePart = timestampMatch.group(4)!;
        date = DateTime(
          int.parse(timestampMatch.group(1)!),
          int.parse(timestampMatch.group(2)!),
          int.parse(timestampMatch.group(3)!),
          int.parse(timePart.substring(0, 2)),
          int.parse(timePart.substring(2, 4)),
          int.parse(timePart.substring(4, 6)),
        );
      } else if (lastModifiedMs > 0) {
        date = DateTime.fromMillisecondsSinceEpoch(lastModifiedMs);
      } else {
        date = DateTime.now();
      }
    } on FormatException {
      date = lastModifiedMs > 0
          ? DateTime.fromMillisecondsSinceEpoch(lastModifiedMs)
          : DateTime.now();
    }

    return BackupInfo(
      filePath: path,
      fileName: name,
      backupDate: date,
      fileSizeBytes: sizeBytes,
    );
  }

  Future<void> _cleanupOldBackups() async {
    final entries = await _storageService.listBackupEntries();
    final sorted = List<BackupEntry>.from(entries)
      ..sort((left, right) => left.lastModified.compareTo(right.lastModified));

    if (sorted.length <= 20) return;

    final toDelete = sorted.take(sorted.length - 20);
    for (final entry in toDelete) {
      await _storageService.deleteBackupFile(entry.path, entry.name);
    }
  }
}

class _VirtualBackupFile extends FileSystemEntity {
  _VirtualBackupFile({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.lastModified,
  });

  final String name;
  final int sizeBytes;
  final int lastModified;

  @override
  final String path;

  @override
  FileSystemEntity get absolute => this;

  @override
  Future<bool> exists() async => true;

  @override
  bool existsSync() => true;

  @override
  String toString() => path;

  @override
  Uri get uri => Uri(path: path);

  @override
  Directory get parent => Directory('');

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) async => this;

  @override
  void deleteSync({bool recursive = false}) {}

  @override
  Future<FileSystemEntity> rename(String newPath) async => this;

  @override
  FileSystemEntity renameSync(String newPath) => this;

  @override
  Future<String> resolveSymbolicLinks() async => path;

  @override
  String resolveSymbolicLinksSync() => path;

  @override
  Future<FileStat> stat() async => FileStat.stat(path);

  @override
  FileStat statSync() => FileStat.statSync(path);

  @override
  Stream<FileSystemEvent> watch({
    int events = FileSystemEvent.all,
    bool recursive = false,
  }) => const Stream<FileSystemEvent>.empty();
}
