import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:simple_app_logger/simple_app_logger.dart';

// ignore: avoid_classes_with_only_static_members
abstract final class AppLogger {
  static bool _enabled = false;

  static Future<void> initialize() async {
    const String key = String.fromEnvironment('APP_LOGGER_API_KEY');
    if (kIsWeb || key.trim().isEmpty) {
      return;
    }

    try {
      await SimpleAppLogger.init(key: key.trim());
      _enabled = SimpleAppLogger.isInit;
    } catch (_) {
      developer.log('App logger initialization failed', name: 'My Budget');
    }
  }

  static void info(String message, {String action = ''}) {
    if (_enabled) {
      unawaited(_write(() => SimpleAppLogger.info(message, action: action)));
    } else {
      developer.log(message, name: 'My Budget');
    }
  }

  static void error(String message) {
    if (_enabled) {
      unawaited(_write(() => SimpleAppLogger.error(message)));
    } else {
      developer.log(message, name: 'My Budget', level: 1000);
    }
  }

  static Future<void> _write(Future<void> Function() write) async {
    try {
      await write();
    } catch (_) {
      developer.log('App logger write failed', name: 'My Budget');
    }
  }

  // FutureBuilder consumes errors. Report them once when the operation fails.
  static Future<T> load<T>(
    String failureMessage,
    Future<T> Function() operation,
  ) async {
    try {
      return await operation();
    } catch (_) {
      error(failureMessage);
      rethrow;
    }
  }
}
