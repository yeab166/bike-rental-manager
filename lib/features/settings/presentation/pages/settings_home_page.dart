import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/widgets/navigation_app_bar.dart';

import '../../../backup/presentation/providers/backup_providers.dart';
import '../../../business_setup/domain/entities/settings_entity.dart';
import '../providers/settings_providers.dart';
import '../providers/theme_mode_provider.dart';
import '../widgets/settings_section.dart';
import '../widgets/settings_tile.dart';
import '../widgets/theme_selector.dart';

class SettingsHomePage extends ConsumerWidget {
  const SettingsHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsForSettingsProvider);
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: navigationAppBar(
        context,
        title: const Text('Settings'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: settingsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => _SettingsErrorState(
            message: 'Unable to load your settings right now.',
          ),
          data: (settings) {
            if (settings == null) {
              return _SettingsEmptyState(
                onCreateSettings: () => context.push('/business-setup'),
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final useWideLayout = constraints.maxWidth >= 720;
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: useWideLayout ? 900 : double.infinity,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _BusinessPreviewCard(settings: settings),
                          const SizedBox(height: 16),
                          SettingsSection(
                            title: 'Business',
                            children: [
                              SettingsTile(
                                title: 'Business Name',
                                subtitle: settings.businessName,
                                leading: Icons.storefront_outlined,
                              ),
                              SettingsTile(
                                title: 'Currency',
                                subtitle: settings.currency,
                                leading: Icons.attach_money_rounded,
                              ),
                              SettingsTile(
                                title: 'Rental Unit',
                                subtitle: settings.rentalUnit,
                                leading: Icons.schedule_rounded,
                              ),
                              SettingsTile(
                                title: 'Price Per Minute',
                                subtitle:
                                    '${settings.defaultPrice.toStringAsFixed(2)} ${settings.currency}',
                                leading: Icons.price_change_rounded,
                              ),
                              FilledButton.icon(
                                onPressed: () =>
                                    context.push('/settings/business'),
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('Edit Business Information'),
                              ),
                            ],
                          ),
                          SettingsSection(
                            title: 'Data Management',
                            children: [
                              SettingsTile(
                                title: 'Backup Database',
                                leading: Icons.backup_outlined,
                                onTap: () => context.push('/backup'),
                              ),
                              SettingsTile(
                                title: 'Restore Database',
                                leading: Icons.restore_rounded,
                                onTap: () => context.push('/backup/restore'),
                              ),
                              SettingsTile(
                                title: 'Backup History',
                                leading: Icons.history_rounded,
                                onTap: () => context.push('/backup/history'),
                              ),
                              SettingsTile(
                                title: 'Backup Folder',
                                leading: Icons.folder_open_rounded,
                                onTap: () => context.push('/backup/location'),
                              ),
                              SettingsTile(
                                title: 'Change Backup Folder',
                                leading: Icons.drive_folder_upload_outlined,
                                onTap: () => context.push('/backup/location'),
                              ),
                              SettingsTile(
                                title: 'Open Backup Folder',
                                leading: Icons.folder_copy_outlined,
                                onTap: () => _openBackupFolder(context, ref),
                              ),
                            ],
                          ),
                          SettingsSection(
                            title: 'Export',
                            children: [
                              SettingsTile(
                                title: 'Export PDF',
                                leading: Icons.picture_as_pdf_outlined,
                                onTap: () => context.push('/reports'),
                              ),
                              SettingsTile(
                                title: 'Export Excel',
                                leading: Icons.table_chart_outlined,
                                onTap: () => context.push('/reports'),
                              ),
                            ],
                          ),
                          SettingsSection(
                            title: 'Appearance',
                            children: [
                              ThemeSelector(selectedThemeMode: themeMode),
                            ],
                          ),
                          SettingsSection(
                            title: 'Application',
                            children: [
                              _VersionTile(),
                              SettingsTile(
                                title: 'Open Source Licenses',
                                leading: Icons.verified_outlined,
                                onTap: () => showLicensePage(context: context),
                              ),
                              SettingsTile(
                                title: 'Privacy Policy',
                                leading: Icons.privacy_tip_outlined,
                                onTap: () => _showPolicyDialog(
                                  context,
                                  'Privacy Policy',
                                  'This application stores business data locally on the device only and does not require internet access for core rental management workflows.',
                                ),
                              ),
                              SettingsTile(
                                title: 'Terms of Service',
                                leading: Icons.description_outlined,
                                onTap: () => _showPolicyDialog(
                                  context,
                                  'Terms of Service',
                                  'Use this application for local business operations. Maintain secure device access and keep your local backups in a safe place.',
                                ),
                              ),
                              SettingsTile(
                                title: 'About',
                                leading: Icons.info_outline_rounded,
                                onTap: () => context.push('/settings/about'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _openBackupFolder(BuildContext context, WidgetRef ref) async {
    await ref.read(backupControllerProvider.notifier).openBackupFolder();
    if (!context.mounted) {
      return;
    }

    final state = ref.read(backupControllerProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (state.successMessage != null) {
      messenger.showSnackBar(SnackBar(content: Text(state.successMessage!)));
    } else if (state.errorMessage != null) {
      messenger.showSnackBar(SnackBar(content: Text(state.errorMessage!)));
    }
  }

  void _showPolicyDialog(BuildContext context, String title, String body) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _BusinessPreviewCard extends StatelessWidget {
  const _BusinessPreviewCard({required this.settings});

  final SettingsEntity settings;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              settings.businessName,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Configured for ${settings.currency} • ${settings.rentalUnit} pricing',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VersionTile extends StatelessWidget {
  const _VersionTile();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SettingsTile(
            title: 'Version Number',
            subtitle: 'Loading…',
            leading: Icons.info_outline_rounded,
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return const SettingsTile(
            title: 'Version Number',
            subtitle: 'Unavailable',
            leading: Icons.info_outline_rounded,
          );
        }

        final packageInfo = snapshot.data!;
        return SettingsTile(
          title: 'Version Number',
          subtitle: packageInfo.version,
          leading: Icons.info_outline_rounded,
        );
      },
    );
  }
}

class _SettingsErrorState extends StatelessWidget {
  const _SettingsErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 36,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  'Unable to load settings',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(message),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsEmptyState extends StatelessWidget {
  const _SettingsEmptyState({required this.onCreateSettings});

  final VoidCallback onCreateSettings;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.settings_outlined, size: 36),
                const SizedBox(height: 12),
                Text(
                  'No settings found',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Business settings need to be created before everything else can be configured.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onCreateSettings,
                  icon: const Icon(Icons.add_business_outlined),
                  label: const Text('Create Business Settings'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
