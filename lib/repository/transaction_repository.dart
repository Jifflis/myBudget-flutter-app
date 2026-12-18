import 'package:sqflite/sqflite.dart' as sqlite;

import 'package:mybudget/constant/general.dart';

import '../constant/db_keys.dart';
import '../enum/transaction_type.dart';
import '../model/account.dart';
import '../model/budget_cycle.dart';
import '../model/filter.dart';
import '../model/transaction.dart';
import '../resources/local_provider.dart';

class TransactionRepository {
  factory TransactionRepository() => _instance;

  TransactionRepository._();

  static final TransactionRepository _instance = TransactionRepository._();

  final LocalProvider _localProvider = LocalProvider();

  Future<List<Transaction>> getTransactions(
      {String? where, List<dynamic> whereArgs = const <dynamic>[]}) async {
    return await _localProvider.list<Transaction>(
        where: where?.trim().isEmpty ?? true ? null : where,
        whereArgs: whereArgs,
        orderBy: '${DBKey.UPDATED_AT} desc');
  }

  Future<List<Transaction>> getBudgetTransactions(
    Account account, {
    required DateTime start,
    required DateTime endExclusive,
  }) {
    const String date =
        "COALESCE(NULLIF(${DBKey.TRANSACTION_DATE}, ''), ${DBKey.UPDATED_AT})";
    return _localProvider.list<Transaction>(
      where: '$date >= ? AND $date < ? AND '
          '(${DBKey.ACCOUNT_ID} = ? OR ${DBKey.ACCOUNT_ID} IN ('
          'SELECT ${DBKey.ACCOUNT_ID} FROM ${DBKey.ACCOUNT} '
          'WHERE COALESCE(${DBKey.BUDGET_SERIES_ID}, ${DBKey.ACCOUNT_ID}) = ?))',
      whereArgs: <String>[
        budgetDateKey(start),
        budgetDateKey(endExclusive),
        account.accountId,
        account.budgetSeriesId,
      ],
      orderBy: '$date DESC, id DESC',
    );
  }

  Future<List<Transaction>> getTransactionsWithFilter(
      List<Filter> filters) async {
    final Map<String, dynamic>? filter = Filter.generateFilter(filters);

    if (filter == null) {
      return <Transaction>[];
    }

    return await _localProvider.list<Transaction>(
        where: filter['where'],
        whereArgs: filter['whereArgs'],
        orderBy: 'id desc');
  }

  Future<void> upsert(Transaction transaction) async {
    await _localProvider.upsert<Transaction>(transaction);
  }

  Future<void> recordEntry(
      Transaction entry, Account account, String? settingsId) {
    return _localProvider.db.transaction((sqlite.Transaction database) async {
      final List<Map<String, Object?>> active = await database.query(
        DBKey.ACCOUNT,
        columns: <String>[DBKey.ACCOUNT_ID],
        where: '${DBKey.ACCOUNT_ID} = ? AND ${DBKey.ACCOUNT_INACTIVE} = 0',
        whereArgs: <String>[account.accountId],
        limit: 1,
      );
      if (active.isEmpty) {
        throw const InactiveAccount();
      }
      final String target = await _datedAccount(
        database,
        account,
        entry.date ?? DateTime.now(),
      );
      await database.insert(DBKey.TRANSACTION, <String, Object?>{
        ...entry.toJson(),
        DBKey.ACCOUNT_ID: target,
      });
      await _adjustTotals(
          database, target, entry.transactionType, entry.amount);
      if (target != account.accountId) {
        await _refreshSummary(database, target);
      }
      if (settingsId != null) {
        await database.update(
          DBKey.SETTINGS,
          <String, Object>{
            DBKey.LAST_TRANSACTION_BUDGET: account.budgetSeriesId
          },
          where: '${DBKey.SETTINGS_ID} = ?',
          whereArgs: <String>[settingsId],
        );
      }
    });
  }

  Future<String> _datedAccount(
    sqlite.Transaction database,
    Account account,
    DateTime date,
  ) async {
    if (account.type == AccountType.regular &&
        budgetCycles.changeAt(DateTime.now()) == null) {
      return account.accountId;
    }
    final String period = budgetCycles.at(date).id;
    if (period == account.summaryId) {
      return account.accountId;
    }
    final List<Map<String, Object?>> rows = await database.query(
      DBKey.ACCOUNT,
      columns: <String>[DBKey.ACCOUNT_ID, DBKey.ACCOUNT_INACTIVE],
      where:
          '${DBKey.BUDGET_SERIES_ID} = ? AND ${DBKey.MONTHLY_SUMMARY_ID} = ?',
      whereArgs: <String>[account.budgetSeriesId, period],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const MissingCycleBudget();
    }
    if (rows.single[DBKey.ACCOUNT_INACTIVE] == 1) {
      throw const InactiveAccount();
    }
    return rows.single[DBKey.ACCOUNT_ID]! as String;
  }

  Future<void> _adjustTotals(
    sqlite.Transaction database,
    String accountId,
    String type,
    double amount,
  ) async {
    final bool isIncome = type == TransactionType.income.valueString;
    final int updated = await database.rawUpdate(
      isIncome
          ? 'UPDATE ${DBKey.ACCOUNT} SET ${DBKey.INCOME} = COALESCE(${DBKey.INCOME}, 0) + ?, '
              '${DBKey.UPDATED_AT} = ? WHERE ${DBKey.ACCOUNT_ID} = ?'
          : 'UPDATE ${DBKey.ACCOUNT} SET ${DBKey.EXPENSE} = COALESCE(${DBKey.EXPENSE}, 0) + ?, '
              '${DBKey.BALANCE} = ${DBKey.BUDGET} - COALESCE(${DBKey.EXPENSE}, 0) - ?, '
              '${DBKey.UPDATED_AT} = ? WHERE ${DBKey.ACCOUNT_ID} = ?',
      <Object>[
        amount,
        if (!isIncome) amount,
        DateTime.now().toString(),
        accountId
      ],
    );
    if (updated == 0) {
      throw const MissingCycleBudget();
    }
  }

  Future<void> _refreshSummary(
      sqlite.Transaction database, String accountId) async {
    const String period = '${DBKey.MONTHLY_SUMMARY_ID}';
    const String accountPeriod = '(SELECT $period FROM ${DBKey.ACCOUNT} '
        'WHERE ${DBKey.ACCOUNT_ID} = ?)';
    const List<String> totals = <String>[
      DBKey.BALANCE,
      DBKey.BUDGET,
      DBKey.EXPENSE,
      DBKey.INCOME,
    ];
    final String assignments = totals
        .map((String column) =>
            '$column = (SELECT COALESCE(SUM($column), 0) FROM ${DBKey.ACCOUNT} '
            'WHERE $period = ${DBKey.MONTHLY_SUMMARY}.$period)')
        .join(', ');
    await database.rawUpdate(
      'UPDATE ${DBKey.MONTHLY_SUMMARY} SET $assignments WHERE $period = $accountPeriod',
      <String>[accountId],
    );
  }

  Future<void> moveEntry(Transaction edited, Account account) async {
    await _localProvider.db.transaction((sqlite.Transaction database) async {
      final List<Map<String, Object?>> rows = await database.query(
        DBKey.TRANSACTION,
        where: '${DBKey.TRANSACTION_ID} = ?',
        whereArgs: <String>[edited.transactionID],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('The transaction no longer exists.');
      }
      final Map<String, Object?> original = rows.single;
      final String target =
          await _datedAccount(database, account, edited.date!);
      await _adjustTotals(
        database,
        original[DBKey.ACCOUNT_ID]! as String,
        original[DBKey.TRANSACTION_TYPE] as String? ?? 'expense',
        -(original[DBKey.AMOUNT]! as num).toDouble(),
      );
      await _adjustTotals(
          database, target, edited.transactionType, edited.amount);
      await _refreshSummary(database, original[DBKey.ACCOUNT_ID]! as String);
      if (target != original[DBKey.ACCOUNT_ID]) {
        await _refreshSummary(database, target);
      }
      await database.update(
        DBKey.TRANSACTION,
        <String, Object?>{...edited.toJson(), DBKey.ACCOUNT_ID: target},
        where: '${DBKey.TRANSACTION_ID} = ?',
        whereArgs: <String>[edited.transactionID],
      );
    });
  }

  Future<Transaction?> getTransaction(String transactionID) async {
    return await _localProvider.get<Transaction>(
        where: '${DBKey.TRANSACTION_ID}=?',
        whereArgs: <dynamic>[transactionID]);
  }

  Future<void> delete(String transactionID) async {
    await _localProvider.delete<Transaction>(
      where: '${DBKey.TRANSACTION_ID}=?',
      whereArgs: <dynamic>[transactionID],
    );
  }

  Future<void> deleteAll(String accountID) async {
    await _localProvider.delete<Transaction>(
      where: '${DBKey.ACCOUNT_ID}=?',
      whereArgs: <dynamic>[accountID],
    );
  }

  Future<void> deleteSystemGeneratedTransaction(String accountID) async {
    await _localProvider.delete<Transaction>(
      where: '${DBKey.ACCOUNT_ID}=? and ${DBKey.REMARKS}=? ',
      whereArgs: <dynamic>[accountID, SYSTEM_GEN],
    );
  }
}

class MissingCycleBudget implements Exception {
  const MissingCycleBudget();

  @override
  String toString() => 'This budget has no account for that date.';
}

class InactiveAccount implements Exception {
  const InactiveAccount();

  @override
  String toString() => 'Choose an active budget account.';
}
