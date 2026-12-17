import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/util/screen_navigation_observer.dart';

void main() {
  testWidgets('logs visible screen changes and ignores dialogs',
      (WidgetTester tester) async {
    final List<String> messages = <String>[];
    final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: key,
      navigatorObservers: <NavigatorObserver>[
        ScreenNavigationObserver(log: messages.add),
      ],
      home: const Scaffold(),
      routes: <String, WidgetBuilder>{
        '/details': (_) => const Scaffold(),
        '/settings': (_) => const Scaffold(),
      },
    ));

    final NavigatorState navigator = key.currentState!;
    unawaited(navigator.pushNamed<void>('/details', arguments: 'user data'));
    await tester.pumpAndSettle();

    unawaited(showDialog<void>(
      context: navigator.overlay!.context,
      builder: (_) => const AlertDialog(content: Text('Confirm')),
    ));
    await tester.pumpAndSettle();
    navigator.pop();
    await tester.pumpAndSettle();

    unawaited(navigator.pushReplacementNamed<void, void>('/settings'));
    await tester.pumpAndSettle();
    navigator.pop();
    await tester.pumpAndSettle();

    expect(messages, <String>[
      'Open screen /',
      'Navigate from / to /details',
      'Navigate from /details to /settings',
      'Navigate from /settings to /',
    ]);
  });
}
