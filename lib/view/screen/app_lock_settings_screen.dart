import 'package:flutter/material.dart';
import 'package:mybudget/util/app_logger.dart';

import '../../app_lock/app_lock.dart';
import '../../app_lock/app_lock_gate.dart';
import 'template_screen.dart';

class AppLockSettingsScreen extends TemplateScreen {
  AppLockSettingsScreen({this.fromOnboarding = false});

  final bool fromOnboarding;

  @override
  Widget get title => const Text('App Lock');

  @override
  Widget getLeading(BuildContext context) => const BackButton();

  @override
  Widget buildBody(BuildContext context) =>
      _LockSettings(fromOnboarding: fromOnboarding);
}

class _LockSettings extends StatefulWidget {
  const _LockSettings({required this.fromOnboarding});

  final bool fromOnboarding;

  @override
  State<_LockSettings> createState() => _LockSettingsState();
}

class _LockSettingsState extends State<_LockSettings> {
  final TextEditingController _current = TextEditingController();
  final TextEditingController _new = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  bool _loaded = false;
  bool _busy = false;
  bool _enabled = false;
  bool _biometrics = false;
  bool _savedBiometrics = false;
  bool _available = false;
  bool _changingPasscode = false;
  static const int _defaultSecondsAway = 5 * 60;
  int _seconds = _defaultSecondsAway;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final LockOptions? options = await appLock.options();
      final bool available = await appLock.hasBiometrics();
      if (mounted) {
        setState(() {
          _loaded = true;
          _enabled = options != null;
          _seconds = options?.secondsAway ?? _defaultSecondsAway;
          _savedBiometrics = options?.biometrics ?? false;
          _biometrics =
              options?.biometrics ?? (widget.fromOnboarding && available);
          _available = available;
          _changingPasscode = false;
          _error = null;
        });
      }
    } catch (_) {
      AppLogger.error('App lock settings load failed');
      if (mounted) {
        setState(() => _error = 'Could not read App Lock settings.');
      }
    }
  }

  Future<bool> _acknowledgeRecovery(String recovery) async =>
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) => AlertDialog(
          title: const Text('Save your recovery code'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                    'Save this code somewhere separate from this device. '
                    'You’ll need it to reset a forgotten passcode.'),
                const SizedBox(height: 16),
                SelectableText(recovery,
                    style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('I saved the code')),
          ],
        ),
      ) ??
      false;

  Future<void> _save({bool remove = false}) async {
    AppLogger.info('Save app lock settings');
    final String current = _current.text;
    final String replacement = _new.text;
    if (_enabled && !AppLock.validPasscode(current)) {
      setState(() => _error = 'Enter your current passcode.');
      return;
    }
    if (!remove &&
        (!_enabled || _changingPasscode) &&
        (!AppLock.validPasscode(replacement) || replacement != _confirm.text)) {
      setState(
          () => _error = 'Enter and confirm a matching six-digit passcode.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final LockOptions? options =
        remove ? null : (secondsAway: _seconds, biometrics: _biometrics);
    try {
      if (options == null) {
        await appLock.remove(current);
      } else {
        if (options.biometrics &&
            !_savedBiometrics &&
            !await appLock.authenticateBiometrics()) {
          if (mounted) {
            setState(() => _error =
                'Biometrics were unavailable. You can save with biometrics turned off.');
          }
          return;
        }
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) {
          return;
        }
        if (_enabled) {
          await appLock.update(current, options,
              newPasscode: replacement.isEmpty ? null : replacement);
        } else {
          final String recovery = AppLock.newRecoveryCode();
          if (!mounted || !await _acknowledgeRecovery(recovery)) {
            return;
          }
          await appLock.enable(replacement, recovery, options);
        }
        if (widget.fromOnboarding &&
            mounted &&
            ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop(options.biometrics);
          return;
        }
      }
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        _current.clear();
        _new.clear();
        _confirm.clear();
        setState(() {
          _enabled = options != null;
          _seconds = options?.secondsAway ?? _defaultSecondsAway;
          _savedBiometrics = options?.biometrics ?? false;
          _biometrics = _savedBiometrics;
          _changingPasscode = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              remove ? 'App Lock turned off.' : 'App Lock settings saved.'),
        ));
      }
    } on LockAttemptException catch (error) {
      AppLogger.error('App lock settings change rejected');
      if (mounted) {
        _current.clear();
        setState(() => _error = error.message);
      }
    } catch (_) {
      AppLogger.error('App lock settings save failed');
      if (mounted) {
        setState(() => _error = 'Could not save App Lock settings.');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _confirmTurnOff() async {
    if (!AppLock.validPasscode(_current.text)) {
      setState(() => _error = 'Enter your current passcode first.');
      return;
    }
    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            title: const Text('Turn off App Lock?'),
            content: const Text(
                'My Budgeter will open without a passcode. Your budget data will stay on this device.'),
            actions: <Widget>[
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel')),
              FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Turn off')),
            ],
          ),
        ) ??
        false;
    if (confirmed && mounted) {
      await _save(remove: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Center(
        child: _error == null
            ? const CircularProgressIndicator()
            : TextButton(onPressed: _load, child: Text('$_error Retry')),
      );
    }
    final TextTheme textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(_enabled ? 'App Lock is on' : 'Protect My Budgeter',
                    style: textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(_enabled
                    ? 'Enter your current passcode to save changes or turn off App Lock.'
                    : 'Create a six-digit passcode. After setup, save the recovery code in a safe place.'),
                const SizedBox(height: 24),
                if (_enabled) ...<Widget>[
                  PasscodeField(
                      label: 'Current passcode',
                      controller: _current,
                      enabled: !_busy),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                                _changingPasscode = !_changingPasscode;
                                if (!_changingPasscode) {
                                  _new.clear();
                                  _confirm.clear();
                                }
                              }),
                      child: Text(_changingPasscode
                          ? 'Keep current passcode'
                          : 'Change passcode'),
                    ),
                  ),
                ],
                if (!_enabled || _changingPasscode) ...<Widget>[
                  if (_enabled) const SizedBox(height: 8),
                  PasscodeField(
                      label: _enabled
                          ? 'New six-digit passcode'
                          : 'Six-digit passcode',
                      controller: _new,
                      enabled: !_busy),
                  const SizedBox(height: 12),
                  PasscodeField(
                      label: 'Confirm passcode',
                      controller: _confirm,
                      enabled: !_busy),
                ],
                const SizedBox(height: 28),
                Text('When to lock', style: textTheme.titleMedium),
                const SizedBox(height: 8),
                const Text(
                    'Choose when App Lock asks again after you leave the app. Fully closing and reopening it always locks the app.'),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  key: ValueKey<int>(_seconds),
                  initialValue: _seconds,
                  decoration:
                      const InputDecoration(labelText: 'After leaving the app'),
                  items: const <DropdownMenuItem<int>>[
                    DropdownMenuItem<int>(value: 0, child: Text('Right away')),
                    DropdownMenuItem<int>(
                        value: 60, child: Text('After 1 minute')),
                    DropdownMenuItem<int>(
                      value: _defaultSecondsAway,
                      child: Text('After 5 minutes'),
                    ),
                  ],
                  onChanged: _busy
                      ? null
                      : (int? value) {
                          if (value != null) {
                            setState(() => _seconds = value);
                          }
                        },
                ),
                const SizedBox(height: 24),
                if (_available || _savedBiometrics)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Use Face ID or fingerprint'),
                    subtitle: const Text('Your passcode will still work.'),
                    value: _biometrics,
                    onChanged: _busy
                        ? null
                        : (bool value) => setState(() => _biometrics = value),
                  )
                else
                  Text(
                      'Face ID or fingerprint is not available on this device.',
                      style: textTheme.bodySmall),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Semantics(
                      liveRegion: true,
                      child: Text(_error!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error))),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _busy ? null : () => _save(),
                  child: Text(_busy
                      ? 'Saving…'
                      : _enabled
                          ? 'Save changes'
                          : 'Enable App Lock'),
                ),
                if (_enabled) ...<Widget>[
                  const SizedBox(height: 12),
                  TextButton(
                      onPressed: _busy ? null : _confirmTurnOff,
                      child: const Text('Turn off App Lock')),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }
}
