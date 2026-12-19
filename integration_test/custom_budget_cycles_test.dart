import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mybudget/constant/db_keys.dart';
import 'package:mybudget/controller/home_controller.dart';
import 'package:mybudget/controller/initial_controller.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/budget_cycle.dart';
import 'package:mybudget/model/settings.dart';
import 'package:mybudget/model/transaction.dart';
import 'package:mybudget/model/user.dart';
import 'package:mybudget/provider/settings_provider.dart';
import 'package:mybudget/provider/user_provider.dart';
import 'package:mybudget/repository/acount_repository.dart';
import 'package:mybudget/repository/budget_cycle_repository.dart';
import 'package:mybudget/repository/settings_repository.dart';
import 'package:mybudget/repository/transaction_repository.dart';
import 'package:mybudget/resources/local_db.dart';
import 'package:mybudget/routes.dart';
import 'package:mybudget/view/screen/home_screen.dart';
import 'package:mybudget/view/widget/summary_totals.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('rollover catches up once and dates entries into their cycle',
      (WidgetTester tester) async {
    final Directory directory = await Directory.systemTemp.createTemp('cycles');
    final LocalDB local = LocalDB();
    await local.initialize(databasePath: '${directory.path}/budget.db');
    addTearDown(() async {
      budgetCycles = BudgetCycleSchedule();
      await local.db.close();
      await directory.delete(recursive: true);
    });
    final DateTime now = DateTime.now();
    final DateTime end = DateTime(now.year, now.month - 2);
    final DateTime lastDay = dayBefore(end);
    final User user = User.factory();
    final Settings settings = Settings(
      settingsId: 'settings',
      user: user,
      refreshDate: lastDay,
    );
    await SettingsRepository().upsert(settings);
    final AccountRepository accounts = AccountRepository();
    await accounts.upsert(Account(
      accountId: 'series',
      title: 'Rent',
      summaryId: budgetCycles.at(lastDay).id,
      userId: user.userId,
      budget: 100,
      expense: 100,
      income: 55,
      autoDeduct: true,
      budgetAlertPercent: 80,
      createdAt: lastDay,
      updatedAT: lastDay,
    ));
    final BudgetCycleRepository cycles = BudgetCycleRepository();
    await cycles.schedule(lastDay, 15);
    await cycles.schedule(lastDay, 1);
    expect(budgetCycles.pending(lastDay), isNull);
    await cycles.schedule(lastDay, 15);
    await cycles.reload();
    final InitialController controller = InitialController()
      ..user = user
      ..initRepositories();
    final DateTime through = DateTime(end.year, end.month + 1, 20);
    await controller.initAccountRefresher(through, settings);
    await controller.initAccountRefresher(through, settings);
    expect(await accounts.getAccounts(), hasLength(4));
    final List<Transaction> rolled =
        await TransactionRepository().getTransactions();
    expect(rolled, hasLength(3));
    final DateTime firstRegular = DateTime(end.year, end.month, 15);
    expect(rolled.map((Transaction item) => item.date), contains(firstRegular));
    final Account current =
        (await accounts.getAccountsForMonth(through)).single;
    expect(current.income, 0);
    expect(current.budgetAlertPercent, 80);
    expect((await accounts.getAccount('series'))?.income, 55);

    await TransactionRepository().recordEntry(
      Transaction(
        transactionID: 'backdated',
        userID: user.userId,
        accountID: current.accountId,
        remarks: 'Backdated',
        amount: 20,
        transactionType: 'expense',
        date: firstRegular,
      ),
      current,
      null,
    );
    final Account regular =
        (await accounts.getAccountsForMonth(firstRegular)).single;
    expect(regular.expense, 120);
    expect((await accounts.getAccount(current.accountId))?.expense, 100);
    final List<Map<String, Object?>> rows = await local.db.query(
      DBKey.TRANSACTION,
      where: 'transaction_id = ?',
      whereArgs: <String>['backdated'],
    );
    expect(rows.single['account_id'], regular.accountId);

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put(UserProvider(user));
    Get.put(SettingsProvider(settings));
    addTearDown(Get.reset);
    await tester.pumpWidget(GetMaterialApp(
        home: HomeScreen(), onGenerateRoute: Routes.onGenerateRoute));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Previous cycle'));
    await tester.pumpAndSettle();
    expect(find.text(budgetCycles.at(firstRegular).label), findsOneWidget);
    await tester.tap(find.text('Next cycle'));
    await tester.pumpAndSettle();
    expect(find.text('My Budgeter'), findsOneWidget);
    await tester.tap(find.text('Previous cycle'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Current cycle'));
    await tester.pumpAndSettle();
    expect(find.text('My Budgeter'), findsOneWidget);
    await controller.initAccountRefresher(now, settings);
    final Account active = (await accounts.getAccountsForMonth(now)).single;
    final TransactionRepository entries = TransactionRepository();
    await entries.recordEntry(
      Transaction(
        transactionID: 'active-income',
        userID: user.userId,
        accountID: active.accountId,
        remarks: 'Current cycle income',
        amount: 30,
        transactionType: 'income',
        date: budgetCycles.at(now).start,
      ),
      active,
      null,
    );
    await entries.upsert(Transaction(
      transactionID: 'unrelated',
      userID: user.userId,
      accountID: 'different-budget',
      remarks: 'Unrelated income',
      amount: 40,
      transactionType: 'income',
      date: now,
    ));
    await Get.find<HomeController>().reloadMonthlySummaries();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Budget account actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View transactions'));
    await tester.pumpAndSettle();
    expect(find.text('Current cycle income'), findsOneWidget);
    expect(
      tester
          .widget<SummaryTotals>(
              find.widgetWithText(SummaryTotals, 'Total income'))
          .totals,
      <(String, double)>[('Total income', 30), ('Total expenses', 100)],
    );
    expect(find.text('Backdated'), findsNothing);
    expect(find.text('Unrelated income'), findsNothing);
    expect(find.text(budgetCycles.at(now).label), findsOneWidget);
    await tester.tap(find.text('Last cycle'));
    await tester.pumpAndSettle();
    expect(
        find.text(budgetCycles.at(dayBefore(budgetCycles.at(now).start)).label),
        findsOneWidget);
    expect(find.text('Current cycle income'), findsNothing);
    await tester.tap(find.text('Last 30 days'));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Last 30 days'))
            .selected,
        isTrue);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Current cycle'));
    await tester.pumpAndSettle();
    final MaterialLocalizations localizations = MaterialLocalizations.of(
      tester.element(find.text('Date range')),
    );
    final DateTime activeStart = budgetCycles.at(now).start;
    await tester.tap(find.text('Date range'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(localizations.inputDateModeButtonLabel));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0),
        localizations.formatCompactDate(firstRegular));
    await tester.enterText(find.byType(TextField).at(1),
        localizations.formatCompactDate(activeStart));
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    final int cyclesInRange = (activeStart.year - firstRegular.year) * 12 +
        activeStart.month -
        firstRegular.month +
        1;
    expect(
      tester
          .widget<SummaryTotals>(
              find.widgetWithText(SummaryTotals, 'Total income'))
          .totals,
      <(String, double)>[
        ('Total income', 30),
        ('Total expenses', cyclesInRange * 100.0 + 20),
      ],
    );
    expect(find.text('Unrelated income'), findsNothing);
    expect(find.text('Current cycle'), findsOneWidget);
    await tester.tap(find.text('Current cycle income'));
    await tester.pumpAndSettle();
    expect(find.text('View Transaction'), findsOneWidget);
    expect(find.text('Budget account'), findsOneWidget);
    expect(find.text('Remarks'), findsOneWidget);
    await tester.ensureVisible(find.text('Edit'));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    final Finder amount = find.byWidgetPredicate(
      (Widget widget) =>
          widget is TextField && widget.decoration?.labelText == 'Amount',
    );
    await tester.ensureVisible(amount);
    await tester.enterText(amount, '500');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect((await entries.getTransaction('active-income'))?.amount, 30);
    expect(find.text('Current cycle income'), findsOneWidget);

    await tester.ensureVisible(find.text('Edit'));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(amount);
    await tester.enterText(amount, '45');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Update'));
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<ChoiceChip>(
                find.widgetWithText(ChoiceChip, 'Current cycle'))
            .selected,
        isFalse);
    expect(
      tester
          .widget<SummaryTotals>(
              find.widgetWithText(SummaryTotals, 'Total income'))
          .totals,
      <(String, double)>[
        ('Total income', 45),
        ('Total expenses', cyclesInRange * 100.0 + 20),
      ],
    );

    await tester.tap(find.text('Current cycle income'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Delete'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(find.text('Current cycle income'), findsNothing);
    expect(
        tester
            .widget<ChoiceChip>(
                find.widgetWithText(ChoiceChip, 'Current cycle'))
            .selected,
        isFalse);
    expect(
      tester
          .widget<SummaryTotals>(
              find.widgetWithText(SummaryTotals, 'Total income'))
          .totals,
      <(String, double)>[
        ('Total income', 0),
        ('Total expenses', cyclesInRange * 100.0 + 20),
      ],
    );
    await tester.tap(find.text('Current cycle'));
    await tester.pumpAndSettle();
    expect(find.text(budgetCycles.at(now).label), findsOneWidget);
    expect(
      tester
          .widget<SummaryTotals>(
              find.widgetWithText(SummaryTotals, 'Total income'))
          .totals,
      <(String, double)>[('Total income', 0), ('Total expenses', 100)],
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Budget account actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();
    expect(find.text('Budget Account'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Budget account actions'), findsOneWidget);
    expect(find.text('Budget Account'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
