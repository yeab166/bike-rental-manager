import 'package:flutter/material.dart';

import '../../../../core/widgets/navigation_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/backup_providers.dart';

class BackupLocationPage extends ConsumerStatefulWidget {
  const BackupLocationPage({super.key});

  @override
  ConsumerState<BackupLocationPage> createState() => _BackupLocationPageState();
}

class _BackupLocationPageState extends ConsumerState<BackupLocationPage> {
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

    ref.listen<BackupState>(backupControllerProvider, (previous, next) {
      final messenger = ScaffoldMessenger.of(context);
      if (next.successMessage != null &&
          next.successMessage != previous?.successMessage) {
        messenger.showSnackBar(SnackBar(content: Text(next.successMessage!)));
      }
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        messenger.showSnackBar(SnackBar(content: Text(next.errorMessage!)));
      }
    });

    return Scaffold(
      appBar: navigationAppBar(context, title: const Text('Backup Location')),
      body: Padding(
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
                      state.backupPath ??
                          'No folder selected yet. Use Choose Folder to set it.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => ref
                  .read(backupControllerProvider.notifier)
                  .chooseBackupFolder(),
              icon: const Icon(Icons.folder_open_outlined),
              label: const Text('Choose Folder'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => ref
                  .read(backupControllerProvider.notifier)
                  .openBackupFolder(),
              icon: const Icon(Icons.folder_copy_outlined),
              label: const Text('Open Folder'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => ref
                  .read(backupControllerProvider.notifier)
                  .loadBackupContext(),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }
}
