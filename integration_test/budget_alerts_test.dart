import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mybudget/constant/db_keys.dart';
import 'package:mybudget/controller/add_budget_controller.dart';
import 'package:mybudget/controller/view_budget_controller.dart';
import 'package:mybudget/controller/view_transaction_controller.dart';
import 'package:mybudget/enum/transaction_type.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/settings.dart';
import 'package:mybudget/model/transaction.dart' as model;
import 'package:mybudget/model/user.dart';
import 'package:mybudget/notification/bill_reminder_service.dart';
import 'package:mybudget/notification/budget_alert_notification_service.dart';
import 'package:mybudget/notification/local_notifications.dart';
import 'package:mybudget/notification/notification_preferences.dart';
import 'package:mybudget/provider/settings_provider.dart';
import 'package:mybudget/provider/user_provider.dart';
import 'package:mybudget/repository/acount_repository.dart';
import 'package:mybudget/repository/transaction_repository.dart';
import 'package:mybudget/resources/local_db.dart';
import 'package:mybudget/resources/local_provider.dart';
import 'package:mybudget/resources/recurring_installment_migration.dart';
import 'package:mybudget/routes.dart';
import 'package:mybudget/util/id_util.dart';
import 'package:mybudget/view/screen/home_screen.dart';
import 'package:mybudget/view/screen/view_budget_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('existing budgets preserve their totals with alerts off',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('alerts_migration');
    final String path = '${directory.path}/budget.db';
    final Database old = await openDatabase(path, version: 6,
        onCreate: (Database db, int version) async {
      await db.execute('CREATE TABLE ${DBKey.ACCOUNT} ('
          '${DBKey.ACCOUNT_ID} TEXT PRIMARY KEY, ${DBKey.EXPENSE} REAL, '
          '${DBKey.BALANCE} REAL)');
      // Include the tables present in version 6 that later migrations alter.
      await db.execute(
          'CREATE TABLE ${DBKey.TRANSACTION} (id INTEGER PRIMARY KEY)');
      await db
          .execute('CREATE TABLE recurring_bills (bill_id TEXT PRIMARY KEY)');
      await db.execute('CREATE TABLE $billInstallmentsTable ('
          'recurring_bill_id TEXT, due_date TEXT)');
      await db.insert(DBKey.ACCOUNT, <String, Object>{
        DBKey.ACCOUNT_ID: 'existing',
        DBKey.EXPENSE: 80.0,
        DBKey.BALANCE: 20.0,
      });
    });
    await old.close();
    final LocalDB local = LocalDB();
    await local.initialize(databasePath: path);
    addTearDown(() async {
      await local.db.close();
      await directory.delete(recursive: true);
    });

    final Map<String, Object?> row =
        (await local.db.query(DBKey.ACCOUNT)).single;
    expect(row[DBKey.BUDGET_ALERT_PERCENT], isNull);
    expect(row[DBKey.EXPENSE], 80);
    expect(row[DBKey.BALANCE], 20);
  });

  testWidgets(
      'create and edit alerts, respond to spending, and carry the threshold forward',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('alerts_workflow');
    final LocalDB local = LocalDB();
    await local.initialize(databasePath: '${directory.path}/budget.db');
    addTearDown(() async {
      Get.reset();
      await local.db.close();
      await directory.delete(recursive: true);
    });

    final User user = User.factory();
    Get.put(UserProvider(user));
    Get.put(SettingsProvider(Settings()));
    final AccountRepository accounts = AccountRepository();
    final TransactionRepository transactions = TransactionRepository();
    AccountType? savedType;

    await tester.pumpWidget(GetMaterialApp(
      onGenerateRoute: Routes.onGenerateRoute,
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () async {
              savedType = await Navigator.of(context)
                  .pushNamed<AccountType>(Routes.SCREEN_ADD_BUDGET);
            },
            child: const Text('Open Add Budget'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open Add Budget'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Groceries');
    await tester.enterText(find.byType(TextFormField).at(1), '100');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final Finder accountType = find.byType(DropdownButton<AccountType>);
    await tester.ensureVisible(accountType);
    await tester.tap(accountType);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Occasional').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Switch));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(find.text('80'), findsOneWidget);
    final AddBudgetController add = Get.find();
    await tester.enterText(find.byType(TextFormField).last, '0');
    expect(add.formKey.currentState!.validate(), isFalse);
    await tester.pumpAndSettle();
    expect(find.text('Enter a percentage from 1 to 100.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, '80');
    expect(add.formKey.currentState!.validate(), isTrue);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final Finder save = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Open Add Budget'), findsOneWidget);
    expect(savedType, AccountType.occasional);

    final Account created = (await accounts.getAccounts()).single;
    expect(created.budgetAlertPercent, 80);
    expect(created.type, AccountType.occasional);

    Future<Account> reload() async =>
        (await accounts.getAccount(created.accountId))!;
    Future<void> record(String id, double amount) => transactions.recordEntry(
          model.Transaction(
            transactionID: id,
            userID: user.userId,
            accountID: created.accountId,
            remarks: '',
            amount: amount,
            transactionType: TransactionType.expense.valueString,
          ),
          created,
          null,
        );
    final ViewTransactionController entry = Get.put(ViewTransactionController(
      transactionRepository: transactions,
      accountRepository: accounts,
    ));
    await record('base', 79.99);
    expect((await reload()).budgetAlertStatus, isNull);
    await record('threshold', 0.01);
    final Account warning = await reload();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: BudgetItem(budget: warning, currency: 'USD'))));
    await tester.pumpAndSettle();
    expect(find.text('Approaching limit'), findsOneWidget);

    await record('extra', 25);
    final ViewBudgetController details =
        Get.put(ViewBudgetController(accounts, transactions));
    details.initAccount(await reload());
    await tester.pumpWidget(MaterialApp(home: ViewBudgetScreen(details)));
    await tester.pumpAndSettle();
    expect(find.text('Over budget'), findsOneWidget);

    entry.getParams((await transactions.getTransaction('extra'))!);
    entry.amountController.text = '10';
    expect(await entry.updateTransaction(), isTrue);
    expect(
        (await reload()).budgetAlertStatus, BudgetAlertStatus.approachingLimit);
    await entry.deleteTransaction();
    entry.getParams((await transactions.getTransaction('threshold'))!);
    await entry.deleteTransaction();
    expect((await reload()).budgetAlertStatus, isNull);

    details.initAccount(await reload());
    await details.edit();
    await tester.pumpAndSettle();
    details.alertPercentController.text = '75';
    await details.edit();
    expect(details.alertPercentController.text, '80');
    await details.edit();
    await tester.pumpAndSettle();
    details.alertPercentController.text = '75';
    details.setAccountType(AccountType.regular);
    expect(await details.updateAccount(), isTrue);
    expect((await reload()).type, AccountType.regular);
    expect(
        (await reload()).budgetAlertStatus, BudgetAlertStatus.approachingLimit);

    final DateTime now = DateTime.now();
    final String nextMonth =
        monthlySummaryID(date: DateTime(now.year, now.month + 1));
    await accounts.monthlyRefresh(
        created.summaryId, nextMonth, user, transactions);
    final Account next = (await accounts.getAccounts()).singleWhere(
      (Account budget) => budget.summaryId == nextMonth,
    );
    expect(next.budgetAlertPercent, 75);
    expect(next.budgetAlertStatus, isNull);

    await details.edit();
    details.setAlertsEnabled(false);
    await tester.pumpAndSettle();
    expect(await details.updateAccount(), isTrue);
    expect((await reload()).budgetAlertPercent, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('local budget alerts honor permission and remember delivery',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('budget_notifications');
    final LocalDB local = LocalDB();
    await local.initialize(databasePath: '${directory.path}/budget.db');
    LocalProvider().db = local.db;
    final SharedPreferencesAsync preferences = SharedPreferencesAsync();
    const String enabledKey = 'budget_alert_notifications_enabled';
    const String historyKey = 'budget_alert_notification_history';
    final bool? oldEnabled = await preferences.getBool(enabledKey);
    final List<String>? oldHistory =
        await preferences.getStringList(historyKey);

    const MethodChannel channel =
        MethodChannel('dexterous.com/flutter/local_notifications');
    final TestDefaultBinaryMessenger messenger =
        tester.binding.defaultBinaryMessenger;
    final List<MethodCall> shown = <MethodCall>[];
    bool allowed = false;
    int permissionRequests = 0;
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      switch (call.method) {
        case 'initialize':
          return true;
        case 'checkPermissions':
          return <String, bool>{'isEnabled': allowed};
        case 'areNotificationsEnabled':
          return allowed;
        case 'requestNotificationsPermission':
        case 'requestPermissions':
          permissionRequests++;
          return allowed;
        case 'show':
          shown.add(call);
          return null;
        default:
          throw MissingPluginException(call.method);
      }
    });
    addTearDown(() async {
      messenger.setMockMethodCallHandler(channel, null);
      if (oldEnabled == null) {
        await preferences.remove(enabledKey);
      } else {
        await preferences.setBool(enabledKey, oldEnabled);
      }
      if (oldHistory == null) {
        await preferences.remove(historyKey);
      } else {
        await preferences.setStringList(historyKey, oldHistory);
      }
      await local.db.close();
      await directory.delete(recursive: true);
    });
    await preferences.remove(enabledKey);
    await preferences.remove(historyKey);

    final Account account = Account(
      accountId: randomID(),
      title: 'Private groceries',
      summaryId: monthlySummaryID(),
      userId: User.factory().userId,
      budget: 100,
      expense: 80,
      budgetAlertPercent: 80,
    );
    final AccountRepository accounts = AccountRepository();
    await accounts.upsert(account);
    final BudgetAlertNotificationService service =
        BudgetAlertNotificationService();
    final NotificationPreferences localPreferences = NotificationPreferences();
    await local.db.insert(NotificationPreferences.table, <String, Object>{
      'key': 'bill_reminders_enabled',
      'value': 'null',
    });
    expect(await service.isEnabled(), isTrue);
    expect(await billReminders.isEnabled(), isTrue);
    await localPreferences.setBool('bill_reminders_enabled', false);
    expect(await BillReminderService().isEnabled(), isFalse);
    await Future.wait(<Future<void>>[
      localNotifications.requestStartupPermission(),
      localNotifications.requestStartupPermission(),
    ]);
    await LocalNotifications().requestStartupPermission();
    expect(permissionRequests, 1);
    await service.refresh();
    expect(await service.setEnabled(true), isFalse);
    expect(shown, isEmpty);

    allowed = true;
    expect(await service.setEnabled(true), isTrue);
    expect(shown.single.arguments['body'],
        'A budget is approaching its spending limit.');
    await BudgetAlertNotificationService().refresh();
    expect(shown, hasLength(1));

    account.expense = 101;
    await accounts.upsert(account);
    await Future.wait(<Future<void>>[service.refresh(), service.refresh()]);
    expect(shown, hasLength(2));
    expect(
        shown.last.arguments['body'], 'A budget is over its spending limit.');

    final NotificationPreferences restarted = NotificationPreferences();
    final List<String> history = (await restarted.getStringList(historyKey))!;
    await restarted.setStringList(
        historyKey, <String>['prior-period', ...history.skip(1)]);
    await BudgetAlertNotificationService().refresh();
    expect(shown, hasLength(3));
    account.expense = 80;
    await accounts.upsert(account);
    await service.refresh();
    expect(shown, hasLength(3));

    expect(await service.setEnabled(false), isFalse);
    expect(await BudgetAlertNotificationService().isEnabled(), isFalse);
    await service.refresh();
    expect(shown, hasLength(3));
  }, skip: !Platform.isMacOS && !Platform.isIOS && !Platform.isAndroid);
}
