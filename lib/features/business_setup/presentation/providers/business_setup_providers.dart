import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/settings_repository_impl.dart';
import '../../domain/entities/settings_entity.dart';
import '../../domain/repositories/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl();
});

class BusinessSetupState {
  const BusinessSetupState({
    this.isLoading = false,
    this.isSaving = false,
    this.settings,
    this.errorMessage,
    this.successMessage,
  });

  final bool isLoading;
  final bool isSaving;
  final SettingsEntity? settings;
  final String? errorMessage;
  final String? successMessage;

  BusinessSetupState copyWith({
    bool? isLoading,
    bool? isSaving,
    SettingsEntity? settings,
    String? errorMessage,
    String? successMessage,
  }) {
    return BusinessSetupState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      settings: settings ?? this.settings,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }
}

class BusinessSetupController extends StateNotifier<BusinessSetupState> {
  BusinessSetupController(this._repository) : super(const BusinessSetupState());

  final SettingsRepository _repository;

  Future<void> loadSettings() async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      successMessage: null,
    );

    try {
      final settings = await _repository.getSettings();
      state = state.copyWith(
        isLoading: false,
        settings: settings,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Unable to load existing business settings. Please try again.',
      );
    }
  }

  Future<void> saveSettings(SettingsEntity settings) async {
    state = state.copyWith(
      isSaving: true,
      errorMessage: null,
      successMessage: null,
    );

    try {
      await _repository.saveSettings(settings);
      state = state.copyWith(
        isSaving: false,
        settings: settings,
        successMessage: 'Business setup saved successfully.',
      );
    } catch (error) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Unable to save business settings. Please try again.',
      );
    }
  }
}

final businessSetupControllerProvider =
    StateNotifierProvider.autoDispose<
      BusinessSetupController,
      BusinessSetupState
    >((ref) {
      final repository = ref.watch(settingsRepositoryProvider);
      return BusinessSetupController(repository);
    });
