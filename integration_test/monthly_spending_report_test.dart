import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/settings.dart';
import 'package:mybudget/model/transaction.dart';
import 'package:mybudget/model/user.dart';
import 'package:mybudget/provider/settings_provider.dart';
import 'package:mybudget/provider/user_provider.dart';
import 'package:mybudget/repository/acount_repository.dart';
import 'package:mybudget/repository/transaction_repository.dart';
import 'package:mybudget/resources/local_db.dart';
import 'package:mybudget/routes.dart';
import 'package:mybudget/util/id_util.dart';
import 'package:mybudget/view/screen/transactions_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reports use transaction dates and reload after expense deletion',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('reports');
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
    final DateTime now = DateTime.now();
    final Account groceries = Account(
      accountId: randomID(),
      title: 'Groceries',
      summaryId: monthlySummaryID(date: now),
      userId: user.userId,
      budget: 300,
    );
    await AccountRepository().upsert(groceries);
    Future<void> record(
        String remarks, String type, double amount, DateTime date) {
      return TransactionRepository().recordEntry(
        Transaction(
          transactionID: randomID(),
          userID: user.userId,
          accountID: groceries.accountId,
          remarks: remarks,
          amount: amount,
          transactionType: type,
          date: date,
        ),
        groceries,
        null,
      );
    }

    await record('Market', 'expense', 60, DateTime(now.year, now.month));
    await record('Paycheck', 'income', 500, DateTime(now.year, now.month));
    await record(
        'Previous market', 'expense', 40, DateTime(now.year, now.month, 0));

    await tester.pumpWidget(GetMaterialApp(
      home: TransactionsScreen(),
      onGenerateRoute: Routes.onGenerateRoute,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More transaction actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('P 500.00'), findsOneWidget);
    expect(find.text('P 40.00'), findsOneWidget);
    expect(find.text('P 20.00 more spent'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('P 40.00'), findsWidgets);
    expect(find.text('P 500.00'), findsNothing);
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();

    final Finder budget = find.text('Groceries');
    await tester.ensureVisible(budget);
    await tester.tap(budget);
    await tester.pumpAndSettle();
    expect(find.text('Previous market'), findsNothing);
    await tester.tap(find.text('Market'));
    await tester.pumpAndSettle();
    expect(find.text('View Transaction'), findsOneWidget);

    await tester.ensureVisible(find.text('Delete'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(find.text('No expenses recorded this month.'), findsOneWidget);
    expect(find.text('P 40.00 less spent'), findsOneWidget);
  });
}
