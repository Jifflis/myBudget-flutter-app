import '../constant/db_keys.dart';
import 'db_migration.dart';

/// Use this file for listing all migrations script
///
/// If the database schema is updated add new variable
/// with the naming convention of `migrationsScript` + `the version number`.
///
/// The created variable should contain the list of database script.
///

/// List of migrations script for the [VERSION_2]
///
List<String> migrationScript2 = <String>[
  'Alter TABLE ${DBKey.TRANSACTION} ADD ${DBKey.TRANSACTION_DATE} STRING'
];

/// List of migrations script for the [VERSION_3]
///
List<String> migrationScript3 = <String>[
  'Alter TABLE ${DBKey.ACCOUNT} ADD ${DBKey.INCOME}  REAL DEFAULT 0.0',
  'Alter TABLE ${DBKey.MONTHLY_SUMMARY} ADD ${DBKey.INCOME}  REAL DEFAULT 0.0',
  'Alter TABLE ${DBKey.TRANSACTION} ADD ${DBKey.TRANSACTION_TYPE}  STRING',
];

final List<String> recurringBillsSchema = <String>[
  '''
  CREATE TABLE recurring_bills (
    bill_id TEXT PRIMARY KEY NOT NULL,
    budget_series_id TEXT NOT NULL,
    name TEXT NOT NULL,
    amount REAL NOT NULL CHECK (amount > 0),
    first_due TEXT NOT NULL,
    paused INTEGER NOT NULL CHECK (paused IN (0, 1))
  )
  ''',
  '''
  CREATE TABLE recurring_bill_payments (
    bill_id TEXT NOT NULL,
    due_month TEXT NOT NULL,
    transaction_id TEXT NOT NULL UNIQUE,
    account_id TEXT NOT NULL,
    PRIMARY KEY (bill_id, due_month)
  )
  ''',
  '''
  CREATE UNIQUE INDEX accounts_budget_series
  ON ${DBKey.ACCOUNT} (${DBKey.BUDGET_SERIES_ID}, ${DBKey.MONTHLY_SUMMARY_ID})
  ''',
  for (final String action in <String>['INSERT', 'UPDATE'])
    '''
    CREATE TRIGGER recurring_bills_no_auto_deduct_$action
    BEFORE $action ON ${DBKey.ACCOUNT}
    WHEN NEW.${DBKey.AUTO_DEDUCT} = 1 AND (
      EXISTS (SELECT 1 FROM recurring_bills
              WHERE budget_series_id = NEW.${DBKey.BUDGET_SERIES_ID}
                AND paused = 0) OR
      EXISTS (SELECT 1 FROM recurring_bill_payments
              WHERE account_id = NEW.${DBKey.ACCOUNT_ID})
    )
    BEGIN
      SELECT RAISE(ABORT, 'Recurring bills cannot use auto-deduction');
    END
    ''',
];

final List<String> migrationScript4 = <String>[
  'ALTER TABLE ${DBKey.ACCOUNT} ADD ${DBKey.BUDGET_SERIES_ID} TEXT',
  'UPDATE ${DBKey.ACCOUNT} SET ${DBKey.BUDGET_SERIES_ID} = ${DBKey.ACCOUNT_ID}',
  ...recurringBillsSchema,
];

const List<String> migrationScript5 = <String>[
  'ALTER TABLE ${DBKey.SETTINGS} ADD ${DBKey.LAST_TRANSACTION_BUDGET} TEXT',
];

const List<String> migrationScript7 = <String>[
  'ALTER TABLE ${DBKey.ACCOUNT} ADD ${DBKey.BUDGET_ALERT_PERCENT} INTEGER '
      'CHECK (${DBKey.BUDGET_ALERT_PERCENT} BETWEEN 1 AND 100)',
];

const List<String> migrationScript8 = <String>[
  'CREATE TABLE notification_preferences (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
];

const List<String> migrationScript10 = <String>[
  'ALTER TABLE ${DBKey.TRANSACTION} ADD ${DBKey.CATEGORY} TEXT',
  'ALTER TABLE ${DBKey.TRANSACTION} ADD ${DBKey.TAGS} TEXT',
];
