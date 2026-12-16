import 'package:sqflite/sqflite.dart';

import '../model/budget_cycle.dart';
import '../resources/local_db.dart';

const String budgetCycleTable = 'budget_cycle_changes';

const String budgetCycleSchema = '''
CREATE TABLE budget_cycle_changes (
  effective_date TEXT PRIMARY KEY NOT NULL,
  start_day INTEGER NOT NULL CHECK (start_day BETWEEN 1 AND 31)
)
''';

class BudgetCycleRepository {
  Database get _database => LocalDB().db;

  Future<BudgetCycleSchedule> _read(DatabaseExecutor database) async =>
      BudgetCycleSchedule(
        (await database.query(budgetCycleTable, orderBy: 'effective_date'))
            .map((Map<String, Object?> row) => (
                  effective: DateTime.parse(row['effective_date']! as String),
                  day: row['start_day']! as int,
                ))
            .toList(),
      );

  Future<void> reload() async {
    budgetCycles = await _read(_database);
  }

  Future<void> schedule(DateTime now, int day) async {
    budgetCycles = await _database.transaction((Transaction database) async {
      final BudgetCycleSchedule current = await _read(database);
      final DateTime today = DateTime(now.year, now.month, now.day);
      final DateTime effective = current.at(today).end;
      await database.delete(
        budgetCycleTable,
        where: 'effective_date > ?',
        whereArgs: <String>[budgetDateKey(today)],
      );
      if (day != (current.changeAt(today)?.day ?? 1)) {
        await database.insert(budgetCycleTable, <String, Object>{
          'effective_date': budgetDateKey(effective),
          'start_day': day,
        });
      }
      return _read(database);
    });
  }
}
