import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/intl.dart';
import 'package:mybudget/enum/transaction_type.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/currency.dart';
import 'package:mybudget/model/settings.dart';
import 'package:mybudget/model/transaction.dart' as model;
import 'package:mybudget/model/user.dart';
import 'package:mybudget/provider/settings_provider.dart';
import 'package:mybudget/provider/user_provider.dart';
import 'package:mybudget/repository/acount_repository.dart';
import 'package:mybudget/repository/settings_repository.dart';
import 'package:mybudget/repository/transaction_repository.dart';
import 'package:mybudget/repository/user_repository.dart';
import 'package:mybudget/resources/local_db.dart';
import 'package:mybudget/routes.dart';
import 'package:mybudget/util/id_util.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'duplicate an expense, remember its budget, and honor explicit selection',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('quick_entry');
    final LocalDB local = LocalDB();
    await local.initialize(databasePath: '${directory.path}/budget.db');
    addTearDown(() async {
      Get.reset();
      await local.db.close();
      await directory.delete(recursive: true);
    });

    final User user = User.factory();
    await UserRepository().upsert(user);
    Get.put(UserProvider(user));
    final Settings settings = Settings(
      settingsId: 'quick-entry-settings',
      firstInstall: false,
      currency: Currency(currencyID: 'USD', name: 'USD'),
      user: user,
    );
    await SettingsRepository().upsert(settings);
    final SettingsProvider provider = Get.put(SettingsProvider(settings));

    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final DateTime previousMonth = DateTime(today.year, today.month - 1, 15);
    final AccountRepository accounts = AccountRepository();
    final Account oldGroceries = Account(
      accountId: 'previous-groceries',
      budgetSeriesId: 'groceries',
      title: 'Groceries last month',
      summaryId: monthlySummaryID(date: previousMonth),
      userId: user.userId,
      budget: 200,
      balance: 175,
      expense: 25,
    );
    final Account groceries = Account(
      accountId: 'current-groceries',
      budgetSeriesId: 'groceries',
      title: 'Groceries',
      summaryId: monthlySummaryID(date: today),
      userId: user.userId,
      budget: 200,
      balance: 200,
    );
    final Account transport = Account(
      accountId: 'transport',
      title: 'Transport',
      summaryId: groceries.summaryId,
      userId: user.userId,
      budget: 100,
      balance: 100,
    );
    await accounts.upsert(oldGroceries);
    await accounts.upsert(groceries);
    await accounts.upsert(transport);

    final TransactionRepository transactions = TransactionRepository();
    await transactions.upsert(model.Transaction(
      transactionID: 'original-grocery-expense',
      userID: user.userId,
      accountID: oldGroceries.accountId,
      remarks: 'Weekly shop',
      amount: 25,
      transactionType: TransactionType.expense.valueString,
      date: previousMonth,
    ));
    final model.Transaction original =
        (await transactions.getTransaction('original-grocery-expense'))!;

    await tester.pumpWidget(GetMaterialApp(
      navigatorKey: Routes.rootNavigatorKey,
      onGenerateRoute: Routes.onGenerateRoute,
      home: const Scaffold(body: Text('Test home')),
    ));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Routes.pushNamed(Routes.SCREEN_VIEW_TRANSACTION, arguments: original);
    await tester.pumpAndSettle();
    expect(find.text('Budget account'), findsOneWidget);
    expect(find.text('Groceries last month'), findsOneWidget);
    await tester.ensureVisible(find.text('Edit'));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    final Finder originalDate =
        find.text(DateFormat.yMMMd().format(previousMonth));
    await tester.ensureVisible(originalDate);
    await tester.tap(originalDate);
    await tester.pumpAndSettle();
    expect(find.text('Transaction date'), findsOneWidget);
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Duplicate'));
    await tester.tap(find.text('Duplicate'));
    await tester.pumpAndSettle();

    expect(find.text('Duplicate Transaction'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Weekly shop'), findsOneWidget);
    expect(find.text('25.00'), findsOneWidget);
    final Finder date = find.text(DateFormat.yMMMd().format(today));
    expect(date, findsOneWidget);
    final Finder budget = find.byType(DropdownButtonFormField<Account>);
    expect(
        tester.getTopLeft(date).dy, greaterThan(tester.getTopLeft(budget).dy));
    expect(find.text('Save').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SegmentedButton<TransactionType>>(
              find.byType(SegmentedButton<TransactionType>))
          .selected,
      <TransactionType>{TransactionType.income},
    );
    await tester.tap(find.text('Expense'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1050, 760);
    await tester.pumpAndSettle();
    expect(
        tester.getTopLeft(date).dx, greaterThan(tester.getTopRight(budget).dx));
    expect(tester.takeException(), isNull);
    await tester.tap(date);
    await tester.pumpAndSettle();
    expect(find.text('Transaction date'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    final Finder amount = find.widgetWithText(TextFormField, '25.00');
    await tester.ensureVisible(amount);
    await tester.enterText(amount, '32.50');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Transaction added'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    final List<model.Transaction> records =
        await transactions.getTransactions();
    final model.Transaction storedOriginal = records.singleWhere(
        (model.Transaction entry) =>
            entry.transactionID == original.transactionID);
    final model.Transaction copy = records.singleWhere(
        (model.Transaction entry) =>
            entry.transactionID != original.transactionID);
    expect(storedOriginal.amount, 25);
    expect(storedOriginal.date, previousMonth);
    expect(storedOriginal.accountID, oldGroceries.accountId);
    expect(copy.amount, 32.50);
    expect(DateUtils.dateOnly(copy.date!), today);
    expect(copy.accountID, groceries.accountId);
    expect(copy.transactionType, TransactionType.expense.valueString);
    expect(copy.remarks, original.remarks);
    expect((await accounts.getAccount(groceries.accountId))!.balance, 167.50);

    provider.settings = (await SettingsRepository().getSettings())!;
    expect(provider.settings.lastTransactionBudgetSeriesId,
        groceries.budgetSeriesId);
    Routes.pop();
    Routes.pushNamed(Routes.SCREEN_ADD_TRANSACTION);
    await tester.pumpAndSettle();
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Weekly shop'), findsNothing);

    Routes.pop();
    await tester.pumpAndSettle();
    Routes.pushNamed(Routes.SCREEN_ADD_TRANSACTION, arguments: transport);
    await tester.pumpAndSettle();
    expect(find.text('Transport'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
