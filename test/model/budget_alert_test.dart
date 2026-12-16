import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/model/account.dart';

void main() {
  Account account(double spent, {double budget = 100, int? warning = 80}) =>
      Account(
        accountId: 'groceries',
        title: 'Groceries',
        summaryId: '12-2026',
        userId: 'local-user',
        budget: budget,
        expense: spent,
        income: 500,
        budgetAlertPercent: warning,
      );

  test('warning includes the threshold and over budget starts above the limit',
      () {
    expect(account(79.99).budgetAlertStatus, isNull);
    expect(account(80).budgetAlertStatus, BudgetAlertStatus.approachingLimit);
    expect(account(100).budgetAlertStatus, BudgetAlertStatus.approachingLimit);
    expect(account(100.01).budgetAlertStatus, BudgetAlertStatus.overBudget);
    expect(account(55, warning: 55).budgetAlertStatus,
        BudgetAlertStatus.approachingLimit);
  });

  test('alerts are optional and zero budgets only warn after spending', () {
    expect(account(101, warning: null).budgetAlertStatus, isNull);
    expect(account(0, budget: 0).budgetAlertStatus, isNull);
    expect(account(.01, budget: 0).budgetAlertStatus,
        BudgetAlertStatus.overBudget);
  });

  test('the threshold survives serialization and missing values stay off', () {
    final Map<String, dynamic> saved = account(10, warning: 60).toJson();
    Account restored() => Account(
          accountId: '',
          title: '',
          summaryId: '',
          userId: '',
          json: saved,
        );

    expect(restored().budgetAlertPercent, 60);
    saved.remove('budget_alert_percent');
    expect(restored().budgetAlertPercent, isNull);
  });
}
