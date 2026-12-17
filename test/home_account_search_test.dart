import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mybudget/controller/home_controller.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/monthly_summary.dart';
import 'package:mybudget/view/screen/home_screen.dart';
import 'package:mybudget/view/widget/budget_alert_fields.dart';

class SearchTestController extends GetxController implements HomeController {
  @override
  PageController pageController = PageController(initialPage: 1);

  @override
  final UnmodifiableListView<MonthlySummary> monthlyBudgetList =
      UnmodifiableListView<MonthlySummary>(<MonthlySummary>[
    MonthlySummary(monthlySummaryId: '02-2025'),
    MonthlySummary(
      monthlySummaryId: '01-2025',
      accountList: <Account>[
        Account(
            accountId: '1',
            summaryId: '01-2025',
            userId: '1',
            title: 'Groceries'),
        Account(
            accountId: '2', summaryId: '01-2025', userId: '1', title: 'Rent'),
      ],
    ),
  ]);

  @override
  String getCurrency() => '';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('account alert editor validates and saves the spending threshold',
      (WidgetTester tester) async {
    final List<int?> saved = <int?>[];
    final Account account = Account(
      accountId: '1',
      title: 'Groceries',
      summaryId: '01-2025',
      userId: '1',
      budgetAlertPercent: 80,
    );
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (BuildContext context) => Scaffold(
          body: TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => BudgetAlertDialog(
                account: account,
                save: (int? percent) async {
                  saved.add(percent);
                  return true;
                },
              ),
            ),
            child: const Text('Edit alert'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Edit alert'));
    await tester.pumpAndSettle();
    expect(find.text('80'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '101');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, isEmpty);
    expect(find.text('Enter a percentage from 1 to 100.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '75');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, <int?>[75]);

    await tester.tap(find.text('Edit alert'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, <int?>[75, null]);
  });

  testWidgets('account balance colors change at 20 percent and zero',
      (WidgetTester tester) async {
    final ThemeData theme = ThemeData.light();
    final Map<double, Color> expectedColors = <double, Color>{
      20.01: theme.colorScheme.primary,
      20: Colors.orange.shade900,
      0.01: Colors.orange.shade900,
      0: theme.colorScheme.error,
      -0.01: theme.colorScheme.error,
    };

    for (final MapEntry<double, Color> entry in expectedColors.entries) {
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: Scaffold(
          body: BudgetItem(
            budget: Account(
              accountId: '1',
              title: 'Groceries',
              summaryId: '01-2025',
              userId: '1',
              budget: 100,
              balance: entry.key,
            ),
            currency: 'PHP',
          ),
        ),
      ));
      final Text remaining = tester.widget<Text>(
        find.text('PHP ${entry.key.toStringAsFixed(2)} remaining'),
      );
      expect(remaining.style?.color, entry.value);
    }
  });

  testWidgets('Home app bar filters account names and restores the list',
      (WidgetTester tester) async {
    final SearchTestController controller = SearchTestController();
    Get.put<HomeController>(controller);
    addTearDown(() {
      Get.reset();
      controller.pageController.dispose();
    });

    await tester
        .pumpWidget(MaterialApp(home: PageViewer(controller: controller)));
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Rent'), findsOneWidget);

    await tester.tap(find.byTooltip('Search accounts'));
    await tester.pumpAndSettle();
    final Finder search = find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(TextField),
    );
    await tester.enterText(search, '  gROc  ');
    await tester.pumpAndSettle();
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Rent'), findsNothing);

    await tester.enterText(search, 'travel');
    await tester.pumpAndSettle();
    expect(find.text('No matching accounts.'), findsOneWidget);

    await tester.tap(find.byTooltip('Close account search'));
    await tester.pumpAndSettle();
    expect(search, findsNothing);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Rent'), findsOneWidget);
  });
}
