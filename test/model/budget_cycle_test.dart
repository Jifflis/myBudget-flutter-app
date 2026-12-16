import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/model/budget_cycle.dart';
import 'package:mybudget/model/monthly_spending_report.dart';
import 'package:mybudget/model/transaction.dart';

void main() {
  test('schedule keeps June intact and adds a July transition', () {
    final BudgetCycleSchedule schedule = BudgetCycleSchedule(<CycleChange>[
      (effective: DateTime(2026, 7), day: 15),
    ]);
    final BudgetPeriod june = schedule.at(DateTime(2026, 6, 30));
    expect(june.id, '6-2026');
    expect(june.end, DateTime(2026, 7));
    final BudgetPeriod transition = schedule.at(DateTime(2026, 7, 14));
    expect(transition.id, '7-2026');
    expect(transition.isTransition, isTrue);
    expect(transition.end, DateTime(2026, 7, 15));
    final BudgetPeriod july = schedule.at(DateTime(2026, 7, 15));
    expect(july.end, DateTime(2026, 8, 15));
    expect(july.id, '2026-07-15');
    expect(schedule.at(DateTime(2026, 8, 14)).id, july.id);
    expect(schedule.at(DateTime(2026, 8, 15)).id, '2026-08-15');
  });

  test('the 31st clamps in February and returns in March', () {
    for (final int year in <int>[2027, 2028]) {
      final BudgetCycleSchedule schedule = BudgetCycleSchedule(<CycleChange>[
        (effective: DateTime(year, 1), day: 31),
      ]);
      final DateTime february = DateTime(year, 3, 0);
      expect(schedule.at(DateTime(year, 1, 31)).end, february);
      expect(schedule.at(february).end, DateTime(year, 3, 31));
    }
  });

  test('a second change after a transition preserves the transition', () {
    final BudgetCycleSchedule schedule = BudgetCycleSchedule(<CycleChange>[
      (effective: DateTime(2026, 7), day: 15),
      (effective: DateTime(2026, 7, 15), day: 1),
    ]);
    final BudgetPeriod first = schedule.at(DateTime(2026, 7, 14));
    final BudgetPeriod second = schedule.at(DateTime(2026, 7, 15));
    expect(first.end, second.start);
    expect(second.end, DateTime(2026, 8));
    expect(second.isTransition, isTrue);
    expect(schedule.at(DateTime(2026, 8)).id, '8-2026');
  });

  test('report compares the regular cycle with the transition period', () {
    final BudgetCycleSchedule schedule = BudgetCycleSchedule(<CycleChange>[
      (effective: DateTime(2026, 7), day: 15),
    ]);
    Transaction expense(DateTime date, double amount) => Transaction(
          transactionID: date.toIso8601String(),
          userID: 'user',
          accountID: 'budget',
          remarks: '',
          amount: amount,
          transactionType: 'expense',
          date: date,
        );

    final BudgetPeriod regular = schedule.at(DateTime(2026, 7, 15));
    final MonthlySpendingReport report = MonthlySpendingReport(
      regular,
      schedule.at(dayBefore(regular.start)),
      <Transaction>[
        expense(DateTime(2026, 6, 30), 99),
        expense(DateTime(2026, 7, 14), 20),
        expense(DateTime(2026, 7, 15), 35),
        expense(DateTime(2026, 8, 14), 5),
        expense(DateTime(2026, 8, 15), 55),
      ],
    );
    expect(report.previousExpenses, 20);
    expect(report.expenses, 40);
    expect(report.accounts.single.expenses, hasLength(2));
  });
}
