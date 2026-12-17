import 'package:flutter/material.dart';
import 'package:mybudget/routes.dart';
import 'package:mybudget/util/app_logger.dart';
import 'package:mybudget/view/screen/template_screen.dart';

import '../../app_lock/app_lock.dart';
import '../../notification/bill_reminder_service.dart';
import '../../notification/budget_alert_notification_service.dart';
import '../../notification/local_notifications.dart';
import '../widget/notification_setting.dart';
import 'backup_screen.dart';
import 'budget_cycle_screen.dart';

class SettingsScreen extends TemplateScreen {
  @override
  Widget get title => const Text('Settings');

  @override
  Widget buildBody(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: <Widget>[
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: <Widget>[
              if (localNotifications.supported) ...<Widget>[
                NotificationSetting(
                  title: 'Bill reminders',
                  subtitle:
                      '7 days before, 3 days before, on the due date, and daily when overdue',
                  isEnabled: billReminders.isEnabled,
                  setEnabled: billReminders.setEnabled,
                ),
                const Divider(height: 1, indent: 56),
                NotificationSetting(
                  title: 'Budget alert notifications',
                  subtitle:
                      'Notify when a budget with spending alerts reaches its alert level',
                  isEnabled: budgetAlertNotifications.isEnabled,
                  setEnabled: budgetAlertNotifications.setEnabled,
                ),
                const Divider(height: 1, indent: 56),
              ],
              ListTile(
                leading: const Icon(Icons.backup_outlined),
                title: const Text('Backup and restore'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) {
                    AppLogger.info('Open backup and restore settings');
                    return BackupScreen();
                  }),
                ),
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.calendar_month_outlined),
                title: const Text('Budget cycle'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) {
                    AppLogger.info('Open budget cycle settings');
                    return BudgetCycleScreen();
                  }),
                ),
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.currency_exchange),
                title: const Text('Change currency'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Routes.pushNamed(Routes.SCREEN_CHANGE_CURRENCY),
              ),
              if (AppLock.supported) ...<Widget>[
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('App Lock'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Routes.pushNamed(Routes.SCREEN_SET_PASSCODE),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
