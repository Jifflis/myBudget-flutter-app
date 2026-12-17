import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mybudget/util/app_logger.dart';
import 'package:timezone/data/latest.dart' as tz_data;

import 'notification_preferences.dart';

final LocalNotifications localNotifications = LocalNotifications();

class LocalNotifications {
  static const DarwinInitializationSettings _darwin =
      DarwinInitializationSettings(
    requestAlertPermission: false,
    requestBadgePermission: false,
    requestSoundPermission: false,
  );

  final FlutterLocalNotificationsPlugin plugin =
      FlutterLocalNotificationsPlugin();
  Future<void>? _initialization;
  Future<void>? _startupPermissionRequest;

  static const String _startupPermissionKey =
      'notification_startup_permission_requested';

  Future<void> requestStartupPermission() =>
      _startupPermissionRequest ??= _requestStartupPermission();

  Future<void> _requestStartupPermission() async {
    if (!supported) return;
    final NotificationPreferences preferences = NotificationPreferences();
    if (await preferences.getBool(_startupPermissionKey) == true) {
      return;
    }
    await ensureInitialized();
    await permission(request: true);
    await preferences.setBool(_startupPermissionKey, true);
  }

  bool get supported =>
      !kIsWeb &&
      <TargetPlatform>{
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform);

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    await plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('ic_bill_reminder'),
      iOS: _darwin,
      macOS: _darwin,
    ));
  }

  Future<void> ensureInitialized() async {
    try {
      await (_initialization ??= _initialize());
    } catch (_) {
      AppLogger.error('Local notification initialization failed');
      _initialization = null;
      rethrow;
    }
  }

  Future<bool> permission({required bool request}) async {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final AndroidFlutterLocalNotificationsPlugin? android =
            plugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        final bool? enabled = await android?.areNotificationsEnabled();
        return enabled == true ||
            (request &&
                await android?.requestNotificationsPermission() == true);
      case TargetPlatform.iOS:
        final IOSFlutterLocalNotificationsPlugin? ios =
            plugin.resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>();
        final bool allowed =
            (await ios?.checkPermissions())?.isEnabled ?? false;
        return allowed ||
            (request &&
                await ios?.requestPermissions(alert: true, sound: true) ==
                    true);
      case TargetPlatform.macOS:
        final MacOSFlutterLocalNotificationsPlugin? macos =
            plugin.resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin>();
        final bool allowed =
            (await macos?.checkPermissions())?.isEnabled ?? false;
        return allowed ||
            (request &&
                await macos?.requestPermissions(alert: true, sound: true) ==
                    true);
      default:
        return false;
    }
  }
}
