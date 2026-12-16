import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mybudget/constant/db_keys.dart';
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
import 'package:mybudget/view/screen/home_screen.dart';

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

    Get.put(UserProvider(user));
    Get.put(SettingsProvider(settings));
    addTearDown(Get.reset);
    await tester.pumpWidget(GetMaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Previous cycle'));
    await tester.pumpAndSettle();
    expect(find.text(budgetCycles.at(firstRegular).label), findsOneWidget);
    await tester.tap(find.text('Next cycle'));
    await tester.pumpAndSettle();
    expect(find.text('My Budget'), findsOneWidget);
    await tester.tap(find.text('Previous cycle'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Current cycle'));
    await tester.pumpAndSettle();
    expect(find.text('My Budget'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
