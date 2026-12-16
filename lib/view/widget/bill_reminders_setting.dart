import 'package:flutter/material.dart';

import '../../notification/bill_reminder_service.dart';

class BillRemindersSetting extends StatefulWidget {
  const BillRemindersSetting({super.key});

  @override
  State<BillRemindersSetting> createState() => _BillRemindersSettingState();
}

class _BillRemindersSettingState extends State<BillRemindersSetting> {
  late Future<bool> _enabled = billReminders.isEnabled();
  bool _saving = false;

  Future<void> _setEnabled(bool value) async {
    setState(() => _saving = true);
    try {
      final bool enabled = await billReminders.setEnabled(value);
      if (mounted && value && !enabled) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Allow My Budget notifications in system settings to enable reminders.'),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not update bill reminders. Try again.'),
        ));
      }
    } finally {
      if (mounted) {
        setState(() {
          _enabled = billReminders.isEnabled();
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _enabled,
      builder: (BuildContext context, AsyncSnapshot<bool> snapshot) {
        return SwitchListTile(
          secondary: const Icon(Icons.notifications_outlined),
          title: const Text('Bill reminders'),
          subtitle: const Text(
              '7 days before, 3 days before, on the due date, and daily when overdue'),
          value: snapshot.data ?? false,
          onChanged: snapshot.hasData && !_saving ? _setEnabled : null,
        );
      },
    );
  }
}
