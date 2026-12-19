import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mybudget/util/app_logger.dart';

import '../model/budget_cycle.dart';
import '../model/account.dart';
import '../repository/acount_repository.dart';
import 'local_notifications.dart';
import 'notification_preferences.dart';

final BudgetAlertNotificationService budgetAlertNotifications =
    BudgetAlertNotificationService();

class BudgetAlertNotificationService {
  static const String _enabledKey = 'budget_alert_notifications_enabled';
  static const String _historyKey = 'budget_alert_notification_history';

  final NotificationPreferences _preferences = NotificationPreferences();
  Future<void> _queue = Future<void>.value();

  Future<bool> isEnabled() async =>
      localNotifications.supported &&
      (await _preferences.getBool(_enabledKey) ?? true);

  Future<bool> setEnabled(bool enabled) => _serialize(() async {
        if (!localNotifications.supported) {
          return false;
        }
        if (enabled) {
          await localNotifications.ensureInitialized();
          if (!await localNotifications.permission(request: true)) {
            return false;
          }
        }
        await _preferences.setBool(_enabledKey, enabled);
        if (enabled) {
          await _refresh();
        }
        return enabled;
      });

  Future<void> refresh() => _serialize(_refresh);

  Future<T> _serialize<T>(Future<T> Function() action) {
    final Future<T> result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<void> _refresh() async {
    try {
      if (!await isEnabled()) {
        return;
      }
      await localNotifications.ensureInitialized();
      if (!await localNotifications.permission(request: false)) {
        return;
      }

      final DateTime now = DateTime.now();
      final String period = budgetCycles.at(now).id;
      final List<String> stored =
          await _preferences.getStringList(_historyKey) ?? <String>[];
      final Set<String> delivered = stored.isNotEmpty && stored.first == period
          ? stored.skip(1).toSet()
          : <String>{};
      final List<Account> accounts =
          await AccountRepository().getAccountsForMonth(now);

      for (final Account account in accounts) {
        final BudgetAlertStatus? status = account.budgetAlertStatus;
        if (status == null) {
          continue;
        }
        final String budget = account.budgetSeriesId;
        final String warning = 'warning:$budget';
        final String overBudget = 'over:$budget';
        final bool isOverBudget = status == BudgetAlertStatus.overBudget;
        final String key = isOverBudget ? overBudget : warning;
        if (delivered.contains(overBudget) || delivered.contains(key)) {
          continue;
        }

        await localNotifications.plugin.show(
          _notificationId('$period:$key'),
          'My Budgeter · Spending alert',
          isOverBudget
              ? 'A budget is over its spending limit.'
              : 'A budget is approaching its spending limit.',
          const NotificationDetails(
            android:
                AndroidNotificationDetails('budget_alerts', 'Budget alerts'),
            iOS: DarwinNotificationDetails(),
            macOS: DarwinNotificationDetails(),
          ),
        );
        delivered.add(key);
        await _preferences
            .setStringList(_historyKey, <String>[period, ...delivered]);
      }
    } catch (_) {
      AppLogger.error('Budget alert reconciliation failed');
      debugPrint('Could not refresh budget alert notifications.');
    }
  }

  // Reserve a separate range from the date-based bill reminder IDs.
  int _notificationId(String key) {
    int hash = 0;
    for (final int unit in key.codeUnits) {
      hash = (31 * hash + unit) & 0x3fffffff;
    }
    return 0x40000000 | hash;
  }
}
