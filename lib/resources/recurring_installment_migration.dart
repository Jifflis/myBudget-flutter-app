import 'package:sqflite/sqflite.dart';

import '../constant/db_keys.dart';
import '../model/recurring_bill.dart';

const String billInstallmentsTable = 'recurring_bill_installments';
const String installmentPaymentsTable = 'recurring_installment_payments';
const String billAmountsTable = 'recurring_bill_amounts';
const String billAutopayColumn = 'autopay_from';
const String billAutopaySchema =
    'ALTER TABLE recurring_bills ADD $billAutopayColumn TEXT';
const List<String> billAutopayIndexes = <String>[
  '''
  CREATE INDEX autopay_due_installments
  ON $billInstallmentsTable (due_date, recurring_bill_id)
  WHERE skipped = 0
  ''',
  '''
  CREATE INDEX installment_payment_history
  ON $installmentPaymentsTable (recurring_bill_id, due_date)
  ''',
];

const List<String> flexibleBillSchema = <String>[
  "ALTER TABLE recurring_bills ADD frequency TEXT NOT NULL DEFAULT 'monthly' "
      "CHECK (frequency IN ('weekly', 'monthly', 'quarterly', 'yearly'))",
  'ALTER TABLE $billInstallmentsTable ADD skipped INTEGER NOT NULL DEFAULT 0 '
      'CHECK (skipped IN (0, 1))',
];

String billDateKey(DateTime date) => date.toIso8601String().split('T').first;

Future<void> migrateRecurringInstallments(Database db) async {
  await db.execute('ALTER TABLE recurring_bills ADD generation_month TEXT');
  await db.execute('''
    CREATE TABLE $billInstallmentsTable (
      recurring_bill_id TEXT NOT NULL,
      due_date TEXT NOT NULL,
      amount REAL NOT NULL CHECK (amount > 0),
      UNIQUE (recurring_bill_id, due_date)
    )
  ''');
  await db.execute('''
    CREATE TABLE $billAmountsTable (
      recurring_bill_id TEXT NOT NULL,
      effective_due_date TEXT NOT NULL,
      amount REAL NOT NULL CHECK (amount > 0),
      PRIMARY KEY (recurring_bill_id, effective_due_date)
    )
  ''');
  await db.execute('''
    CREATE TABLE $installmentPaymentsTable (
      recurring_bill_id TEXT NOT NULL,
      due_date TEXT NOT NULL,
      transaction_id TEXT UNIQUE,
      account_id TEXT NOT NULL,
      reversed_at TEXT
    )
  ''');
  await db.execute('''
    CREATE UNIQUE INDEX active_installment_payment
    ON $installmentPaymentsTable (recurring_bill_id, due_date)
    WHERE reversed_at IS NULL
  ''');

  // The old UI exposed only the first due date after the latest known payment.
  // Keep that obligation. Start new generation at the migration month or later,
  // because the old records cannot tell us which intervening months were owed.
  final DateTime today = DateTime.now();
  final DateTime migrationMonth = DateTime(today.year, today.month);
  for (final Map<String, Object?> schedule
      in await db.query('recurring_bills')) {
    final String id = schedule['bill_id']! as String;
    final List<Map<String, Object?>> history = await db.rawQuery('''
      SELECT p.*, t.${DBKey.TRANSACTION_ID} AS linked_id
      FROM recurring_bill_payments p
      LEFT JOIN ${DBKey.TRANSACTION} t
        ON t.${DBKey.TRANSACTION_ID} = p.transaction_id
       AND t.${DBKey.ACCOUNT_ID} = p.account_id
       AND COALESCE(t.${DBKey.TRANSACTION_TYPE}, 'expense') = 'expense'
      WHERE p.bill_id = ?
      ORDER BY p.due_month
    ''', <Object>[id]);
    final RecurringBill bill = RecurringBill(
      id: id,
      budgetSeriesId: schedule['budget_series_id']! as String,
      name: schedule['name']! as String,
      amount: (schedule['amount']! as num).toDouble(),
      firstDue: DateTime.parse(schedule['first_due']! as String),
      lastPaidMonth: history.isEmpty
          ? null
          : DateTime.parse('${history.last['due_month']}-01'),
    );
    Future<void> addInstallment(DateTime due) async {
      await db.insert(billInstallmentsTable, <String, Object>{
        'recurring_bill_id': id,
        'due_date': billDateKey(due),
        'amount': bill.amount,
      });
    }

    for (final Map<String, Object?> payment in history) {
      final DateTime due =
          bill.dueInMonth(DateTime.parse('${payment['due_month']}-01'));
      await addInstallment(due);
      await db.insert(installmentPaymentsTable, <String, Object?>{
        'recurring_bill_id': id,
        'due_date': billDateKey(due),
        'transaction_id': payment['linked_id'],
        'account_id': payment['account_id'],
      });
    }
    final DateTime pending = bill.nextDue;
    await addInstallment(pending);
    final DateTime monthAfterPending =
        DateTime(pending.year, pending.month + 1);
    final DateTime baseline = monthAfterPending.isAfter(migrationMonth)
        ? monthAfterPending
        : migrationMonth;
    await db.update(
      'recurring_bills',
      <String, Object>{
        'generation_month': billDateKey(baseline),
      },
      where: 'bill_id = ?',
      whereArgs: <Object>[id],
    );
  }

  for (final String operation in <String>['INSERT', 'UPDATE']) {
    await db.execute('DROP TRIGGER recurring_bills_no_auto_deduct_$operation');
    await db.execute('''
      CREATE TRIGGER recurring_bills_no_auto_deduct_$operation
      BEFORE $operation ON ${DBKey.ACCOUNT}
      WHEN NEW.${DBKey.AUTO_DEDUCT} = 1 AND (
        EXISTS (SELECT 1 FROM recurring_bills
                WHERE budget_series_id = NEW.${DBKey.BUDGET_SERIES_ID}
                  AND paused = 0) OR
        EXISTS (SELECT 1 FROM $installmentPaymentsTable
                WHERE account_id = NEW.${DBKey.ACCOUNT_ID}
                  AND reversed_at IS NULL)
      )
      BEGIN
        SELECT RAISE(ABORT, 'Recurring bills cannot use auto-deduction');
      END
    ''');
  }

  // The delete, balance adjustment, and reopening share the same SQLite write.
  await db.execute('''
    CREATE TRIGGER reverse_installment_payment
    AFTER DELETE ON ${DBKey.TRANSACTION}
    WHEN EXISTS (
      SELECT 1 FROM $installmentPaymentsTable
      WHERE transaction_id = OLD.${DBKey.TRANSACTION_ID} AND reversed_at IS NULL
    )
    BEGIN
      UPDATE ${DBKey.ACCOUNT}
      SET ${DBKey.EXPENSE} = COALESCE(${DBKey.EXPENSE}, 0) - OLD.${DBKey.AMOUNT},
          ${DBKey.BALANCE} = ${DBKey.BUDGET} - COALESCE(${DBKey.EXPENSE}, 0) + OLD.${DBKey.AMOUNT},
          ${DBKey.UPDATED_AT} = datetime('now', 'localtime')
      WHERE ${DBKey.ACCOUNT_ID} = OLD.${DBKey.ACCOUNT_ID};
      UPDATE $installmentPaymentsTable SET reversed_at = datetime('now')
      WHERE transaction_id = OLD.${DBKey.TRANSACTION_ID} AND reversed_at IS NULL;
    END
  ''');
}
