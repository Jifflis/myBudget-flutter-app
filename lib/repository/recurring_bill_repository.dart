import 'package:sqflite/sqflite.dart';

import '../model/budget_cycle.dart';
import '../constant/db_keys.dart';
import '../constant/general.dart';
import '../enum/transaction_type.dart';
import '../model/account.dart';
import '../model/bill_installment.dart';
import '../model/recurring_bill.dart';
import '../model/transaction.dart' as model;
import '../resources/local_db.dart';
import '../resources/recurring_installment_migration.dart';
import '../util/id_util.dart';

class RecurringBillException implements Exception {
  const RecurringBillException(this.message);

  final String message;
}

class RecurringBillRepository {
  RecurringBillRepository(this._database);

  final Database _database;

  static const String _bills = 'recurring_bills';
  static const String _payments = installmentPaymentsTable;
  static const String _installments = billInstallmentsTable;

  Future<List<RecurringBill>> list() => _list(_database);

  Future<List<RecurringBill>> _list(DatabaseExecutor database) async {
    final List<Map<String, Object?>> rows = await database.rawQuery('''
      SELECT b.*, a.${DBKey.TITLE} AS budget_name,
             SUBSTR(MAX(p.due_date), 1, 7) AS last_paid_month
      FROM $_bills b
      LEFT JOIN ${DBKey.ACCOUNT} a
        ON a.${DBKey.BUDGET_SERIES_ID} = b.budget_series_id
       AND a.${DBKey.MONTHLY_SUMMARY_ID} = ?
      LEFT JOIN $_payments p
        ON p.recurring_bill_id = b.bill_id AND p.reversed_at IS NULL
      GROUP BY b.bill_id ORDER BY b.name
      ''', <Object>[budgetCycles.at(DateTime.now()).id]);
    return rows.map(_fromRow).toList();
  }

  Future<void> generateInstallments({DateTime? through}) {
    return _database.transaction((Transaction database) =>
        _generateThrough(database, through ?? DateTime.now()));
  }

  Future<void> _generateThrough(Transaction database, DateTime today) async {
    final DateTime cutoff = DateTime(today.year, today.month + 1);
    final List<Map<String, Object?>> schedules =
        await database.query(_bills, where: 'paused = 0');
    for (final Map<String, Object?> row in schedules) {
      final RecurringBill bill = _fromRow(row);
      final String? cursor = row['generation_month'] as String?;
      DateTime month = cursor == null
          ? DateTime(bill.firstDue.year, bill.firstDue.month)
          : DateTime.parse(cursor);
      if (!month.isBefore(cutoff)) {
        continue;
      }
      while (month.isBefore(cutoff)) {
        await _insertInstallment(database, bill, bill.dueInMonth(month));
        month = DateTime(month.year, month.month + 1);
      }
      await database.update(
          _bills,
          <String, Object>{
            'generation_month': billDateKey(month),
          },
          where: 'bill_id = ?',
          whereArgs: <Object>[bill.id]);
    }
  }

  Future<List<BillInstallment>> installments({DateTime? through}) {
    return _database.transaction((Transaction transaction) async {
      await _generateThrough(transaction, through ?? DateTime.now());
      final Map<String, RecurringBill> bills = <String, RecurringBill>{
        for (final RecurringBill bill in await _list(transaction))
          bill.id: bill,
      };
      final List<Map<String, Object?>> rows = await transaction.rawQuery('''
      SELECT i.*, p.recurring_bill_id IS NOT NULL AS paid,
             t.${DBKey.AMOUNT} AS paid_amount,
             COALESCE(t.${DBKey.TRANSACTION_DATE}, t.${DBKey.UPDATED_AT}) AS payment_date
      FROM $_installments i
      LEFT JOIN $_payments p ON p.recurring_bill_id = i.recurring_bill_id
          AND p.due_date = i.due_date AND p.reversed_at IS NULL
      LEFT JOIN ${DBKey.TRANSACTION} t
          ON t.${DBKey.TRANSACTION_ID} = p.transaction_id
      ORDER BY i.due_date
      ''');
      return <BillInstallment>[
        for (final Map<String, Object?> row in rows)
          BillInstallment(
            bill: bills[row['recurring_bill_id']]!,
            dueDate: DateTime.parse(row['due_date']! as String),
            amount: (row['amount']! as num).toDouble(),
            paid: row['paid'] == 1,
            paidAmount: (row['paid_amount'] as num?)?.toDouble(),
            paymentDate:
                DateTime.tryParse(row['payment_date'] as String? ?? ''),
          ),
      ];
    });
  }

  Future<List<DateTime>> unpaidReminderDates({
    required DateTime today,
    required DateTime through,
  }) {
    return _database.transaction((Transaction transaction) async {
      await _generateThrough(transaction, today);
      final List<Map<String, Object?>> rows = await transaction.rawQuery('''
        SELECT i.recurring_bill_id, i.due_date, p.recurring_bill_id IS NOT NULL AS paid
        FROM $_installments i
        LEFT JOIN $_payments p ON p.recurring_bill_id = i.recurring_bill_id
          AND p.due_date = i.due_date AND p.reversed_at IS NULL
        WHERE i.due_date <= ?
      ''', <Object>[billDateKey(through)]);
      final Set<(String, String)> existing = <(String, String)>{
        for (final Map<String, Object?> row in rows)
          (row['recurring_bill_id']! as String, row['due_date']! as String),
      };
      final List<DateTime> unpaid = <DateTime>[
        for (final Map<String, Object?> row in rows)
          if (row['paid'] != 1) DateTime.parse(row['due_date']! as String),
      ];
      final List<Map<String, Object?>> schedules =
          await transaction.query(_bills, where: 'paused = 0');
      for (final Map<String, Object?> row in schedules) {
        final RecurringBill bill = _fromRow(row);
        final String? cursor = row['generation_month'] as String?;
        DateTime month = cursor == null
            ? DateTime(bill.firstDue.year, bill.firstDue.month)
            : DateTime.parse(cursor);
        DateTime due = bill.dueInMonth(month);
        while (!due.isAfter(through)) {
          if (!existing.contains((bill.id, billDateKey(due)))) {
            unpaid.add(due);
          }
          month = DateTime(month.year, month.month + 1);
          due = bill.dueInMonth(month);
        }
      }
      return unpaid;
    });
  }

  Future<double> _amountAt(
      DatabaseExecutor db, RecurringBill bill, DateTime due) async {
    final List<Map<String, Object?>> revisions = await db.query(
      billAmountsTable,
      where: 'recurring_bill_id = ? AND effective_due_date <= ?',
      whereArgs: <Object>[bill.id, billDateKey(due)],
      orderBy: 'effective_due_date DESC',
      limit: 1,
    );
    return revisions.isEmpty
        ? bill.amount
        : (revisions.single['amount']! as num).toDouble();
  }

  Future<void> _insertInstallment(
      DatabaseExecutor db, RecurringBill bill, DateTime due) async {
    await db.insert(
        _installments,
        <String, Object>{
          'recurring_bill_id': bill.id,
          'due_date': billDateKey(due),
          'amount': await _amountAt(db, bill, due),
        },
        conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<BillInstallment> advanceDraft(RecurringBill bill, DateTime month) {
    return _database.transaction((Transaction db) async {
      await _generateThrough(db, DateTime.now());
      return _loadInstallment(db, bill.id, bill.dueInMonth(month));
    });
  }

  Future<BillInstallment> _loadInstallment(
      DatabaseExecutor db, String id, DateTime due) async {
    final RecurringBill bill = await _getBill(db, id);
    final List<Map<String, Object?>> rows = await db.rawQuery('''
      SELECT i.amount, p.recurring_bill_id IS NOT NULL AS paid
      FROM $_installments i
      LEFT JOIN $_payments p ON p.recurring_bill_id = i.recurring_bill_id
        AND p.due_date = i.due_date AND p.reversed_at IS NULL
      WHERE i.recurring_bill_id = ? AND i.due_date = ?
      ''', <Object>[id, billDateKey(due)]);
    if (rows.isNotEmpty) {
      return BillInstallment(
        bill: bill,
        dueDate: due,
        amount: (rows.single['amount']! as num).toDouble(),
        paid: rows.single['paid'] == 1,
      );
    }
    final DateTime now = DateTime.now();
    if (bill.paused ||
        due.isBefore(DateTime(now.year, now.month + 1)) ||
        due.isBefore(bill.firstDue) ||
        bill.dueInMonth(due) != due) {
      throw const RecurringBillException(
          'No installment is scheduled for that date.');
    }
    return BillInstallment(
        bill: bill, dueDate: due, amount: await _amountAt(db, bill, due));
  }

  Future<RecurringBill> _getBill(DatabaseExecutor db, String id) async {
    final List<Map<String, Object?>> rows =
        await db.query(_bills, where: 'bill_id = ?', whereArgs: <Object>[id]);
    if (rows.isEmpty) {
      throw const RecurringBillException('This bill no longer exists.');
    }
    return _fromRow(rows.single);
  }

  Future<void> editAmount(BillInstallment installment, double amount,
      {required bool future}) async {
    if (!amount.isFinite || amount <= 0) {
      throw const RecurringBillException('Enter a valid amount.');
    }
    await _database.transaction((Transaction db) async {
      final String id = installment.bill.id;
      final String due = billDateKey(installment.dueDate);
      final BillInstallment current =
          await _loadInstallment(db, id, installment.dueDate);
      if (current.paid) {
        throw const RecurringBillException(
            'Paid installments cannot be changed.');
      }
      if (future) {
        await db.delete(billAmountsTable,
            where: 'recurring_bill_id = ? AND effective_due_date >= ?',
            whereArgs: <Object>[id, due]);
        await db.insert(billAmountsTable, <String, Object>{
          'recurring_bill_id': id,
          'effective_due_date': due,
          'amount': amount,
        });
      }
      final String comparison = future ? '>=' : '=';
      await db.rawUpdate('''
        UPDATE $_installments SET amount = ?
        WHERE recurring_bill_id = ? AND due_date $comparison ?
        AND NOT EXISTS (
          SELECT 1 FROM $_payments p
          WHERE p.recurring_bill_id = $_installments.recurring_bill_id
            AND p.due_date = $_installments.due_date AND p.reversed_at IS NULL
        )
      ''', <Object>[amount, id, due]);
    });
  }

  Future<List<Account>> availableBudgets() async {
    final List<Map<String, Object?>> rows = await _database.query(
      DBKey.ACCOUNT,
      where: '${DBKey.MONTHLY_SUMMARY_ID} = ? AND ${DBKey.AUTO_DEDUCT} = 0',
      whereArgs: <Object>[budgetCycles.at(DateTime.now()).id],
      orderBy: DBKey.TITLE,
    );
    return rows.map(_accountFromRow).toList();
  }

  Future<bool> conflictsWithAutoDeduction(Account account) async {
    final List<Map<String, Object?>> matches = await _database.rawQuery('''
      SELECT 1 FROM $_bills WHERE budget_series_id = ? AND paused = 0
      UNION ALL
      SELECT 1 FROM $_payments WHERE account_id = ? AND reversed_at IS NULL
      LIMIT 1
      ''', <Object>[account.budgetSeriesId, account.accountId]);
    return matches.isNotEmpty;
  }

  Future<void> save(RecurringBill bill) async {
    if (bill.name.trim().isEmpty || !bill.amount.isFinite || bill.amount <= 0) {
      throw const RecurringBillException('Enter a bill name and valid amount.');
    }
    await _database.transaction((Transaction transaction) async {
      final Account? budget =
          await _budgetFor(transaction, bill.budgetSeriesId, DateTime.now());
      if (budget == null || budget.autoDeduct) {
        throw const RecurringBillException(
            'Choose a current budget with auto-deduction turned off.');
      }
      final int updated = await transaction.update(
        _bills,
        <String, Object>{
          'budget_series_id': bill.budgetSeriesId,
          'name': bill.name.trim()
        },
        where: 'bill_id = ?',
        whereArgs: <Object>[bill.id],
      );
      if (updated == 0) {
        await transaction.insert(_bills, <String, Object>{
          'bill_id': bill.id,
          'budget_series_id': bill.budgetSeriesId,
          'name': bill.name.trim(),
          'amount': bill.amount,
          'first_due': billDateKey(bill.firstDue),
          'paused': bill.paused ? 1 : 0,
        });
      }
    });
  }

  Future<void> pause(String id, {DateTime? at}) {
    return _database.transaction((Transaction transaction) async {
      await _generateThrough(transaction, at ?? DateTime.now());
      await transaction.update(_bills, <String, Object>{'paused': 1},
          where: 'bill_id = ?', whereArgs: <Object>[id]);
    });
  }

  Future<void> resume(String id, {DateTime? at}) {
    return _database.transaction((Transaction transaction) async {
      final RecurringBill bill = await _getBill(transaction, id);
      if (!bill.paused) {
        return;
      }
      final DateTime now = at ?? DateTime.now();
      final DateTime today = DateTime(now.year, now.month, now.day);
      final DateTime first =
          bill.firstDue.isAfter(today) ? bill.firstDue : today;
      final int offset = bill.dueInMonth(first).isBefore(first) ? 1 : 0;
      final Account? budget =
          await _budgetFor(transaction, bill.budgetSeriesId, today);
      if (budget == null || budget.autoDeduct) {
        throw const RecurringBillException(
            'Choose a current budget with auto-deduction turned off.');
      }
      await transaction.update(
          _bills,
          <String, Object>{
            'paused': 0,
            'generation_month':
                billDateKey(DateTime(first.year, first.month + offset)),
          },
          where: 'bill_id = ?',
          whereArgs: <Object>[id]);
    });
  }

  Future<bool> recordPayment({
    required String billId,
    required DateTime due,
    required double amount,
    required DateTime paymentDate,
  }) async {
    if (!amount.isFinite ||
        amount <= 0 ||
        billDateKey(paymentDate).compareTo(billDateKey(DateTime.now())) > 0) {
      throw const RecurringBillException(
          'Enter a valid amount and payment date.');
    }
    return _database.transaction((Transaction transaction) async {
      await _generateThrough(transaction, DateTime.now());
      final BillInstallment installment =
          await _loadInstallment(transaction, billId, due);
      if (installment.paid) {
        return false;
      }
      final RecurringBill bill = installment.bill;
      final Account? budget =
          await _budgetFor(transaction, bill.budgetSeriesId, paymentDate);
      if (budget == null || budget.autoDeduct) {
        throw const RecurringBillException(
            'The payment date needs a budget with auto-deduction turned off.');
      }

      final Account? dueBudget =
          await _budgetFor(transaction, bill.budgetSeriesId, due);
      final List<Map<String, Object?>> automaticExpenses =
          await transaction.query(
        DBKey.TRANSACTION,
        columns: <String>[DBKey.TRANSACTION_ID],
        where: '${DBKey.ACCOUNT_ID} IN (?, ?) AND ${DBKey.REMARKS} = ?',
        whereArgs: <Object>[
          budget.accountId,
          dueBudget?.accountId ?? budget.accountId,
          SYSTEM_GEN,
        ],
        limit: 1,
      );
      if (automaticExpenses.isNotEmpty) {
        throw const RecurringBillException(
          'This budget already has an automatic expense for this period. '
          'Start the recurring bill in the next budget period.',
        );
      }

      final model.Transaction expense = model.Transaction(
        transactionID: randomID(),
        userID: budget.userId,
        accountID: budget.accountId,
        remarks: bill.name,
        amount: amount,
        date: paymentDate,
        transactionType: TransactionType.expense.valueString,
      );
      await _insertInstallment(transaction, bill, due);
      await transaction.insert(DBKey.TRANSACTION, expense.toJson());
      await transaction.insert(_payments, <String, Object>{
        'recurring_bill_id': bill.id,
        'due_date': billDateKey(due),
        'transaction_id': expense.transactionID,
        'account_id': budget.accountId,
      });
      final double updatedExpense = budget.expense + amount;
      await transaction.update(
        DBKey.ACCOUNT,
        <String, Object>{
          DBKey.EXPENSE: updatedExpense,
          DBKey.BALANCE: budget.budget - updatedExpense,
          DBKey.UPDATED_AT: DateTime.now().toString(),
        },
        where: '${DBKey.ACCOUNT_ID} = ?',
        whereArgs: <Object>[budget.accountId],
      );
      return true;
    });
  }

  Future<Account?> _budgetFor(
      DatabaseExecutor database, String budgetSeriesId, DateTime date) async {
    final List<Map<String, Object?>> rows = await database.query(
      DBKey.ACCOUNT,
      where:
          '${DBKey.BUDGET_SERIES_ID} = ? AND ${DBKey.MONTHLY_SUMMARY_ID} = ?',
      whereArgs: <Object>[budgetSeriesId, budgetCycles.at(date).id],
      limit: 1,
    );
    return rows.isEmpty ? null : _accountFromRow(rows.single);
  }

  Account _accountFromRow(Map<String, Object?> row) => Account(
        accountId: '',
        title: '',
        summaryId: '',
        userId: '',
        json: row,
      );

  RecurringBill _fromRow(Map<String, Object?> row) {
    final String? lastPaid = row['last_paid_month'] as String?;
    return RecurringBill(
      id: row['bill_id']! as String,
      budgetSeriesId: row['budget_series_id']! as String,
      name: row['name']! as String,
      amount: (row['amount']! as num).toDouble(),
      firstDue: DateTime.parse(row['first_due']! as String),
      paused: row['paused'] == 1,
      budgetName: row['budget_name'] as String?,
      lastPaidMonth: lastPaid == null ? null : DateTime.parse('$lastPaid-01'),
    );
  }
}

RecurringBillRepository localRecurringBills() =>
    RecurringBillRepository(LocalDB().db);
