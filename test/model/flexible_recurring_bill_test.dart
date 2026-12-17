import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/model/recurring_bill.dart';

RecurringBill _bill(BillFrequency frequency, DateTime firstDue) =>
    RecurringBill(
      id: 'bill',
      budgetSeriesId: 'budget',
      name: 'Bill',
      amount: 10,
      frequency: frequency,
      firstDue: firstDue,
    );

void main() {
  test('weekly occurrences retain their weekday across month boundaries', () {
    final RecurringBill bill =
        _bill(BillFrequency.weekly, DateTime(2028, 1, 30));
    expect(
        bill.occurrenceOnOrAfter(DateTime(2028, 2, 1)), DateTime(2028, 2, 6));
    expect(
        bill.occurrenceOnOrAfter(DateTime(2028, 2, 6)), DateTime(2028, 2, 6));
    expect(
        bill.occurrenceOnOrAfter(DateTime(2028, 2, 7)), DateTime(2028, 2, 13));
  });

  test('quarterly occurrences clamp and return to the original day', () {
    final RecurringBill bill =
        _bill(BillFrequency.quarterly, DateTime(2028, 1, 31));
    expect(
        bill.occurrenceOnOrAfter(DateTime(2028, 2, 1)), DateTime(2028, 4, 30));
    expect(
        bill.occurrenceOnOrAfter(DateTime(2028, 5, 1)), DateTime(2028, 7, 31));
  });

  test('yearly leap-day occurrences return to February 29 in leap years', () {
    final RecurringBill bill =
        _bill(BillFrequency.yearly, DateTime(2028, 2, 29));
    expect(
        bill.occurrenceOnOrAfter(DateTime(2029, 1, 1)), DateTime(2029, 2, 28));
    expect(
        bill.occurrenceOnOrAfter(DateTime(2032, 1, 1)), DateTime(2032, 2, 29));
  });
}
