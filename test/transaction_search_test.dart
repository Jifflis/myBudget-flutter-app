import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mybudget/controller/transactions_controller.dart';
import 'package:mybudget/enum/status.dart';
import 'package:mybudget/enum/transaction_view_type.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/budget_cycle.dart';
import 'package:mybudget/model/settings.dart';
import 'package:mybudget/model/transaction.dart';
import 'package:mybudget/model/user.dart';
import 'package:mybudget/provider/settings_provider.dart';
import 'package:mybudget/provider/user_provider.dart';
import 'package:mybudget/repository/transaction_repository.dart';
import 'package:mybudget/view/screen/transactions_screen.dart';

class SearchTransactionRepository extends Fake
    implements TransactionRepository {
  final List<Completer<List<Transaction>>> requests =
      <Completer<List<Transaction>>>[];

  @override
  Future<List<Transaction>> getTransactions({
    String? where,
    List<dynamic> whereArgs = const <dynamic>[],
  }) {
    final Completer<List<Transaction>> request = Completer<List<Transaction>>();
    requests.add(request);
    return request.future;
  }
}

Transaction _entry({
  required String id,
  required String account,
  required String? remarks,
  required double amount,
  String type = 'expense',
}) {
  return Transaction(
    transactionID: id,
    userID: 'user',
    accountID: account,
    remarks: remarks,
    amount: amount,
    transactionType: type,
    account: Account(
      accountId: account,
      summaryId: '',
      userId: 'user',
      title: account,
    ),
  );
}

void main() {
  testWidgets('transaction app bar search survives period changes and retry',
      (WidgetTester tester) async {
    final SearchTransactionRepository repository =
        SearchTransactionRepository();
    Get.put(UserProvider(User(userId: 'user')));
    Get.put(SettingsProvider(Settings()));
    final TransactionsController controller =
        Get.put(TransactionsController(transactionRepository: repository));
    addTearDown(Get.reset);

    final Transaction groceries = _entry(
      id: '1',
      account: 'Food',
      remarks: 'Weekly groceries',
      amount: 1234.5,
    )..category = 'Groceries';
    final Transaction salary = _entry(
      id: '2',
      account: 'Pay',
      remarks: null,
      amount: 3000,
      type: 'income',
    );

    await tester.pumpWidget(MaterialApp(home: TransactionsScreen()));
    repository.requests.single.complete(<Transaction>[groceries, salary]);
    await tester.pumpAndSettle();
    expect(controller.transactionViewType, TransactionViewType.month);
    final BudgetPeriod currentCycle = budgetCycles.at(DateTime.now());
    expect(controller.selectedPeriod,
        (start: currentCycle.start, endExclusive: currentCycle.end));

    await tester.tap(find.byTooltip('More transaction actions'));
    await tester.pumpAndSettle();
    expect(find.text('Reports'), findsOneWidget);
    await tester.tap(find.text('Export CSV'));
    await tester.pump();
    repository.requests.last.complete(<Transaction>[groceries, salary]);
    await tester.pumpAndSettle();
    expect(find.text('Export transactions'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Search transactions'));
    await tester.pumpAndSettle();
    final Finder search = find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(TextField),
    );
    await tester.enterText(search, '  GrOC  ');
    await tester.pumpAndSettle();
    expect(find.text('Weekly groceries'), findsOneWidget);
    expect(find.text('Pay'), findsNothing);
    expect(find.text('Matching expenses'), findsOneWidget);
    expect(controller.totalExpense, 1234.5);
    expect(controller.totalIncome, 0);

    for (final String amount in <String>['1,234.50', '1234.50']) {
      await tester.enterText(search, amount);
      await tester.pumpAndSettle();
      expect(find.text('Weekly groceries'), findsOneWidget);
    }

    await tester.enterText(search, 'Food');
    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();
    expect(repository.requests, hasLength(2));
    await tester.tap(find.text('Apply filters'));
    await tester.pump();
    repository.requests.last.completeError(StateError('Read failed'));
    await tester.pumpAndSettle();
    expect(controller.status, Status.ERROR);
    await tester.tap(find.text('Could not load transactions. Retry'));
    await tester.pump();

    repository.requests.last.complete(<Transaction>[salary]);
    await tester.pumpAndSettle();
    expect(find.text('No matching transactions.'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);

    await tester.tap(find.byTooltip('Close transaction search'));
    await tester.pumpAndSettle();
    expect(search, findsNothing);
    expect(find.text('Pay'), findsOneWidget);
    expect(controller.totalIncome, 3000);

    final Future<void> refresh = controller.getTransactionList();
    repository.requests.last.complete(<Transaction>[groceries, salary]);
    await refresh;
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Category or tag'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Category · Groceries'));
    await tester.pumpAndSettle();
    expect(controller.filteredTransaction, hasLength(2));
    await tester.tap(find.text('Apply filters'));
    await tester.pumpAndSettle();
    expect(controller.filteredTransaction.single.transactionID, '1');
    expect(controller.totalIncome, 0);

    await tester.tap(find.byTooltip('Search transactions'));
    await tester.pumpAndSettle();
    await tester.enterText(search, 'Pay');
    await tester.pumpAndSettle();
    expect(controller.filteredTransaction, isEmpty);

    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Category or tag'), findsOneWidget);
    expect(
      tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Budget cycle'),
      ).selected,
      isTrue,
    );
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(controller.labelFilter, isNotNull);
  });

  test('older period loads cannot overwrite search results', () async {
    final SearchTransactionRepository repository =
        SearchTransactionRepository();
    final TransactionsController controller =
        TransactionsController(transactionRepository: repository);
    controller.search('Food');

    final Future<void> older = controller.getTransactionList();
    final Future<void> newer = controller.getTransactionList();
    repository.requests.last.complete(<Transaction>[
      _entry(id: 'newer', account: 'Food', remarks: null, amount: 15),
      _entry(id: 'other', account: 'Rent', remarks: null, amount: 50),
    ]);
    await newer;
    repository.requests.first.complete(<Transaction>[
      _entry(id: 'older', account: 'Food', remarks: null, amount: 42),
    ]);
    await older;

    expect(controller.status, Status.COMPLETED);
    expect(controller.filteredTransaction.single.transactionID, 'newer');
    expect(controller.totalExpense, 15);
  });
}
