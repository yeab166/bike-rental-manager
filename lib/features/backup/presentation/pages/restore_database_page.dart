import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/navigation_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/backup_providers.dart';

class RestoreDatabasePage extends ConsumerStatefulWidget {
  const RestoreDatabasePage({super.key});

  @override
  ConsumerState<RestoreDatabasePage> createState() =>
      _RestoreDatabasePageState();
}

class _RestoreDatabasePageState extends ConsumerState<RestoreDatabasePage> {
  String? _selectedFilePath;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(backupControllerProvider);

    return Scaffold(
      appBar: navigationAppBar(context, title: const Text('Restore Database')),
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
                      'Choose Backup File',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _selectedFilePath ?? 'No file selected yet.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _pickBackupFile,
              icon: const Icon(Icons.file_open_outlined),
              label: const Text('Choose Backup File'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: (_selectedFilePath == null || state.isSaving)
                  ? null
                  : () => _confirmRestore(context),
              child: Text(state.isSaving ? 'Restoring...' : 'Restore'),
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
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pickBackupFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['db'],
      withData: false,
    );

    if (result == null || result.files.isEmpty) {
      return;
    }

    final selectedPath = result.files.single.path;
    if (selectedPath == null || selectedPath.trim().isEmpty) {
      return;
    }

    setState(() => _selectedFilePath = selectedPath);
  }

  Future<void> _confirmRestore(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Restore Database?'),
          content: const Text(
            'Current application data will be replaced. This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Restore'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || _selectedFilePath == null) {
      return;
    }

    await ref
        .read(backupControllerProvider.notifier)
        .restoreBackup(_selectedFilePath!);
  }
}
