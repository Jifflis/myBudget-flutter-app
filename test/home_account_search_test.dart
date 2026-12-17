import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mybudget/controller/home_controller.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/monthly_summary.dart';
import 'package:mybudget/view/screen/home_screen.dart';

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
