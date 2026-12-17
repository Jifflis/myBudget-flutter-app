import 'package:shared_preferences/shared_preferences.dart';

class UpcomingBillPreferences {
  static const int defaultDays = 10;
  static const int maxDays = 365;
  static const String _key = 'upcoming_bill_days';

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  static bool isValid(int? days) =>
      days != null && days >= 0 && days <= maxDays;

  Future<int> readDays() async {
    final int? days = await _preferences.getInt(_key);
    return isValid(days) ? days! : defaultDays;
  }

  Future<void> writeDays(int days) => _preferences.setInt(_key, days);

  static DateTime endDate(DateTime today, int days) =>
      DateTime(today.year, today.month, today.day + days);
}
