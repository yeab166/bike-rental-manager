import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';

class StorageService {
  StorageService._();

  static const String _persistedBackupRootKey = 'backup_location_root';
  static const String _backupFolderName = 'BikeRentalManager';
  static const String _backupSubFolderName = 'Backups';
  static const MethodChannel _folderChannel = MethodChannel(
    'com.bikerentalmanager/folder',
  );

  static final StorageService instance = StorageService._();

  static const List<String> backupSubfolders = [
    _backupFolderName,
    _backupSubFolderName,
  ];

  bool get _isAndroid => Platform.isAndroid;

  Future<String?> get persistedBackupRoot async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_persistedBackupRootKey);
  }

  Future<bool> get hasPersistedBackupRoot async {
    final root = await persistedBackupRoot;
    return root != null && root.trim().isNotEmpty;
  }

  Future<bool> get isBackupRootContentUri async {
    final root = await persistedBackupRoot;
    return root != null && root.startsWith('content://');
  }

  Future<String?> chooseBackupRoot() async {
    String? selected;

    if (_isAndroid) {
      try {
        final dynamic result = await _folderChannel.invokeMethod<String>(
          'pickPersistentDirectory',
        );
        if (result is String && result.trim().isNotEmpty) {
          selected = result;
        }
      } catch (_) {
        selected = null;
      }
    }

    if (selected == null) {
      final directoryPath = await FilePicker.platform.getDirectoryPath();
      if (directoryPath != null && directoryPath.trim().isNotEmpty) {
        selected = directoryPath;
      }
    }

    if (selected == null || selected.trim().isEmpty) {
      return null;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_persistedBackupRootKey, selected);
    return selected;
  }

  Future<void> setBackupRoot(String directoryPath) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_persistedBackupRootKey, directoryPath);
  }

  Future<void> clearBackupRoot() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_persistedBackupRootKey);
  }

  Future<String> _requirePersistedRoot() async {
    final root = await persistedBackupRoot;
    if (root == null || root.trim().isEmpty) {
      throw StateError('No backup location has been selected yet.');
    }
    return root;
  }

  Future<String> backupFolderPath() async {
    final root = await _requirePersistedRoot();
    if (root.startsWith('content://') && _isAndroid) {
      final dynamic resolved = await _folderChannel.invokeMethod<String>(
        'ensureBackupFolder',
        {'root': root, 'folderNames': backupSubfolders},
      );
      if (resolved is String) return resolved;
      throw StateError('Unable to resolve backup folder.');
    }

    final backupPath = p.joinAll([root, ...backupSubfolders]);
    final directory = Directory(backupPath);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return backupPath;
  }

  Future<void> ensureBackupFolderStructure() async {
    await backupFolderPath();
  }

  Future<String?> get displayBackupFolderPath async {
    try {
      final root = await persistedBackupRoot;
      if (root == null || root.trim().isEmpty) return null;

      if (_isAndroid) {
        try {
          final dynamic result = await _folderChannel.invokeMethod<String>(
            'getDisplayPath',
            {'root': root, 'folderNames': backupSubfolders},
          );
          if (result is String) return result;
        } catch (_) {}
      }

      if (root.startsWith('content://')) return root;
      return p.joinAll([root, ...backupSubfolders]);
    } on StateError {
      return null;
    } catch (_) {
      final root = await persistedBackupRoot;
      if (root == null) return null;
      if (root.startsWith('content://')) return root;
      return p.joinAll([root, ...backupSubfolders]);
    }
  }

  Future<String> copyDatabaseFileToBackup({
    required String sourceFilePath,
    required String fileName,
  }) async {
    final root = await _requirePersistedRoot();

    if (_isAndroid) {
      try {
        final dynamic result = await _folderChannel
            .invokeMethod<String>('copyFileToBackup', {
              'sourceFilePath': sourceFilePath,
              'root': root,
              'folderNames': backupSubfolders,
              'fileName': fileName,
            });
        if (result is String) return result;
        throw FileSystemException('Backup copy returned no destination.');
      } on PlatformException catch (error) {
        throw FileSystemException(error.message ?? 'Backup copy failed.');
      }
    }

    final folder = await backupFolderPath();
    final destination = File(p.join(folder, fileName));
    final source = File(sourceFilePath);
    await source.copy(destination.path);
    return destination.path;
  }

  Future<void> writeMetadataFile({
    required String backupFileName,
    required String jsonContent,
  }) async {
    final root = await _requirePersistedRoot();
    final metaFileName = backupFileName.replaceAll('.db', '_metadata.json');

    if (_isAndroid && root.startsWith('content://')) {
      final tempDir = await getTemporaryDirectory();
      final tempMeta = File(p.join(tempDir.path, metaFileName));
      await tempMeta.writeAsString(jsonContent);
      try {
        await _folderChannel.invokeMethod<String>('copyFileToBackup', {
          'sourceFilePath': tempMeta.path,
          'root': root,
          'folderNames': backupSubfolders,
          'fileName': metaFileName,
        });
      } on PlatformException catch (error) {
        throw FileSystemException(error.message ?? 'Metadata write failed.');
      } finally {
        try {
          if (await tempMeta.exists()) await tempMeta.delete();
        } catch (_) {}
      }
      return;
    }

    final folder = await backupFolderPath();
    final metaFile = File(p.join(folder, metaFileName));
    await metaFile.writeAsString(jsonContent);
  }

  Future<List<BackupEntry>> listBackupEntries() async {
    final root = await persistedBackupRoot;
    if (root == null || root.trim().isEmpty) return const [];

    if (_isAndroid) {
      try {
        final dynamic result = await _folderChannel.invokeMethod<List<dynamic>>(
          'listBackupFiles',
          {'root': root, 'folderNames': backupSubfolders},
        );
        if (result is List) {
          return result
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (map) => BackupEntry(
                  path: map['path'] as String? ?? '',
                  name: map['name'] as String? ?? '',
                  size: (map['size'] as num?)?.toInt() ?? 0,
                  lastModified: (map['lastModified'] as num?)?.toInt() ?? 0,
                ),
              )
              .toList();
        }
      } catch (_) {
        return const [];
      }
    }

    String folderPath;
    try {
      folderPath = await backupFolderPath();
    } on StateError {
      return const [];
    } catch (_) {
      return const [];
    }
    final directory = Directory(folderPath);
    if (!await directory.exists()) return const [];
    final entries = await directory.list().toList();
    final result = <BackupEntry>[];
    for (final item in entries) {
      if (item is! File) continue;
      final name = p.basename(item.path);
      if (!name.endsWith('.db')) continue;
      if (name.startsWith('auto_backup_before_restore_')) continue;
      final stat = await item.stat();
      result.add(
        BackupEntry(
          path: item.path,
          name: name,
          size: stat.size,
          lastModified: stat.modified.millisecondsSinceEpoch,
        ),
      );
    }
    return result;
  }

  Future<void> deleteBackupFile(String filePathOrUri, String fileName) async {
    final root = await persistedBackupRoot;
    if (root == null || root.trim().isEmpty) return;

    if (_isAndroid) {
      try {
        await _folderChannel.invokeMethod<void>('deleteBackupFile', {
          'root': root,
          'folderNames': backupSubfolders,
          'fileName': fileName,
        });
        return;
      } catch (_) {}
    }

    final file = File(filePathOrUri);
    if (await file.exists()) {
      try {
        await file.delete();
      } catch (_) {}
    }
    final metadataFile = File(
      filePathOrUri.replaceAll('.db', '_metadata.json'),
    );
    if (await metadataFile.exists()) {
      try {
        await metadataFile.delete();
      } catch (_) {}
    }
  }

  Future<String> copyBackupToCache({
    required String backupFilePathOrUri,
    required String fileName,
  }) async {
    final root = await persistedBackupRoot;
    final cacheDir = await getTemporaryDirectory();
    final restoreCache = Directory(p.join(cacheDir.path, 'restore_cache'));
    if (!await restoreCache.exists()) {
      await restoreCache.create(recursive: true);
    }

    if (_isAndroid &&
        root != null &&
        root.trim().isNotEmpty &&
        (root.startsWith('content://') ||
            backupFilePathOrUri.startsWith('content://'))) {
      final dynamic effectiveRoot = root.trim().isNotEmpty ? root : '';
      try {
        final dynamic resolved = await _folderChannel
            .invokeMethod<String>('copyBackupToCache', {
              'root': effectiveRoot is String ? effectiveRoot : '',
              'folderNames': backupSubfolders,
              'fileName': fileName,
              'cacheDir': restoreCache.path,
            });
        if (resolved is String && resolved.isNotEmpty) {
          return resolved;
        }
      } catch (_) {}
    }

    final src = File(backupFilePathOrUri);
    if (!await src.exists()) {
      throw StateError('Backup file was not found.');
    }
    final dest = File(p.join(restoreCache.path, fileName));
    await src.copy(dest.path);
    return dest.path;
  }

  Future<String> createEmergencyBackupFile({
    required String sourceFilePath,
    required String fileName,
  }) async {
    final root = await _requirePersistedRoot();

    if (_isAndroid && root.startsWith('content://')) {
      try {
        final dynamic result = await _folderChannel
            .invokeMethod<String>('copyFileToBackup', {
              'sourceFilePath': sourceFilePath,
              'root': root,
              'folderNames': backupSubfolders,
              'fileName': fileName,
            });
        if (result is String) return result;
        throw FileSystemException(
          'Emergency backup copy returned no destination.',
        );
      } on PlatformException catch (error) {
        throw FileSystemException(
          error.message ?? 'Emergency backup copy failed.',
        );
      }
    }

    final folder = await backupFolderPath();
    final destination = File(p.join(folder, fileName));
    final source = File(sourceFilePath);
    await source.copy(destination.path);
    return destination.path;
  }

  Future<bool> openBackupFolder() async {
    final root = await persistedBackupRoot;
    if (root == null || root.trim().isEmpty) {
      throw StateError('No backup location has been selected yet.');
    }

    final displayOrPath = await displayBackupFolderPath;
    final toOpen = displayOrPath ?? root;

    if (!_isAndroid) {
      if (root.startsWith('content://')) {
        throw StateError(
          'Backup folder is not directly accessible on this platform.',
        );
      }
      final folder = await backupFolderPath();
      final directory = Directory(folder);
      if (!await directory.exists()) {
        throw StateError('Backup folder does not exist yet.');
      }
      await Clipboard.setData(ClipboardData(text: folder));
      return false;
    }

    try {
      final dynamic opened = await _folderChannel.invokeMethod<bool>(
        'openFolder',
        {'path': toOpen},
      );
      if (opened == true) return true;
    } catch (_) {}

    final fallback = displayOrPath ?? root;
    await Clipboard.setData(ClipboardData(text: fallback));
    return false;
  }
}

class BackupEntry {
  const BackupEntry({
    required this.path,
    required this.name,
    required this.size,
    required this.lastModified,
  });

  final String path;
  final String name;
  final int size;
  final int lastModified;
}
