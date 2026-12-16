import 'package:flutter/material.dart';
import 'package:mybudget/routes.dart';
import 'package:mybudget/view/screen/template_screen.dart';

import '../../notification/bill_reminder_service.dart';
import '../widget/bill_reminders_setting.dart';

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
              if (billReminders.supported) ...<Widget>[
                const BillRemindersSetting(),
                const Divider(height: 1, indent: 56),
              ],
              const ListTile(
                leading: Icon(Icons.calendar_month_outlined),
                title: Text('Change refresh date'),
                enabled: false,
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
                leading: const Icon(Icons.lock_outline),
                title: const Text('Set Passcode'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Routes.pushNamed(Routes.SCREEN_SET_PASSCODE),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
