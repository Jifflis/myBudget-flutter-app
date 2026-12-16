import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/model/recurring_bill.dart';

void main() {
  test('monthly due dates clamp to shorter months and keep the original day',
      () {
    RecurringBill billAfter(DateTime paidMonth) => RecurringBill(
          id: 'rent',
          budgetSeriesId: 'housing',
          name: 'Rent',
          amount: 500,
          firstDue: DateTime(2028, 1, 31),
          lastPaidMonth: paidMonth,
        );

    expect(billAfter(DateTime(2028, 1)).nextDue, DateTime(2028, 2, 29));
    expect(billAfter(DateTime(2028, 2)).nextDue, DateTime(2028, 3, 31));
  });
  test('a paid installment stops counting as paid when a new month starts', () {
    final RecurringBill bill = RecurringBill(
      id: 'rent',
      budgetSeriesId: 'housing',
      name: 'Rent',
      amount: 500,
      firstDue: DateTime(2028, 12, 1),
      lastPaidMonth: DateTime(2028, 12),
    );

    expect(bill.isPaidForMonth(DateTime(2028, 12, 31)), isTrue);
    expect(bill.isPaidForMonth(DateTime(2029, 1)), isFalse);
    expect(bill.nextDue, DateTime(2029, 1));
  });
}
