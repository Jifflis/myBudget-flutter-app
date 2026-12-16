import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;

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
