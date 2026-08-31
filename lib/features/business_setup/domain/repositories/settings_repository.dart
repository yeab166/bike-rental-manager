import '../entities/settings_entity.dart';

/// Repository contract for business settings persistence.
abstract class SettingsRepository {
  Future<SettingsEntity?> getSettings();

  Future<int> saveSettings(SettingsEntity settings);

  Future<void> deleteSettings();
}
