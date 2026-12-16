import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/notification/bill_reminder_plan.dart';

void main() {
  test('reminds 7 and 3 days before, on the due date, and daily overdue', () {
    final List<BillReminder> reminders = planBillReminders(
        <DateTime>[DateTime(2027, 4, 8)], DateTime(2027, 4, 1, 8));

    expect(
        reminders.take(5).map((BillReminder reminder) => reminder.at),
        <DateTime>[
          DateTime(2027, 4, 1, 9),
          DateTime(2027, 4, 5, 9),
          DateTime(2027, 4, 8, 9),
          DateTime(2027, 4, 9, 9),
          DateTime(2027, 4, 10, 9),
        ]);
    expect(
        reminders.take(5).map((BillReminder reminder) => reminder.counts),
        <Map<int, int>>[
          <int, int>{7: 1},
          <int, int>{3: 1},
          <int, int>{0: 1},
          <int, int>{-1: 1},
          <int, int>{-1: 1},
        ]);
    expect(reminders.last.at, DateTime(2027, 5, 30, 9));
  });

  test('groups reminders on the same date and keeps their IDs stable', () {
    final DateTime now = DateTime(2027, 4, 8, 8);
    final List<DateTime> dates = <DateTime>[
      DateTime(2027, 4, 7),
      DateTime(2027, 4, 8),
      DateTime(2027, 4, 11),
      DateTime(2027, 4, 15),
      DateTime(2027, 4, 15),
    ];
    final List<BillReminder> original = planBillReminders(dates, now);
    final List<BillReminder> refreshed = planBillReminders(dates.reversed, now);

    expect(original.first.counts, <int, int>{-1: 1, 0: 1, 3: 1, 7: 2});
    expect(original.map((BillReminder reminder) => reminder.id).toSet(),
        hasLength(original.length));
    expect(original.first.payload, refreshed.first.payload);
  });

  test(
      'a passed reminder time is skipped and no unpaid bills means no reminders',
      () {
    final DateTime now = DateTime(2027, 4, 8, 10);
    final List<BillReminder> reminders =
        planBillReminders(<DateTime>[DateTime(2027, 4, 8)], now);
    expect(reminders.first.at, DateTime(2027, 4, 9, 9));
    expect(planBillReminders(<DateTime>[], now), isEmpty);
  });
}
