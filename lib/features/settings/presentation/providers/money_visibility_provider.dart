import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _moneyVisibilityPreferenceKey = 'money_visibility';

class MoneyVisibilityController extends StateNotifier<bool> {
  MoneyVisibilityController() : super(true) {
    _loadSavedVisibility();
  }

  Future<void> _loadSavedVisibility() async {
    final prefs = await SharedPreferences.getInstance();
    final savedValue = prefs.getBool(_moneyVisibilityPreferenceKey);
    if (savedValue != null) {
      state = savedValue;
    }
  }

  Future<void> toggleVisibility() async {
    final prefs = await SharedPreferences.getInstance();
    final newValue = !state;
    await prefs.setBool(_moneyVisibilityPreferenceKey, newValue);
    state = newValue;
  }

  Future<void> updateVisibility(bool visible) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_moneyVisibilityPreferenceKey, visible);
    state = visible;
  }
}

final moneyVisibilityProvider =
    StateNotifierProvider<MoneyVisibilityController, bool>((ref) {
      return MoneyVisibilityController();
    });
