import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemePreferenceService {
  static const String preferenceKey = 'healthy_home_theme_v1';
  static final ThemePreferenceService instance = ThemePreferenceService();

  final ValueNotifier<bool> healthyMode = ValueNotifier<bool>(false);

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    healthyMode.value = preferences.getBool(preferenceKey) ?? false;
  }

  Future<void> toggle() async {
    final nextValue = !healthyMode.value;
    healthyMode.value = nextValue;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(preferenceKey, nextValue);
  }
}
