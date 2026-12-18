import 'package:sqflite/sqflite.dart';

import '../constant/db_keys.dart';
import '../repository/budget_cycle_repository.dart';
import 'migrations_script.dart';
import 'recurring_installment_migration.dart';

/// List of database versions
///
/// Add new version variable here if the database schema is updated
/// Please follow the naming convention of `VERSION_` + `the new version number`.
///
const int VERSION_1 = 1;
const int VERSION_2 = 2;
const int VERSION_3 = 3;
const int VERSION_4 = 4;
const int VERSION_5 = 5;
const int VERSION_6 = 6;
const int VERSION_7 = 7;
const int VERSION_8 = 8;
const int VERSION_9 = 9;
const int VERSION_10 = 10;
const int VERSION_11 = 11;
const int VERSION_12 = 12;
const int VERSION_13 = 13;
const int VERSION_14 = 14;
const int VERSION_15 = 15;

const String accountInactiveColumn =
    '${DBKey.ACCOUNT_INACTIVE} INTEGER NOT NULL DEFAULT 0 '
    'CHECK (${DBKey.ACCOUNT_INACTIVE} IN (0, 1))';
const String accountTypeColumn =
    "${DBKey.ACCOUNT_TYPE} TEXT NOT NULL DEFAULT 'regular' "
    "CHECK (${DBKey.ACCOUNT_TYPE} IN ('regular', 'unregular'))";

/// List of migrations script
///
/// It contains the map of the database version number and their corresponding script.
///
/// Add new items if the database schema is updated.
/// This will be read during the [upgrade] logic.
///
final Map<int, List<String>> _migrationScript = <int, List<String>>{
  VERSION_2: migrationScript2,
  VERSION_3: migrationScript3,
  VERSION_4: migrationScript4,
  VERSION_5: migrationScript5,
  VERSION_7: migrationScript7,
  VERSION_8: migrationScript8,
  VERSION_9: <String>[budgetCycleSchema],
  VERSION_10: migrationScript10,
  VERSION_11: flexibleBillSchema,
  VERSION_12: <String>[billAutopaySchema],
  VERSION_13: billAutopayIndexes,
  VERSION_14: <String>[
    'ALTER TABLE ${DBKey.ACCOUNT} ADD COLUMN $accountInactiveColumn',
  ],
  VERSION_15: <String>[
    'ALTER TABLE ${DBKey.ACCOUNT} ADD COLUMN $accountTypeColumn',
  ],
};

/// A logic for updating the database schema.
///
/// This will be called if you will increment the version number in the [local_db.dart]
/// under initialize method.
///
/// It will read and execute the migrations script from the [_migrationScript]
/// if the old version is greater than new version
///
Future<void> upgrade(Database db, int oldVersion, int newVersion) async {
  for (int i = oldVersion + 1; i <= newVersion; i++) {
    if (i == VERSION_6) {
      await migrateRecurringInstallments(db);
    }
    if (_migrationScript.containsKey(i)) {
      await _executeMigrations(db, _migrationScript[i]!);
    }
  }
}

/// Loop in the migration param and execute the script
///
Future<void> _executeMigrations(Database db, List<String> migrations) async {
  for (final String script in migrations) {
    await db.execute(script);
  }
}
