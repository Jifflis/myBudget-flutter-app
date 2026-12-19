import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mybudget/util/app_logger.dart';

import 'app_lock.dart';

class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.lock, required this.child});

  final AppLock lock;
  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  final TextEditingController _code = TextEditingController();
  final TextEditingController _replacement = TextEditingController();
  final TextEditingController _confirmation = TextEditingController();
  final Stopwatch _away = Stopwatch();
  LockOptions? _options;
  bool _active = true;
  bool _locked = true;
  bool _checking = true;
  bool _storageError = false;
  bool _mountedApp = false;
  bool _recovering = false;
  bool _busy = false;
  bool _biometricUnlockOnResume = false;
  late final OverlayEntry _lockEntry = OverlayEntry(builder: _buildCover);
  int _checkId = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    final AppLifecycleState? lifecycle = WidgetsBinding.instance.lifecycleState;
    _active = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    if (!_active) {
      _away.start();
    }
    WidgetsBinding.instance.addObserver(this);
    _check(cold: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final Duration away = _away.elapsed;
      _away
        ..stop()
        ..reset();
      setState(() {
        _active = true;
        _checking = true;
      });
      final bool justAuthenticated = _biometricUnlockOnResume;
      _biometricUnlockOnResume = false;
      _check(away: justAuthenticated ? null : away);
    } else if (_active) {
      _checkId++;
      _away.start();
      setState(() => _active = false);
    }
  }

  Future<void> _check({bool cold = false, Duration? away}) async {
    final int checkId = ++_checkId;
    try {
      final LockOptions? options = await widget.lock.options();
      if (!mounted || checkId != _checkId) {
        return;
      }
      setState(() {
        _options = options;
        _checking = false;
        _storageError = false;
        _locked = options != null &&
            (cold ||
                _locked ||
                (away != null &&
                    away >= Duration(seconds: options.secondsAway)));
        _mountedApp |= !_locked;
      });
    } catch (_) {
      AppLogger.error('App lock state check failed');
      if (mounted && checkId == _checkId) {
        setState(() {
          _locked = true;
          _checking = false;
          _storageError = true;
        });
      }
    }
  }

  Future<void> _unlock({bool biometric = false}) async {
    AppLogger.info('Attempt app unlock');
    if (_busy) {
      return;
    }
    if (!biometric) {
      if (!_recovering && !AppLock.validPasscode(_code.text)) {
        setState(() => _error = 'Enter your six-digit passcode.');
        return;
      }
      if (_recovering &&
          (!AppLock.validPasscode(_replacement.text) ||
              _replacement.text != _confirmation.text ||
              _code.text.trim().isEmpty)) {
        setState(() => _error =
            'Enter the recovery code and confirm a new six-digit passcode.');
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (biometric) {
        if (!await widget.lock.authenticateBiometrics()) {
          if (mounted) {
            setState(() => _error =
                'Biometric unlock was unavailable. Enter your passcode.');
          }
          return;
        }
      } else if (_recovering) {
        await widget.lock.recover(_code.text, _replacement.text);
      } else {
        await widget.lock.unlock(_code.text);
      }
      if (mounted && (_active || biometric)) {
        _biometricUnlockOnResume = biometric && !_active;
        _code.clear();
        _replacement.clear();
        _confirmation.clear();
        setState(() {
          _locked = false;
          _mountedApp = true;
          _recovering = false;
        });
      }
    } on LockAttemptException catch (error) {
      AppLogger.error('Unlock attempt rejected');
      if (mounted) {
        _code.clear();
        setState(() => _error = error.message);
      }
    } catch (_) {
      AppLogger.error('Unlock failed');
      if (mounted) {
        setState(() => _error = 'Could not unlock My Budgeter. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool covered = !_active || _checking || _locked;
    _lockEntry.markNeedsBuild();
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        if (_mountedApp)
          Offstage(
            offstage: covered,
            child: ExcludeFocus(
              excluding: covered,
              child: TickerMode(enabled: !covered, child: widget.child),
            ),
          ),
        Positioned.fill(
          child: Offstage(
            offstage: !covered,
            child: ExcludeFocus(
              excluding: !covered,
              child: Overlay(initialEntries: <OverlayEntry>[_lockEntry]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCover(BuildContext context) {
    if (!_mountedApp && _checking) {
      return const ColoredBox(color: Colors.white);
    }
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: !_active
            ? const Center(child: Icon(Icons.lock_outline, size: 36))
            : _buildLock(context),
      ),
    );
  }

  Widget _buildLock(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) =>
          SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
              minHeight:
                  (constraints.maxHeight - 48).clamp(0, double.infinity)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Icon(Icons.lock_outline, size: 36),
                  const SizedBox(height: 16),
                  Text(
                    _recovering ? 'Reset passcode' : 'My Budgeter',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 24),
                  if (_checking)
                    const LinearProgressIndicator()
                  else if (_storageError) ...<Widget>[
                    const Text('Could not read App Lock settings.'),
                    FilledButton(
                        onPressed: () {
                          setState(() => _checking = true);
                          _check(cold: true);
                        },
                        child: const Text('Retry')),
                  ] else ...<Widget>[
                    TextField(
                      controller: _code,
                      enabled: !_busy,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      keyboardType: _recovering
                          ? TextInputType.text
                          : TextInputType.number,
                      inputFormatters: _recovering
                          ? null
                          : <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                      decoration: InputDecoration(
                          labelText:
                              _recovering ? 'Recovery code' : 'Passcode'),
                      onSubmitted: _recovering ? null : (_) => _unlock(),
                    ),
                    if (_recovering) ...<Widget>[
                      const SizedBox(height: 12),
                      PasscodeField(
                          label: 'New passcode',
                          controller: _replacement,
                          enabled: !_busy),
                      const SizedBox(height: 12),
                      PasscodeField(
                          label: 'Confirm new passcode',
                          controller: _confirmation,
                          enabled: !_busy),
                    ],
                    if (_error != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Semantics(
                          liveRegion: true,
                          child: Text(_error!,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error))),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                        onPressed: _busy ? null : () => _unlock(),
                        child:
                            Text(_recovering ? 'Reset and unlock' : 'Unlock')),
                    if (!_recovering &&
                        (_options?.biometrics ?? false)) ...<Widget>[
                      const SizedBox(height: 12),
                      OutlinedButton(
                          onPressed:
                              _busy ? null : () => _unlock(biometric: true),
                          child: const Text('Unlock with biometrics')),
                    ],
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () {
                              _code.clear();
                              _replacement.clear();
                              _confirmation.clear();
                              setState(() {
                                _recovering = !_recovering;
                                _error = null;
                              });
                            },
                      child: Text(
                          _recovering ? 'Use passcode' : 'Forgot passcode?'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lockEntry.remove();
    _lockEntry.dispose();
    _code.dispose();
    _replacement.dispose();
    _confirmation.dispose();
    super.dispose();
  }
}

class PasscodeField extends StatelessWidget {
  const PasscodeField({
    super.key,
    required this.label,
    required this.controller,
    required this.enabled,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        enabled: enabled,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        keyboardType: TextInputType.number,
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ],
        decoration: InputDecoration(labelText: label),
      );
}
