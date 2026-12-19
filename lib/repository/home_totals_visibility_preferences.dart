import 'package:shared_preferences/shared_preferences.dart';

class HomeTotalsVisibilityPreferences {
  static const String _key = 'home_totals_visible';
  static const String _requirePasscodeKey = 'home_totals_require_passcode';
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<bool> readVisible() async => await _preferences.getBool(_key) ?? true;

  Future<void> writeVisible(bool visible) =>
      _preferences.setBool(_key, visible);

  Future<bool> readRequirePasscode() async =>
      await _preferences.getBool(_requirePasscodeKey) ?? false;

  Future<void> writeRequirePasscode(bool required) =>
      _preferences.setBool(_requirePasscodeKey, required);
}
