import 'package:sqflite/sqflite.dart';

import '../constant/db_keys.dart';
import '../constant/general.dart';
import '../enum/transaction_type.dart';
import '../model/account.dart';
import '../model/recurring_bill.dart';
import '../model/transaction.dart' as model;
import '../resources/local_db.dart';
import '../util/id_util.dart';

class RecurringBillException implements Exception {
  const RecurringBillException(this.message);

  final String message;
}

class RecurringBillRepository {
  RecurringBillRepository(this._database);

  final Database _database;

  static const String _bills = 'recurring_bills';
  static const String _payments = 'recurring_bill_payments';
  String _dateKey(DateTime date) => date.toIso8601String().split('T').first;
  String _monthKey(DateTime date) => _dateKey(date).substring(0, 7);

  Future<List<RecurringBill>> list() async {
    final List<Map<String, Object?>> rows = await _database.rawQuery('''
      SELECT b.*, a.${DBKey.TITLE} AS budget_name,
             MAX(p.due_month) AS last_paid_month
      FROM $_bills b
      LEFT JOIN ${DBKey.ACCOUNT} a
        ON a.${DBKey.BUDGET_SERIES_ID} = b.budget_series_id
       AND a.${DBKey.MONTHLY_SUMMARY_ID} = ?
      LEFT JOIN $_payments p ON p.bill_id = b.bill_id
      GROUP BY b.bill_id
      ''', <Object>[monthlySummaryID()]);
    return rows.map(_fromRow).toList()
      ..sort(
          (RecurringBill a, RecurringBill b) => a.nextDue.compareTo(b.nextDue));
  }

  Future<List<Account>> availableBudgets() async {
    final List<Map<String, Object?>> rows = await _database.query(
      DBKey.ACCOUNT,
      where: '${DBKey.MONTHLY_SUMMARY_ID} = ? AND ${DBKey.AUTO_DEDUCT} = 0',
      whereArgs: <Object>[monthlySummaryID()],
      orderBy: DBKey.TITLE,
    );
    return rows.map(_accountFromRow).toList();
  }

  Future<bool> conflictsWithAutoDeduction(Account account) async {
    final List<Map<String, Object?>> matches = await _database.rawQuery('''
      SELECT 1 FROM $_bills WHERE budget_series_id = ? AND paused = 0
      UNION ALL
      SELECT 1 FROM $_payments WHERE account_id = ?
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
      await transaction.insert(
        _bills,
        <String, Object>{
          'bill_id': bill.id,
          'budget_series_id': bill.budgetSeriesId,
          'name': bill.name.trim(),
          'amount': bill.amount,
          'first_due': _dateKey(bill.firstDue),
          'paused': bill.paused ? 1 : 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> pause(String id) async {
    await _database.update(_bills, <String, Object>{'paused': 1},
        where: 'bill_id = ?', whereArgs: <Object>[id]);
  }

  Future<bool> recordPayment({
    required String billId,
    required DateTime due,
    required double amount,
    required DateTime paymentDate,
  }) async {
    if (!amount.isFinite ||
        amount <= 0 ||
        _monthKey(paymentDate).compareTo(_monthKey(due)) < 0 ||
        _dateKey(paymentDate).compareTo(_dateKey(DateTime.now())) > 0) {
      throw const RecurringBillException(
          'Enter a valid amount and payment date.');
    }
    return _database.transaction((Transaction transaction) async {
      final List<Map<String, Object?>> rows = await transaction.rawQuery('''
        SELECT b.*, MAX(p.due_month) AS last_paid_month
        FROM $_bills b
        LEFT JOIN $_payments p ON p.bill_id = b.bill_id
        WHERE b.bill_id = ?
        GROUP BY b.bill_id
        ''', <Object>[billId]);
      if (rows.isEmpty) {
        throw const RecurringBillException('This bill no longer exists.');
      }
      final RecurringBill bill = _fromRow(rows.single);
      if (bill.paused) {
        throw const RecurringBillException(
            'Resume this bill to record a payment.');
      }
      if (_monthKey(bill.nextDue) != _monthKey(due)) {
        return false;
      }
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
      await transaction.insert(DBKey.TRANSACTION, expense.toJson());
      await transaction.insert(_payments, <String, Object>{
        'bill_id': bill.id,
        'due_month': _monthKey(due),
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
      whereArgs: <Object>[budgetSeriesId, monthlySummaryID(date: date)],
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
