import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mybudget/util/app_logger.dart';
import 'package:pointycastle/export.dart';

typedef LockOptions = ({int secondsAway, bool biometrics});

class AppLock {
  AppLock({
    Future<String?> Function()? read,
    Future<void> Function(String?)? write,
    DateTime Function()? now,
  })  : _read = read ?? _readSecure,
        _write = write ?? _writeSecure,
        _now = now ?? DateTime.now;

  static const String _key = 'my_budget_app_lock_v1';
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions:
        IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device),
    mOptions: MacOsOptions(useDataProtectionKeyChain: false),
  );

  static Future<String?> _readSecure() => _storage.read(key: _key);

  static Future<void> _writeSecure(String? value) => value == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: value);

  static bool get supported =>
      !kIsWeb &&
      <TargetPlatform>{
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform);

  final Future<String?> Function() _read;
  final Future<void> Function(String?) _write;
  final DateTime Function() _now;
  final LocalAuthentication _localAuth = LocalAuthentication();
  Future<void> _queue = Future<void>.value();

  static bool validPasscode(String value) =>
      RegExp(r'^[0-9]{6}$').hasMatch(value);

  static String newRecoveryCode() => _randomBytes(16)
      .map((int byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join()
      .toUpperCase()
      .replaceAllMapped(RegExp(r'.{4}(?!$)'), (Match match) => '${match[0]}-');

  static Uint8List _randomBytes(int count) {
    final Random random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(count, (_) => random.nextInt(256)),
    );
  }

  static String _normalizeRecovery(String code) =>
      code.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();

  Future<Map<String, dynamic>?> _load() async {
    final String? json = await _read();
    if (json == null) {
      return null;
    }
    final Map<String, dynamic> state = jsonDecode(json) as Map<String, dynamic>;
    if (state['passcode'] is! String ||
        state['recovery'] is! String ||
        state['seconds'] is! int ||
        state['biometrics'] is! bool ||
        state['failures'] is! int ||
        state['retryAt'] is! int) {
      throw const FormatException('Invalid app lock storage');
    }
    return state;
  }

  Future<LockOptions?> options() async {
    final Map<String, dynamic>? state = await _load();
    return state == null
        ? null
        : (
            secondsAway: state['seconds'] as int,
            biometrics: state['biometrics'] as bool
          );
  }

  Future<bool> hasBiometrics() async {
    try {
      return (await _localAuth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      AppLogger.error('Biometric availability check failed');
      return false;
    }
  }

  Future<bool> authenticateBiometrics() async {
    try {
      return await _localAuth
          .authenticate(
        localizedReason: 'Unlock or enable biometric access to My Budgeter',
        options: const AuthenticationOptions(biometricOnly: true),
      )
          .timeout(
        const Duration(seconds: 60),
        onTimeout: () async {
          AppLogger.error('Biometric authentication timed out');
          await _localAuth.stopAuthentication().timeout(
                const Duration(seconds: 2),
              );
          return false;
        },
      );
    } catch (_) {
      AppLogger.error('Biometric authentication failed');
      return false;
    }
  }

  Future<void> enable(String passcode, String recovery, LockOptions options) =>
      _serialize(() async {
        _checkPasscode(passcode);
        if (await _load() != null) {
          throw StateError('App lock is already enabled');
        }
        final String normalized = _normalizeRecovery(recovery);
        if (!RegExp(r'^[A-F0-9]{32}$').hasMatch(normalized)) {
          throw const FormatException('Invalid recovery code');
        }
        await _write(jsonEncode(<String, dynamic>{
          'passcode': await _createVerifier(passcode),
          'recovery': await _createVerifier(normalized),
          'seconds': options.secondsAway,
          'biometrics': options.biometrics,
          'failures': 0,
          'retryAt': 0,
        }));
        AppLogger.info('App lock enabled', action: 'enable_applock');
      });

  Future<void> unlock(String passcode) => _authenticate(passcode);

  Future<void> verifyPasscode(String passcode) => _serialize(() async {
        _checkPasscode(passcode);
        final Map<String, dynamic>? state = await _load();
        if (state == null) {
          throw StateError('App lock is unavailable');
        }
        final int now = _now().millisecondsSinceEpoch;
        final int retryAt = state['retryAt'] as int;
        if (retryAt > now) {
          throw LockAttemptException(
              'Try again in ${(retryAt - now + 999) ~/ 1000} seconds.');
        }
        final bool correct =
            await _matches(passcode, state['passcode'] as String);
        if (!correct) {
          final int failures = (state['failures'] as int) + 1;
          final int wait = failures < 5 ? 0 : min(300, 30 * (failures - 4));
          state['failures'] = failures;
          state['retryAt'] = now + wait * 1000;
          await _write(jsonEncode(state));
          throw LockAttemptException(wait == 0
              ? 'That code did not match.'
              : 'Try again in $wait seconds.');
        }
        state['failures'] = 0;
        state['retryAt'] = 0;
        await _write(jsonEncode(state));
      });

  Future<void> update(
    String current,
    LockOptions options, {
    String? newPasscode,
  }) =>
      _authenticate(current, replacement: newPasscode, options: options);

  Future<void> remove(String current) => _authenticate(current, remove: true);

  Future<void> recover(String recovery, String newPasscode) => _authenticate(
        _normalizeRecovery(recovery),
        recovery: true,
        replacement: newPasscode,
      );

  Future<void> _authenticate(
    String value, {
    bool recovery = false,
    String? replacement,
    LockOptions? options,
    bool remove = false,
  }) =>
      _serialize(() async {
        if (replacement != null) {
          _checkPasscode(replacement);
        }
        final Map<String, dynamic>? state = await _load();
        if (state == null) {
          throw StateError('App lock is unavailable');
        }
        final int now = _now().millisecondsSinceEpoch;
        final int retryAt = state['retryAt'] as int;
        if (retryAt > now) {
          throw LockAttemptException(
              'Try again in ${(retryAt - now + 999) ~/ 1000} seconds.');
        }

        final String verifier =
            state[recovery ? 'recovery' : 'passcode'] as String;
        final bool correct = await _matches(value, verifier);
        if (!correct) {
          final int failures = (state['failures'] as int) + 1;
          final int wait = failures < 5 ? 0 : min(300, 30 * (failures - 4));
          state['failures'] = failures;
          state['retryAt'] = now + wait * 1000;
          await _write(jsonEncode(state));
          throw LockAttemptException(
            wait == 0
                ? 'That code did not match.'
                : 'Try again in $wait seconds.',
          );
        }
        if (remove) {
          await _write(null);
          return;
        }
        if (replacement != null) {
          state['passcode'] = await _createVerifier(replacement);
        }
        if (options != null) {
          state['seconds'] = options.secondsAway;
          state['biometrics'] = options.biometrics;
        }
        state['failures'] = 0;
        state['retryAt'] = 0;
        await _write(jsonEncode(state));
      });

  static void _checkPasscode(String value) {
    if (!validPasscode(value)) {
      throw const FormatException('Enter a six-digit passcode.');
    }
  }

  Future<void> _serialize(Future<void> Function() action) {
    final Future<void> result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  static Future<String> _createVerifier(String value) async {
    final Uint8List salt = _randomBytes(16);
    final Uint8List hash = await compute(_derive, (value, salt));
    return '${base64Encode(salt)}.${base64Encode(hash)}';
  }

  static Future<bool> _matches(String value, String verifier) async {
    final List<String> parts = verifier.split('.');
    final Uint8List expected = base64Decode(parts[1]);
    final Uint8List actual =
        await compute(_derive, (value, base64Decode(parts[0])));
    if (expected.length != actual.length) {
      return false;
    }
    int difference = 0;
    for (int i = 0; i < actual.length; i++) {
      difference |= expected[i] ^ actual[i];
    }
    return difference == 0;
  }
}

Uint8List _derive((String, Uint8List) input) {
  final PBKDF2KeyDerivator derivator =
      PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
        ..init(Pbkdf2Parameters(input.$2, 600000, 32));
  return derivator.process(Uint8List.fromList(utf8.encode(input.$1)));
}

class LockAttemptException implements Exception {
  const LockAttemptException(this.message);

  final String message;
}

final AppLock appLock = AppLock();
