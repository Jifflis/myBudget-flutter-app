import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mybudget/constant/db_keys.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/recurring_bill.dart';
import 'package:mybudget/model/user.dart';
import 'package:mybudget/repository/acount_repository.dart';
import 'package:mybudget/repository/recurring_bill_repository.dart';
import 'package:mybudget/repository/transaction_repository.dart';
import 'package:mybudget/resources/local_db.dart';
import 'package:mybudget/util/id_util.dart';
import 'package:mybudget/view/screen/recurring_bills_screen.dart';
import 'package:mybudget/model/monthly_summary.dart';
import 'package:mybudget/provider/user_provider.dart';
import 'package:mybudget/repository/monthly_repository.dart';
import 'package:mybudget/routes.dart';
import 'package:mybudget/view/screen/main_screen.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'an existing database gains recurring bills without losing budgets',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('bills_migration');
    final String path = '${directory.path}/budget.db';
    final Database legacy = await openDatabase(path, version: 3,
        onCreate: (Database db, int version) async {
      await db.execute('''
        CREATE TABLE ${DBKey.ACCOUNT} (
          ${DBKey.ACCOUNT_ID} TEXT PRIMARY KEY,
          ${DBKey.TITLE} TEXT,
          ${DBKey.MONTHLY_SUMMARY_ID} TEXT,
          ${DBKey.AUTO_DEDUCT} INTEGER
        )
        ''');
      await db
          .execute('CREATE TABLE ${DBKey.SETTINGS} (id INTEGER PRIMARY KEY)');
      await db.execute('''
        CREATE TABLE ${DBKey.TRANSACTION} (
          ${DBKey.TRANSACTION_ID} TEXT PRIMARY KEY,
          ${DBKey.ACCOUNT_ID} TEXT,
          ${DBKey.TRANSACTION_TYPE} TEXT,
          ${DBKey.AMOUNT} REAL,
          ${DBKey.TRANSACTION_DATE} TEXT,
          ${DBKey.UPDATED_AT} TEXT
        )
        ''');
      await db.insert(DBKey.ACCOUNT, <String, Object>{
        DBKey.ACCOUNT_ID: 'existing',
        DBKey.MONTHLY_SUMMARY_ID: monthlySummaryID(),
        DBKey.AUTO_DEDUCT: 1,
      });
    });
    await legacy.close();
    final LocalDB local = LocalDB();
    addTearDown(() async {
      await local.db.close();
      await directory.delete(recursive: true);
    });

    expect(await local.initialize(databasePath: path), isFalse);
    final Map<String, Object?> account =
        (await local.db.query(DBKey.ACCOUNT)).single;
    expect(account[DBKey.BUDGET_SERIES_ID], 'existing');
    expect(account[DBKey.AUTO_DEDUCT], 1);
    expect(await RecurringBillRepository(local.db).list(), isEmpty);
  });

  testWidgets(
      'add and pay a recurring bill once, then keep its next due date after reopening',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('bills_workflow');
    final String path = '${directory.path}/budget.db';
    final LocalDB local = LocalDB();
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    await local.initialize(databasePath: path);
    addTearDown(() async {
      await local.db.close();
      await directory.delete(recursive: true);
    });
    final AccountRepository accounts = AccountRepository();
    final TransactionRepository transactions = TransactionRepository();
    final RecurringBillRepository bills = RecurringBillRepository(local.db);
    final Account budget = Account(
      accountId: 'housing',
      title: 'Housing',
      summaryId: monthlySummaryID(date: today),
      userId: 'local-user',
      budget: 500,
      balance: 500,
    );
    final Account automatic = Account(
      accountId: 'utilities',
      title: 'Utilities',
      summaryId: budget.summaryId,
      userId: budget.userId,
      autoDeduct: true,
    );
    await accounts.upsert(budget);
    await accounts.upsert(automatic);
    await accounts.upsert(Account(
      accountId: 'food',
      title: 'Food',
      summaryId: budget.summaryId,
      userId: budget.userId,
    ));
    expect(
        (await bills.availableBudgets())
            .map((Account account) => account.title),
        <String>['Food', 'Housing']);

    await tester
        .pumpWidget(MaterialApp(home: RecurringBillsScreen(currency: 'USD')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add bill'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Bill name'), 'Rent');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Estimated amount'), '150');
    final Finder budgetField =
        find.widgetWithText(TextFormField, 'Budget account');
    await tester.enterText(budgetField, 'utilities');
    await tester.pumpAndSettle();
    expect(find.text('Utilities'), findsNothing);
    expect(find.text('No matching budget accounts.'), findsOneWidget);
    await tester.tap(find.text('Save bill'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a budget account from the suggestions'),
        findsOneWidget);
    await tester.ensureVisible(budgetField);
    await tester.tap(budgetField);
    await tester.pump();
    await tester.enterText(budgetField, '  OUS  ');
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(budgetField).controller!.text.trim(),
        'OUS');
    expect(find.text('Food'), findsNothing);
    await tester.ensureVisible(find.text('Housing'));
    await tester.tap(find.text('Housing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save bill'));
    await tester.pumpAndSettle();

    final RecurringBill bill = (await bills.list()).single;
    expect(bill.budgetSeriesId, budget.budgetSeriesId);
    expect(bill.nextDue, today);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Housing'), findsOneWidget);
    Get.put(UserProvider(User(userId: budget.userId)));
    addTearDown(Get.reset);
    await MonthlySummaryRepository().upsert(MonthlySummary(
      monthlySummaryId: budget.summaryId,
      userId: budget.userId,
      year: today.year,
      month: today.month,
    ));
    await tester.pumpWidget(GetMaterialApp(
      home: MainScreen(),
      navigatorKey: Routes.rootNavigatorKey,
      onGenerateRoute: Routes.onGenerateRoute,
    ));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Tab, 'Regular'), findsOneWidget);
    expect(find.text('Rent'), findsNothing);
    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();
    expect(find.text('Recurring bills'), findsOneWidget);
    expect(find.text('Rent'), findsOneWidget);
    expect(find.text('Due today'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Regular'), findsNothing);

    expect(find.text('Edit amount'), findsOneWidget);
    expect(find.text('Skip installment'), findsOneWidget);
    await tester.tap(find.text('Edit amount'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mark as paid'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '155');
    await tester.tap(find.widgetWithText(FilledButton, 'Record payment'));
    await tester.pumpAndSettle();
    expect(find.text('Payment recorded.'), findsOneWidget);
    expect(find.text('Mark as paid'), findsNothing);
    expect(find.text('Rent'), findsNothing);
    expect(find.textContaining('No bills due through'), findsOneWidget);

    await tester.tap(find.text('Paid'));
    await tester.pumpAndSettle();
    expect(find.text('Rent'), findsOneWidget);
    await tester.ensureVisible(find.text('Schedules'));
    await tester.tap(find.text('Schedules'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    expect((await bills.list()).single.paused, isTrue);
    await tester.tap(find.text('Paid'));
    await tester.pumpAndSettle();
    expect(find.text('Rent'), findsOneWidget);
    await tester.ensureVisible(find.text('Paused'));
    await tester.tap(find.text('Paused'));
    await tester.pumpAndSettle();
    expect(find.text('Rent'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect((await bills.list()).single.paused, isFalse);

    expect(
        await bills.recordPayment(
          billId: bill.id,
          due: today,
          amount: 155,
          paymentDate: today,
        ),
        isFalse);
    expect(await transactions.getTransactions(), hasLength(1));
    expect((await accounts.getAccount(budget.accountId))!.balance, 345);
    expect(await bills.conflictsWithAutoDeduction(budget), isTrue);
    budget.autoDeduct = true;
    await expectLater(
        accounts.upsert(budget), throwsA(isA<DatabaseException>()));

    final DateTime nextMonth = DateTime(today.year, today.month + 1);
    await accounts.monthlyRefresh(
      budget.summaryId,
      monthlySummaryID(date: nextMonth),
      User(userId: budget.userId),
      transactions,
    );
    await accounts.monthlyRefresh(
      budget.summaryId,
      monthlySummaryID(date: nextMonth),
      User(userId: budget.userId),
      transactions,
    );
    final List<Account> copies = (await accounts.getAccounts())
        .where((Account account) =>
            account.summaryId == monthlySummaryID(date: nextMonth))
        .toList();
    expect(copies, hasLength(3));
    expect(
        copies.any((Account account) =>
            account.budgetSeriesId == bill.budgetSeriesId &&
            account.accountId != budget.accountId),
        isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await local.db.close();
    await local.initialize(databasePath: path);
    final RecurringBillRepository reopened = RecurringBillRepository(local.db);
    final RecurringBill next = (await reopened.list()).single;
    expect(monthlySummaryID(date: next.nextDue),
        monthlySummaryID(date: nextMonth));
    expect(
        await reopened.recordPayment(
          billId: bill.id,
          due: today,
          amount: 155,
          paymentDate: today,
        ),
        isFalse);

    await reopened.save(RecurringBill(
      id: 'overdue-internet',
      budgetSeriesId: budget.budgetSeriesId,
      name: 'Internet',
      amount: 30,
      firstDue: DateTime(today.year, today.month, today.day - 1),
    ));
    for (final (name, days) in <(String, int)>[
      ('Earlier alphabetically', 5),
      ('Sooner bill', 1),
    ]) {
      await reopened.save(RecurringBill(
        id: name,
        budgetSeriesId: budget.budgetSeriesId,
        name: name,
        amount: 20,
        firstDue: DateTime(today.year, today.month, today.day + days),
      ));
    }
    await tester
        .pumpWidget(MaterialApp(home: RecurringBillsScreen(currency: 'USD')));
    await tester.pumpAndSettle();
    expect(find.text('Internet'), findsOneWidget);
    expect(find.text('1 day overdue'), findsOneWidget);
    expect(find.text('Rent'), findsNothing);
    await tester.tap(find.text('Upcoming'));
    await tester.pumpAndSettle();
    expect(find.text('1 day left'), findsOneWidget);
    expect(find.text('5 days left'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Sooner bill')).dy,
      lessThan(tester.getTopLeft(find.text('Earlier alphabetically')).dy),
    );
    expect(find.text('Rent'), findsNothing);
    expect(
        find.text('Internet'), today.day == 1 ? findsOneWidget : findsNothing);
    await tester.tap(find.text('Paid'));
    await tester.pumpAndSettle();
    expect(find.text('Rent'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
