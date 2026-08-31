import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../../core/models/backup/backup_info.dart';
import '../../../../core/models/backup/backup_result.dart';
import '../../../../core/services/backup_service.dart';
import '../../../../core/services/restore_service.dart';
import '../../../../core/services/storage_service.dart';

class BackupState {
  const BackupState({
    this.backupPath,
    this.backups = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
    this.successMessage,
  });

  final String? backupPath;
  final List<BackupInfo> backups;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final String? successMessage;

  BackupState copyWith({
    String? backupPath,
    List<BackupInfo>? backups,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    String? successMessage,
  }) {
    return BackupState(
      backupPath: backupPath ?? this.backupPath,
      backups: backups ?? this.backups,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }
}

class BackupController extends StateNotifier<BackupState> {
  BackupController({
    required this.backupService,
    required this.restoreService,
    required this.storageService,
  }) : super(const BackupState());

  final BackupService backupService;
  final RestoreService restoreService;
  final StorageService storageService;

  Future<void> loadBackupContext() async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      successMessage: null,
    );

    String? displayPath;
    List<BackupInfo> loadedBackups = const [];
    String? loadError;

    try {
      final hasRoot = await storageService.hasPersistedBackupRoot;
      if (hasRoot) {
        try {
          displayPath = await storageService.displayBackupFolderPath;
        } catch (_) {
          final raw = await storageService.persistedBackupRoot;
          displayPath = raw;
        }
      }
    } catch (_) {
      displayPath = null;
    }

    try {
      final hasRoot = await storageService.hasPersistedBackupRoot;
      if (hasRoot) {
        loadedBackups = await backupService.listBackupInfos();
      }
    } on StateError {
      loadedBackups = const [];
    } catch (_) {
      loadedBackups = const [];
    }

    final hasRoot = await storageService.hasPersistedBackupRoot;
    if (hasRoot && displayPath == null) {
      try {
        final raw = await storageService.persistedBackupRoot;
        if (raw != null && raw.trim().isNotEmpty) {
          displayPath = raw;
        } else {
          loadError = null;
        }
      } catch (_) {}
    }

    state = state.copyWith(
      backupPath: displayPath,
      backups: loadedBackups,
      isLoading: false,
      errorMessage: loadError,
    );
  }

  Future<void> createBackup() async {
    state = state.copyWith(
      isSaving: true,
      errorMessage: null,
      successMessage: null,
    );
    final result = await backupService.createBackup();
    if (result.success) {
      await loadBackupContext();
      state = state.copyWith(isSaving: false, successMessage: result.message);
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.message);
    }
  }

  Future<void> restoreBackup(String backupFilePath) async {
    state = state.copyWith(
      isSaving: true,
      errorMessage: null,
      successMessage: null,
    );

    String effectivePath = backupFilePath;

    if (backupFilePath.startsWith('content://')) {
      try {
        final fileName = await _extractBackupFileName(backupFilePath);
        effectivePath = await storageService.copyBackupToCache(
          backupFilePathOrUri: backupFilePath,
          fileName: fileName,
        );
      } catch (error) {
        state = state.copyWith(
          isSaving: false,
          errorMessage:
              'Unable to read the selected backup: ${error is StateError ? error.message : error.toString()}',
        );
        return;
      }
    }

    final result = await restoreService.restoreFromBackup(effectivePath);
    state = state.copyWith(
      isSaving: false,
      successMessage: result.success ? result.message : null,
      errorMessage: result.success ? null : result.message,
    );
  }

  Future<String> _extractBackupFileName(String backupFilePath) async {
    final base = p.basename(backupFilePath);
    if (base.endsWith('.db')) return base;

    final entries = await storageService.listBackupEntries();
    for (final entry in entries) {
      if (entry.path == backupFilePath) {
        return entry.name;
      }
    }
    return 'backup.db';
  }

  Future<void> chooseBackupFolder() async {
    final selected = await storageService.chooseBackupRoot();
    if (selected == null) {
      return;
    }
    await loadBackupContext();
    state = state.copyWith(successMessage: 'Backup folder updated.');
  }

  Future<void> openBackupFolder() async {
    try {
      final opened = await storageService.openBackupFolder();
      if (opened) {
        state = state.copyWith(
          errorMessage: null,
          successMessage: 'Backup folder opened.',
        );
      } else {
        final path = await storageService.displayBackupFolderPath;
        state = state.copyWith(
          errorMessage: null,
          successMessage:
              'Could not open the folder directly. Path copied to clipboard: ${path ?? ''}',
        );
      }
    } on StateError catch (error) {
      state = state.copyWith(
        errorMessage: error.message.toString(),
        successMessage: null,
      );
    } catch (_) {
      state = state.copyWith(
        errorMessage: 'Unable to open the backup folder right now.',
        successMessage: null,
      );
    }
  }

  Future<void> deleteBackup(String filePath) async {
    await backupService.deleteBackupFile(filePath);
    await loadBackupContext();
    state = state.copyWith(successMessage: 'Backup deleted.');
  }
}

final backupControllerProvider =
    StateNotifierProvider<BackupController, BackupState>((ref) {
      return BackupController(
        backupService: BackupService(),
        restoreService: RestoreService(),
        storageService: StorageService.instance,
      );
    });

final backupHistoryProvider = FutureProvider<List<BackupInfo>>((ref) async {
  final service = BackupService();
  return await service.listBackupInfos();
});

Future<BackupResult> createLocalBackup() async {
  return BackupService().createBackup();
}
