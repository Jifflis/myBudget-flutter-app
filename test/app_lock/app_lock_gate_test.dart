import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/app_lock/app_lock.dart';
import 'package:mybudget/app_lock/app_lock_gate.dart';

void main() {
  testWidgets('covers data during startup and on immediate background lock',
      (WidgetTester tester) async {
    final Completer<String?> firstRead = Completer<String?>();
    int reads = 0;
    final AppLock lock = AppLock(read: () async {
      if (reads++ == 0) {
        return firstRead.future;
      }
      return '{"passcode":"hash","recovery":"hash","seconds":0,'
          '"biometrics":false,"failures":0,"retryAt":0}';
    });

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(MaterialApp(
      builder: (_, Widget? child) => AppLockGate(lock: lock, child: child!),
      home: const Scaffold(body: Text('Budget records')),
    ));
    expect(find.text('Budget records'), findsNothing);
    firstRead.complete();
    await tester.pumpAndSettle();
    expect(find.text('Budget records'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('Budget records'), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Budget records'), findsNothing);
    expect(find.text('Forgot passcode?'), findsOneWidget);
  });
}
