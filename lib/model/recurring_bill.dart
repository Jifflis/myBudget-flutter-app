enum BillFrequency {
  weekly('Weekly'),
  monthly('Monthly'),
  quarterly('Quarterly'),
  yearly('Yearly');

  const BillFrequency(this.label);

  final String label;
}

class RecurringBill {
  const RecurringBill({
    required this.id,
    required this.budgetSeriesId,
    required this.name,
    required this.amount,
    required this.firstDue,
    this.frequency = BillFrequency.monthly,
    this.paused = false,
    this.autopay = false,
    this.lastPaidMonth,
    this.lastPaidDate,
    this.budgetName,
    this.budgetInactive = false,
  });

  final String id;
  final String budgetSeriesId;
  final String name;
  final double amount;
  final DateTime firstDue;
  final BillFrequency frequency;
  final bool paused;
  final bool autopay;
  final DateTime? lastPaidMonth;
  final DateTime? lastPaidDate;
  final String? budgetName;
  final bool budgetInactive;

  bool isPaidForMonth(DateTime date) =>
      lastPaidMonth?.year == date.year && lastPaidMonth?.month == date.month;

  DateTime get nextDue {
    final DateTime? paidDate = lastPaidDate;
    if (paidDate != null) {
      return occurrenceOnOrAfter(
          DateTime(paidDate.year, paidDate.month, paidDate.day + 1));
    }
    final DateTime? lastPaid = lastPaidMonth;
    final DateTime firstMonth = DateTime(firstDue.year, firstDue.month);
    if (lastPaid == null || firstMonth.isAfter(lastPaid)) {
      return firstDue;
    }
    return dueInMonth(DateTime(lastPaid.year, lastPaid.month + 1));
  }

  DateTime occurrenceOnOrAfter(DateTime date) {
    final DateTime start =
        DateTime(firstDue.year, firstDue.month, firstDue.day);
    final DateTime target = DateTime(date.year, date.month, date.day);
    if (!target.isAfter(start)) {
      return start;
    }
    if (frequency == BillFrequency.weekly) {
      final int days = DateTime.utc(target.year, target.month, target.day)
          .difference(DateTime.utc(start.year, start.month, start.day))
          .inDays;
      final int weeks = (days + 6) ~/ 7;
      return DateTime(start.year, start.month, start.day + weeks * 7);
    }
    final int interval = switch (frequency) {
      BillFrequency.quarterly => 3,
      BillFrequency.yearly => 12,
      _ => 1,
    };
    final int months =
        (target.year - start.year) * 12 + target.month - start.month;
    final int offset = (months ~/ interval) * interval;
    final DateTime candidate =
        dueInMonth(DateTime(start.year, start.month + offset));
    return candidate.isBefore(target)
        ? dueInMonth(DateTime(start.year, start.month + offset + interval))
        : candidate;
  }

  DateTime dueInMonth(DateTime month) {
    final int lastDay = DateTime(month.year, month.month + 1, 0).day;
    final int day = firstDue.day > lastDay ? lastDay : firstDue.day;
    return DateTime(month.year, month.month, day);
  }
}
