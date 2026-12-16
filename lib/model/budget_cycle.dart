import 'dart:math';

import 'package:intl/intl.dart';

import '../util/id_util.dart';

DateTime dayBefore(DateTime date) =>
    DateTime(date.year, date.month, date.day - 1);

String budgetDateKey(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

class BudgetPeriod {
  BudgetPeriod(this.start, this.end, {this.isTransition = false});

  final DateTime start;
  final DateTime end;
  final bool isTransition;

  String get id =>
      start.day == 1 ? monthlySummaryID(date: start) : budgetDateKey(start);

  String get label => '${DateFormat.yMMMd().format(start)} – '
      '${DateFormat.yMMMd().format(dayBefore(end))}';
}

typedef CycleChange = ({DateTime effective, int day});

class BudgetCycleSchedule {
  BudgetCycleSchedule([List<CycleChange> changes = const <CycleChange>[]])
      : changes = List<CycleChange>.unmodifiable(changes);

  final List<CycleChange> changes;

  static DateTime _start(int year, int month, int day) {
    final DateTime first = DateTime(year, month);
    return DateTime(first.year, first.month,
        min(day, DateTime(first.year, first.month + 1, 0).day));
  }

  static DateTime firstStart(DateTime effective, int day) {
    final DateTime candidate = _start(effective.year, effective.month, day);
    return candidate.isBefore(effective)
        ? _start(effective.year, effective.month + 1, day)
        : candidate;
  }

  CycleChange? changeAt(DateTime date) => changes
      .where((CycleChange change) => !change.effective.isAfter(date))
      .lastOrNull;

  CycleChange? pending(DateTime date) => changes
      .where((CycleChange change) => change.effective.isAfter(date))
      .firstOrNull;

  BudgetPeriod at(DateTime date) {
    final CycleChange? change = changeAt(date);
    final DateTime? first =
        change == null ? null : firstStart(change.effective, change.day);
    if (first != null && date.isBefore(first)) {
      return BudgetPeriod(change!.effective, first, isTransition: true);
    }

    final int day = change?.day ?? 1;
    final DateTime candidate = _start(date.year, date.month, day);
    final DateTime start = candidate.isAfter(date)
        ? _start(date.year, date.month - 1, day)
        : candidate;
    final DateTime next = _start(start.year, start.month + 1, day);
    final DateTime? effective = pending(date)?.effective;
    return BudgetPeriod(start,
        effective != null && effective.isBefore(next) ? effective : next);
  }

  BudgetPeriod fromId(String id) {
    final List<String> parts = id.split('-');
    if (parts.length == 2) {
      return at(DateTime(int.parse(parts[1]), int.parse(parts[0])));
    }
    return at(DateTime.parse(id));
  }
}

BudgetCycleSchedule budgetCycles = BudgetCycleSchedule();
