import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/view/screen/settings_screen.dart';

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
}
