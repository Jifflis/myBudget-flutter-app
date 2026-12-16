import 'package:flutter/material.dart';

class NotificationSetting extends StatefulWidget {
  const NotificationSetting({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isEnabled,
    required this.setEnabled,
  });

  final String title;
  final String subtitle;
  final Future<bool> Function() isEnabled;
  final Future<bool> Function(bool) setEnabled;

  @override
  State<NotificationSetting> createState() => _NotificationSettingState();
}

class _NotificationSettingState extends State<NotificationSetting> {
  late Future<bool> _enabled = _loadEnabled();
  bool _saving = false;

  Future<bool> _loadEnabled() async => widget.isEnabled();

  void _retry() {
    setState(() {
      _enabled = _loadEnabled();
    });
  }

  Future<void> _setEnabled(bool value) async {
    setState(() => _saving = true);
    try {
      final bool enabled = await widget.setEnabled(value);
      if (mounted && value && !enabled) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Allow My Budget notifications in system settings to enable this setting.'),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not update notification settings. Try again.'),
        ));
      }
    } finally {
      if (mounted) {
        setState(() {
          _enabled = _loadEnabled();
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
        if (snapshot.hasError) {
          return ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: Text(widget.title),
            subtitle: const Text('Could not load this setting.'),
            trailing: TextButton(onPressed: _retry, child: const Text('Retry')),
          );
        }
        return SwitchListTile(
          secondary: const Icon(Icons.notifications_outlined),
          title: Text(widget.title),
          subtitle: Text(widget.subtitle),
          value: snapshot.data ?? false,
          onChanged: snapshot.hasData && !_saving ? _setEnabled : null,
        );
      },
    );
  }
}
