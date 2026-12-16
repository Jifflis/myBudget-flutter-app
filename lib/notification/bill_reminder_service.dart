import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../repository/recurring_bill_repository.dart';
import 'bill_reminder_plan.dart';

final BillReminderService billReminders = BillReminderService();

class BillReminderService {
  static const String _preference = 'bill_reminders_enabled';
  static const DarwinInitializationSettings _darwin =
      DarwinInitializationSettings(
    requestAlertPermission: false,
    requestBadgePermission: false,
    requestSoundPermission: false,
  );

  late final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  Future<void>? _initialization;
  Future<void> _queue = Future<void>.value();

  bool get supported =>
      !kIsWeb &&
      <TargetPlatform>{
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform);

  Future<bool> isEnabled() async =>
      supported && (await _preferences.getBool(_preference) ?? false);

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('ic_bill_reminder'),
      iOS: _darwin,
      macOS: _darwin,
    ));
  }

  Future<void> _ensureInitialized() async {
    try {
      await (_initialization ??= _initialize());
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  Future<bool> _permission({required bool request}) async {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final AndroidFlutterLocalNotificationsPlugin? android =
            _plugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        final bool? enabled = await android?.areNotificationsEnabled();
        return enabled == true ||
            (request &&
                await android?.requestNotificationsPermission() == true);
      case TargetPlatform.iOS:
        final IOSFlutterLocalNotificationsPlugin? ios =
            _plugin.resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>();
        final bool allowed =
            (await ios?.checkPermissions())?.isEnabled ?? false;
        return allowed ||
            (request &&
                await ios?.requestPermissions(alert: true, sound: true) ==
                    true);
      case TargetPlatform.macOS:
        final MacOSFlutterLocalNotificationsPlugin? macos =
            _plugin.resolvePlatformSpecificImplementation<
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

  Future<T> _serialize<T>(Future<T> Function() action) {
    final Future<T> result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<bool> setEnabled(bool value) => _serialize(() async {
        if (!supported) {
          return false;
        }
        await _ensureInitialized();
        if (value && !await _permission(request: true)) {
          return false;
        }
        await _preferences.setBool(_preference, value);
        try {
          await _reconcile(enabled: value);
        } catch (_) {
          if (value) {
            await _preferences.setBool(_preference, false);
            await _reconcile(enabled: false);
          }
          rethrow;
        }
        return value;
      });

  Future<void> refresh() => _serialize(() async {
        try {
          if (!await isEnabled()) {
            return;
          }
          await _ensureInitialized();
          await _reconcile(enabled: await _permission(request: false));
        } catch (_) {
          debugPrint('Could not refresh bill reminders.');
        }
      });

  Future<void> _reconcile({required bool enabled}) async {
    final Map<int, BillReminder> desired = <int, BillReminder>{};
    if (enabled) {
      final DateTime now = DateTime.now();
      final DateTime through = DateTime(
          now.year, now.month, now.day + BillReminder.horizonDays - 1 + 7);
      final List<DateTime> dates = await localRecurringBills()
          .unpaidReminderDates(today: now, through: through);
      for (final BillReminder reminder in planBillReminders(dates, now)) {
        desired[reminder.id] = reminder;
      }
    }

    final List<PendingNotificationRequest> pending =
        await _plugin.pendingNotificationRequests();
    for (final PendingNotificationRequest notification in pending) {
      if (notification.payload?.startsWith(BillReminder.payloadPrefix) !=
          true) {
        continue;
      }
      if (desired[notification.id]?.payload == notification.payload) {
        desired.remove(notification.id);
      } else {
        await _plugin.cancel(notification.id);
      }
    }

    for (final BillReminder reminder in desired.values) {
      await _plugin.zonedSchedule(
        reminder.id,
        'My Budget · Bill reminders',
        reminder.body,
        tz.TZDateTime.from(reminder.at.toUtc(), tz.UTC),
        const NotificationDetails(
          android:
              AndroidNotificationDetails('bill_reminders', 'Bill reminders'),
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
        ),
        payload: reminder.payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
