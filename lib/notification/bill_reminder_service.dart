import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mybudget/util/app_logger.dart';
import 'package:timezone/timezone.dart' as tz;

import '../repository/recurring_bill_repository.dart';
import 'bill_reminder_plan.dart';
import 'local_notifications.dart';
import 'notification_preferences.dart';

final BillReminderService billReminders = BillReminderService();

class BillReminderService {
  static const String _preference = 'bill_reminders_enabled';
  final NotificationPreferences _preferences = NotificationPreferences();
  Future<void> _queue = Future<void>.value();

  bool get supported => localNotifications.supported;

  Future<bool> isEnabled() async =>
      supported && (await _preferences.getBool(_preference) ?? true);

  Future<T> _serialize<T>(Future<T> Function() action) {
    final Future<T> result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<bool> setEnabled(bool value) => _serialize(() async {
        if (!supported) {
          return false;
        }
        await localNotifications.ensureInitialized();
        if (value && !await localNotifications.permission(request: true)) {
          return false;
        }
        await _preferences.setBool(_preference, value);
        try {
          await _reconcile(enabled: value);
        } catch (_) {
          AppLogger.error('Bill reminder setting reconciliation failed');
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
          await localNotifications.ensureInitialized();
          await _reconcile(
              enabled: await localNotifications.permission(request: false));
        } catch (_) {
          AppLogger.error('Bill reminder refresh failed');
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
        await localNotifications.plugin.pendingNotificationRequests();
    for (final PendingNotificationRequest notification in pending) {
      if (notification.payload?.startsWith(BillReminder.payloadPrefix) !=
          true) {
        continue;
      }
      if (desired[notification.id]?.payload == notification.payload) {
        desired.remove(notification.id);
      } else {
        await localNotifications.plugin.cancel(notification.id);
      }
    }

    for (final BillReminder reminder in desired.values) {
      await localNotifications.plugin.zonedSchedule(
        reminder.id,
        'My Budgeter · Bill reminders',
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
