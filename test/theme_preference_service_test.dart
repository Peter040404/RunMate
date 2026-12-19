import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/services/theme_preference_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('loads and persists the healthy home theme choice', () async {
    SharedPreferences.setMockInitialValues({});
    final service = ThemePreferenceService();

    await service.load();
    expect(service.healthyMode.value, isFalse);

    await service.toggle();
    expect(service.healthyMode.value, isTrue);

    final reloaded = ThemePreferenceService();
    await reloaded.load();
    expect(reloaded.healthyMode.value, isTrue);
  });
}
