import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/constant/db_keys.dart';
import 'package:mybudget/model/budget_cycle.dart';
import 'package:mybudget/model/monthly_spending_report.dart';
import 'package:mybudget/model/transaction.dart';
import 'package:mybudget/model/transaction_labels.dart';

Transaction _entry(String account, String? category, double amount) =>
    Transaction(
      transactionID: account,
      userID: 'local',
      accountID: account,
      remarks: null,
      amount: amount,
      transactionType: 'expense',
      category: category,
      tags: transactionTags(' Grocery , weekly, grocery '.split(',')),
      date: DateTime(2026, 12, 5),
    );

void main() {
  test('labels round-trip and missing fields stay uncategorized', () {
    final Map<String, dynamic> row = _entry('food', ' Dining ', 15).toJson();
    Transaction read() => Transaction(
          transactionID: '',
          userID: '',
          accountID: '',
          remarks: null,
          amount: 0,
          transactionType: '',
          json: row,
        );

    expect(read().category, 'Dining');
    expect(read().tags, <String>['Grocery', 'weekly']);
    expect(
        matchesTransactionLabel(read(), (name: 'grocery', tag: true)), isTrue);
    row
      ..remove(DBKey.CATEGORY)
      ..remove(DBKey.TAGS);
    expect(read().category, isNull);
    expect(read().tags, isEmpty);
  });

  test('category groups combine spending from separate budgets', () {
    final List<Transaction> entries = <Transaction>[
      _entry('food', 'Dining', 15),
      _entry('travel', 'dining', 25),
      _entry('rent', null, 5),
    ];
    final MonthlySpendingReport report = MonthlySpendingReport(
      budgetCycles.at(DateTime(2026, 12, 5)),
      budgetCycles.at(DateTime(2026, 11, 5)),
      entries,
    );
    expect(report.categories.map((item) => (item.name, item.total)).toList(),
        <(String?, double)>[('Dining', 40), (null, 5)]);
    entries[1].category = 'Travel';
    final MonthlySpendingReport edited = MonthlySpendingReport(
      budgetCycles.at(DateTime(2026, 12, 5)),
      budgetCycles.at(DateTime(2026, 11, 5)),
      entries,
    );
    expect(edited.categories.first.name, 'Travel');
    expect(edited.categories.first.total, 25);
  });
}
