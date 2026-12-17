import 'dart:convert';

import 'package:mybudget/util/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../resources/local_db.dart';

class NotificationPreferences {
  static const String table = 'notification_preferences';

  Future<bool?> getBool(String key) =>
      _read<bool>(key, (SharedPreferencesAsync legacy) => legacy.getBool(key));

  Future<List<String>?> getStringList(String key) async {
    final List<dynamic>? value = await _read<List<dynamic>>(
      key,
      (SharedPreferencesAsync legacy) => legacy.getStringList(key),
    );
    return value?.cast<String>();
  }

  Future<T?> _read<T>(
    String key,
    Future<T?> Function(SharedPreferencesAsync) readLegacy,
  ) async {
    final List<Map<String, Object?>> rows = await LocalDB().db.query(
          table,
          columns: <String>['value'],
          where: 'key = ?',
          whereArgs: <String>[key],
        );
    if (rows.isNotEmpty) {
      return jsonDecode(rows.single['value']! as String) as T?;
    }

    T? value;
    try {
      value = await readLegacy(SharedPreferencesAsync());
    } catch (_) {
      AppLogger.error('Notification preference read failed');
      // Older builds used platform preferences, which may be unavailable.
    }
    await _write(key, value, conflict: ConflictAlgorithm.ignore);
    return value;
  }

  Future<void> setBool(String key, bool value) => _write(key, value);

  Future<void> setStringList(String key, List<String> value) =>
      _write(key, value);

  Future<void> _write(
    String key,
    Object? value, {
    ConflictAlgorithm conflict = ConflictAlgorithm.replace,
  }) async {
    await LocalDB().db.insert(
          table,
          <String, Object>{'key': key, 'value': jsonEncode(value)},
          conflictAlgorithm: conflict,
        );
  }
}
