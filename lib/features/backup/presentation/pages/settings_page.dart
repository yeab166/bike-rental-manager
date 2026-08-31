import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/navigation_app_bar.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: navigationAppBar(context, title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionHeader(title: 'Business'),
          _SettingsTile(
            title: 'Business Information',
            leading: Icons.storefront_outlined,
            onTap: () => context.push('/business-setup'),
          ),
          const SizedBox(height: 16),
          _SectionHeader(title: 'Data'),
          _SettingsTile(
            title: 'Backup Database',
            leading: Icons.backup_outlined,
            onTap: () => context.push('/backup'),
          ),
          _SettingsTile(
            title: 'Restore Database',
            leading: Icons.restore_rounded,
            onTap: () => context.push('/backup/restore'),
          ),
          _SettingsTile(
            title: 'Backup History',
            leading: Icons.history_rounded,
            onTap: () => context.push('/backup/history'),
          ),
          _SettingsTile(
            title: 'Backup Location',
            leading: Icons.folder_open_rounded,
            onTap: () => context.push('/backup/location'),
          ),
          _SettingsTile(
            title: 'Change Backup Folder',
            leading: Icons.drive_folder_upload_outlined,
            onTap: () => context.push('/backup/location'),
          ),
          _SettingsTile(
            title: 'Open Backup Folder',
            leading: Icons.folder_copy_outlined,
            onTap: () => context.push('/backup/location'),
          ),
          const SizedBox(height: 16),
          _SectionHeader(title: 'About'),
          _SettingsTile(
            title: 'App Version',
            leading: Icons.info_outline_rounded,
            onTap: () {},
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.title,
    required this.leading,
    required this.onTap,
  });

  final String title;
  final IconData leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(leading),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
