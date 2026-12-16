class RecurringBill {
  const RecurringBill({
    required this.id,
    required this.budgetSeriesId,
    required this.name,
    required this.amount,
    required this.firstDue,
    this.paused = false,
    this.lastPaidMonth,
    this.budgetName,
  });

  final String id;
  final String budgetSeriesId;
  final String name;
  final double amount;
  final DateTime firstDue;
  final bool paused;
  final DateTime? lastPaidMonth;
  final String? budgetName;

  bool isPaidForMonth(DateTime date) =>
      lastPaidMonth?.year == date.year && lastPaidMonth?.month == date.month;

  DateTime get nextDue {
    final DateTime? lastPaid = lastPaidMonth;
    final DateTime firstMonth = DateTime(firstDue.year, firstDue.month);
    if (lastPaid == null || firstMonth.isAfter(lastPaid)) {
      return firstDue;
    }
    final DateTime nextMonth = DateTime(lastPaid.year, lastPaid.month + 1);
    final int lastDay = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
    final int day = firstDue.day > lastDay ? lastDay : firstDue.day;
    return DateTime(nextMonth.year, nextMonth.month, day);
  }
}
