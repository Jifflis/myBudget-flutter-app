import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mybudget/routes.dart';
import 'package:mybudget/util/app_logger.dart';
import 'package:mybudget/view/screen/template_screen.dart';

import '../../app_lock/app_lock.dart';
import '../../notification/bill_reminder_service.dart';
import '../../notification/budget_alert_notification_service.dart';
import '../../notification/local_notifications.dart';
import '../../repository/upcoming_bill_preferences.dart';
import '../../repository/home_totals_visibility_preferences.dart';
import '../widget/notification_setting.dart';
import 'backup_screen.dart';
import 'budget_cycle_screen.dart';
import 'functional_guide_screen.dart';

class SettingsScreen extends TemplateScreen {
  @override
  Widget get title => const Text('Settings');

  Future<void> _editUpcomingBills(BuildContext context) async {
    final UpcomingBillPreferences preferences = UpcomingBillPreferences();
    try {
      final int current = await preferences.readDays();
      if (!context.mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (_) => _UpcomingBillsDialog(
          days: current,
          save: preferences.writeDays,
        ),
      );
    } catch (_) {
      AppLogger.error('Upcoming bills setting could not be opened');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not load Upcoming bills setting.')),
        );
      }
    }
  }

  Future<void> _setRequirePasscode(BuildContext context) async {
    final HomeTotalsVisibilityPreferences preferences =
        HomeTotalsVisibilityPreferences();
    try {
      final bool required = await preferences.readRequirePasscode();
      if (!context.mounted) return;
      if (!required) {
        final LockOptions? options = await AppLock().options();
        if (!context.mounted) return;
        if (options == null) {
          await showDialog<void>(
            context: context,
            builder: (BuildContext dialogContext) => AlertDialog(
              title: const Text('Set up App Lock first'),
              content: const Text(
                  'Create an App Lock passcode before requiring it to reveal account amounts.'),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    Routes.pushNamed(Routes.SCREEN_SET_PASSCODE);
                  },
                  child: const Text('Set up App Lock'),
                ),
              ],
            ),
          );
          return;
        }
      }
      await preferences.writeRequirePasscode(!required);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(!required
              ? 'Passcode required to reveal account amounts.'
              : 'Passcode requirement turned off.'),
        ));
      }
    } catch (_) {
      AppLogger.error('Amount reveal passcode setting could not be changed');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update this setting.')),
        );
      }
    }
  }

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
              ListTile(
                leading: const Icon(Icons.event_repeat_outlined),
                title: const Text('Upcoming bills'),
                subtitle: const Text('How far ahead to show bills'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _editUpcomingBills(context),
              ),
              const Divider(height: 1, indent: 56),
              FutureBuilder<bool>(
                future: HomeTotalsVisibilityPreferences().readRequirePasscode(),
                builder: (BuildContext context, AsyncSnapshot<bool> snapshot) =>
                    SwitchListTile(
                  secondary: const Icon(Icons.password_outlined),
                  title: const Text('Require passcode to reveal amounts'),
                  subtitle:
                      const Text('App Lock must be set up to turn this on.'),
                  value: snapshot.data ?? false,
                  onChanged: snapshot.hasData
                      ? (_) => _setRequirePasscode(context)
                      : null,
                ),
              ),
              const Divider(height: 1, indent: 56),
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
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: Routes.SCREEN_BACKUP),
                    builder: (_) => BackupScreen(),
                  ),
                ),
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.calendar_month_outlined),
                title: const Text('Budget cycle'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    settings:
                        const RouteSettings(name: Routes.SCREEN_BUDGET_CYCLE),
                    builder: (_) => BudgetCycleScreen(),
                  ),
                ),
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.currency_exchange),
                title: const Text('Change currency'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Routes.pushNamed(Routes.SCREEN_CHANGE_CURRENCY),
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('My Budgeter guide'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(
                        name: Routes.SCREEN_FUNCTIONAL_GUIDE),
                    builder: (_) => FunctionalGuideScreen(),
                  ),
                ),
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

class _UpcomingBillsDialog extends StatefulWidget {
  const _UpcomingBillsDialog({required this.days, required this.save});

  final int days;
  final Future<void> Function(int) save;

  @override
  State<_UpcomingBillsDialog> createState() => _UpcomingBillsDialogState();
}

class _UpcomingBillsDialogState extends State<_UpcomingBillsDialog> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late int? _days = widget.days;
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.save(_days!);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } catch (_) {
      AppLogger.error('Upcoming bills setting could not be saved');
      if (mounted) {
        setState(() => _error = 'Could not save. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Upcoming bills'),
        content: Form(
          key: _form,
          child: TextFormField(
            enabled: !_saving,
            initialValue: '${widget.days}',
            decoration: InputDecoration(
              labelText: 'Days before due',
              helperText: '0 shows bills due today only.',
              errorText: _error,
            ),
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            onChanged: (String value) => _days = int.tryParse(value),
            validator: (String? value) =>
                UpcomingBillPreferences.isValid(int.tryParse(value ?? ''))
                    ? null
                    : 'Enter 0 to ${UpcomingBillPreferences.maxDays} days.',
            onFieldSubmitted: (_) => _submit(),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
        ],
      );
}
