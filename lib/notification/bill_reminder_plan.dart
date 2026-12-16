class BillReminder {
  const BillReminder(this.at, this.counts);

  static const int horizonDays = 60;
  static const String payloadPrefix = 'mybudget:bill-reminder:';

  final DateTime at;
  final Map<int, int> counts;

  int get id => at.year * 10000 + at.month * 100 + at.day;
  String get payload => '$payloadPrefix${at.toUtc().toIso8601String()}|$body';

  String get body {
    final List<String> parts = <String>[];
    for (final (int, String) reason in <(int, String)>[
      (-1, 'overdue'),
      (0, 'due today'),
      (3, 'due in 3 days'),
      (7, 'due in 7 days'),
    ]) {
      final int count = counts[reason.$1] ?? 0;
      if (count > 0) {
        parts.add('$count ${count == 1 ? 'bill' : 'bills'} ${reason.$2}');
      }
    }
    return '${parts.join(' · ')}.';
  }
}

List<BillReminder> planBillReminders(
  Iterable<DateTime> unpaidDueDates,
  DateTime now,
) {
  final List<DateTime> dueDays = unpaidDueDates
      .map((DateTime date) => DateTime.utc(date.year, date.month, date.day))
      .toList();
  final List<BillReminder> reminders = <BillReminder>[];
  for (int offset = 0; offset < BillReminder.horizonDays; offset++) {
    final DateTime at = DateTime(now.year, now.month, now.day + offset, 9);
    if (!at.isAfter(now)) {
      continue;
    }
    final DateTime day = DateTime.utc(at.year, at.month, at.day);
    final Map<int, int> counts = <int, int>{};
    for (final DateTime due in dueDays) {
      final int daysUntil = due.difference(day).inDays;
      if (daysUntil < 0 || daysUntil == 0 || daysUntil == 3 || daysUntil == 7) {
        final int key = daysUntil < 0 ? -1 : daysUntil;
        counts.update(key, (int count) => count + 1, ifAbsent: () => 1);
      }
    }
    if (counts.isNotEmpty) {
      reminders.add(BillReminder(at, counts));
    }
  }
  return reminders;
}
