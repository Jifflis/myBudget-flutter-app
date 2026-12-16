import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/view/screen/settings_screen.dart';
import 'package:mybudget/view/widget/notification_setting.dart';

void main() {
  testWidgets('settings scroll on short screens and stay bounded on desktop',
      (WidgetTester tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 210);

    await tester.pumpWidget(MaterialApp(home: SettingsScreen()));
    await tester.scrollUntilVisible(find.text('Set Passcode'), 60);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(ListView)).width, 640);
    expect(tester.takeException(), isNull);
  });

  testWidgets('notification settings can recover from a failed read',
      (WidgetTester tester) async {
    bool failRead = true;
    bool enabled = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: NotificationSetting(
          title: 'Bill reminders',
          subtitle: 'Reminder schedule',
          isEnabled: () async {
            if (failRead) {
              throw StateError('Preferences unavailable');
            }
            return enabled;
          },
          setEnabled: (bool value) async => enabled = value,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Could not load this setting.'), findsOneWidget);

    failRead = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue);
  });
}
