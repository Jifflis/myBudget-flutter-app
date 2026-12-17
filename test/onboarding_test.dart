import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mybudget/controller/introduction_controller.dart';
import 'package:mybudget/model/currency.dart';
import 'package:mybudget/model/settings.dart';
import 'package:mybudget/model/user.dart';
import 'package:mybudget/provider/user_provider.dart';
import 'package:mybudget/repository/currency_repository.dart';
import 'package:mybudget/repository/settings_repository.dart';
import 'package:mybudget/view/screen/introduction_screen.dart';

class TestCurrencyRepository extends Fake implements CurrencyRepository {
  @override
  final UnmodifiableListView<Currency> currencyList =
      UnmodifiableListView<Currency>(<Currency>[
    Currency(name: 'PHP', currencyID: 'PHP'),
    Currency(name: 'USD', currencyID: 'USD'),
  ]);
}

class PendingSettingsRepository extends Fake implements SettingsRepository {
  final Completer<void> pendingSave = Completer<void>();
  Settings? attemptedSettings;

  @override
  Future<void> upsert(Settings settings) {
    attemptedSettings = settings;
    return pendingSave.future;
  }
}

void main() {
  testWidgets('onboarding scrolls and preserves currency after a save error',
      (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 300);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(Get.reset);

    final PendingSettingsRepository settings = PendingSettingsRepository();
    Get.put(UserProvider(User.factory()));
    final IntroductionController controller = Get.put(
      IntroductionController(TestCurrencyRepository(), settings),
    );
    controller.selectedCurrency = controller.currencyList
        .firstWhere((currency) => currency.name == 'USD');

    await tester.pumpWidget(MaterialApp(home: IntroductionScreen()));
    await tester.pumpAndSettle();

    final Finder appLockRow = find.widgetWithText(
      ListTile,
      'Set up App Lock',
    );
    expect(appLockRow, findsOneWidget);
    expect(tester.widget<ListTile>(appLockRow).onTap, isNotNull);
    expect(
      find.text(
          'Optional · Set a passcode. You can add biometrics in Settings.'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(find.text('Set up App Lock'), 80);
    await tester.tap(find.text('Set up App Lock'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('App Lock'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Continue'), 80);
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(settings.attemptedSettings?.currency?.name, 'USD');
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);

    settings.pendingSave.completeError(StateError('Write failed'));
    await tester.pumpAndSettle();

    expect(find.text('Could not save your setup. Please try again.'),
        findsOneWidget);
    expect(find.text('USD'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
  });
}
