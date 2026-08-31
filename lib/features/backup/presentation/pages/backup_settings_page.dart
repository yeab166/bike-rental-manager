import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/navigation_app_bar.dart';

import '../providers/backup_providers.dart';

class BackupSettingsPage extends ConsumerStatefulWidget {
  const BackupSettingsPage({super.key});

  @override
  ConsumerState<BackupSettingsPage> createState() => _BackupSettingsPageState();
}

class _BackupSettingsPageState extends ConsumerState<BackupSettingsPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(backupControllerProvider.notifier).loadBackupContext(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(backupControllerProvider);

    return Scaffold(
      appBar: navigationAppBar(context, title: const Text('Backup & Restore')),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(backupControllerProvider.notifier).loadBackupContext(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Current Backup Folder',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        state.backupPath ?? 'No backup folder selected yet.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: state.isSaving
                    ? null
                    : () => ref
                          .read(backupControllerProvider.notifier)
                          .createBackup(),
                icon: const Icon(Icons.backup_outlined),
                label: const Text('Backup Database'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => ref
                    .read(backupControllerProvider.notifier)
                    .chooseBackupFolder(),
                icon: const Icon(Icons.folder_open_outlined),
                label: const Text('Choose Folder'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => context.push('/backup/history'),
                icon: const Icon(Icons.history_rounded),
                label: const Text('Backup History'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => context.push('/backup/restore'),
                icon: const Icon(Icons.restore_rounded),
                label: const Text('Restore Database'),
              ),
              if (state.errorMessage != null) ...[
                const SizedBox(height: 16),
                Text(
                  state.errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (state.successMessage != null) ...[
                const SizedBox(height: 16),
                Text(
                  state.successMessage!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
