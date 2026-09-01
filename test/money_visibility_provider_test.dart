import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bike_rental_manager/features/settings/presentation/providers/money_visibility_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('money visibility defaults to true (visible)', () async {
    final controller = MoneyVisibilityController();
    expect(controller.state, isTrue);
  });

  test('money visibility controller toggles and persists preference', () async {
    final controller = MoneyVisibilityController();
    await controller.toggleVisibility();
    expect(controller.state, isFalse);

    // Verify persistence across new instance / restart
    final reloaded = MoneyVisibilityController();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(reloaded.state, isFalse);

    // Toggle back to true
    await reloaded.toggleVisibility();
    expect(reloaded.state, isTrue);

    final reloadedAgain = MoneyVisibilityController();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(reloadedAgain.state, isTrue);
  });
}
