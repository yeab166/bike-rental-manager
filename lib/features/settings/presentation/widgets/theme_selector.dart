import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/theme_mode_provider.dart';

class ThemeSelector extends ConsumerWidget {
  const ThemeSelector({super.key, required this.selectedThemeMode});

  final ThemeMode selectedThemeMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SegmentedButton<ThemeMode>(
      segments: const [
        ButtonSegment<ThemeMode>(
          value: ThemeMode.system,
          icon: Icon(Icons.settings_brightness_rounded),
          label: Text('System Default'),
        ),
        ButtonSegment<ThemeMode>(
          value: ThemeMode.light,
          icon: Icon(Icons.light_mode_rounded),
          label: Text('Light Mode'),
        ),
        ButtonSegment<ThemeMode>(
          value: ThemeMode.dark,
          icon: Icon(Icons.dark_mode_rounded),
          label: Text('Dark Mode'),
        ),
      ],
      selected: <ThemeMode>{selectedThemeMode},
      onSelectionChanged: (selection) {
        final newMode = selection.first;
        ref.read(themeModeProvider.notifier).updateThemeMode(newMode);
      },
      multiSelectionEnabled: false,
    );
  }
}
