import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../../../core/services/storage_service.dart';
import '../../../../core/widgets/navigation_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/backup_providers.dart';

class BackupHistoryPage extends ConsumerWidget {
  const BackupHistoryPage({super.key});

  Future<String> _resolveShareablePath(String filePath, String fileName) async {
    if (!filePath.startsWith('content://')) {
      return filePath;
    }
    return StorageService.instance.copyBackupToCache(
      backupFilePathOrUri: filePath,
      fileName: fileName.isEmpty ? p.basename(filePath) : fileName,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final backupsAsync = ref.watch(backupHistoryProvider);

    return Scaffold(
      appBar: navigationAppBar(context, title: const Text('Backup History')),
      body: backupsAsync.when(
        data: (backups) {
          if (backups.isEmpty) {
            return const Center(
              child: Text('No backups have been created yet.'),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.refresh(backupHistoryProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: backups.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final backup = backups[index];
                final dateLabel = DateFormat(
                  'yyyy-MM-dd HH:mm',
                ).format(backup.backupDate);
                final sizeLabel =
                    '${(backup.fileSizeBytes / 1024).toStringAsFixed(1)} KB';

                return Card(
                  child: ListTile(
                    title: Text(backup.fileName),
                    subtitle: Text('$dateLabel • $sizeLabel'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) async {
                        if (value == 'restore') {
                          await ref
                              .read(backupControllerProvider.notifier)
                              .restoreBackup(backup.filePath);
                        } else if (value == 'share') {
                          try {
                            final shareable = await _resolveShareablePath(
                              backup.filePath,
                              backup.fileName,
                            );
                            await Share.shareXFiles([XFile(shareable)]);
                          } on PlatformException catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Unable to share backup: ${error.message}',
                                  ),
                                ),
                              );
                            }
                          } on StateError catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Unable to share backup: ${error.message}',
                                  ),
                                ),
                              );
                            }
                          }
                        } else if (value == 'delete') {
                          await ref
                              .read(backupControllerProvider.notifier)
                              .deleteBackup(backup.filePath);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'restore', child: Text('Restore')),
                        PopupMenuItem(value: 'share', child: Text('Share')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) =>
            Center(child: Text('Unable to load backups: $error')),
      ),
    );
  }
}
