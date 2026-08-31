import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bike_rental_manager/features/settings/presentation/providers/theme_mode_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('theme controller persists a selected mode', () async {
    final controller = ThemeModeController();
    await controller.updateThemeMode(ThemeMode.dark);

    expect(controller.state, ThemeMode.dark);

    final reloaded = ThemeModeController();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(reloaded.state, ThemeMode.dark);
  });

  test('provider exposes the current theme mode', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final mode = container.read(themeModeProvider);
    expect(mode, ThemeMode.system);
  });
}
