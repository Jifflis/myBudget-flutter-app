import 'package:flutter/widgets.dart';

import 'app_logger.dart';

class ScreenNavigationObserver extends NavigatorObserver {
  ScreenNavigationObserver({void Function(String) log = AppLogger.info})
      : _log = log;

  final void Function(String) _log;
  Route<dynamic>? _visibleScreen;

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    if (topRoute is! PageRoute<dynamic> ||
        identical(topRoute, _visibleScreen)) {
      return;
    }

    final Route<dynamic>? previousScreen = _visibleScreen;
    _visibleScreen = topRoute;
    final String destination = topRoute.settings.name ?? 'unnamed screen';
    if (previousScreen == null) {
      _log('Open screen $destination');
    } else {
      final String source = previousScreen.settings.name ?? 'unnamed screen';
      _log('Navigate from $source to $destination');
    }
  }
}
