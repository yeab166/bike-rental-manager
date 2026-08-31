import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../business_setup/data/repositories/settings_repository_impl.dart';
import '../../../business_setup/domain/entities/settings_entity.dart';
import '../../../business_setup/domain/repositories/settings_repository.dart';

final settingsRepositoryProviderForSettings = Provider<SettingsRepository>((
  ref,
) {
  return SettingsRepositoryImpl();
});

final settingsForSettingsProvider = FutureProvider<SettingsEntity?>((
  ref,
) async {
  final repository = ref.watch(settingsRepositoryProviderForSettings);
  return repository.getSettings();
});
