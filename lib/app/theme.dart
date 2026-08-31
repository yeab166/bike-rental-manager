import 'package:flutter/material.dart';

import 'app_constants.dart';

/// Builds Material 3 light and dark themes for the application.
class AppTheme {
  AppTheme._();

  static const Color _seedColor = Color(AppConstants.brandSeedColorValue);

  /// Light theme using Material 3 color roles.
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: Brightness.light,
      ),
    );
  }

  /// Dark theme using Material 3 color roles.
  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: Brightness.dark,
      ),
    );
  }
}
