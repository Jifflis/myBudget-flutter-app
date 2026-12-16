import 'package:sqflite/sqflite.dart' as sqlite;

import 'package:mybudget/constant/general.dart';

import '../constant/db_keys.dart';
import '../enum/transaction_type.dart';
import '../model/account.dart';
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
      final List<Map<String, Object?>> rows = await database.query(
        DBKey.ACCOUNT,
        columns: <String>[DBKey.BUDGET, DBKey.EXPENSE, DBKey.INCOME],
        where: '${DBKey.ACCOUNT_ID} = ?',
        whereArgs: <String>[account.accountId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('The budget account no longer exists.');
      }
      final Map<String, Object?> current = rows.single;
      final bool isExpense =
          entry.transactionType == TransactionType.expense.valueString;
      final double expense = (current[DBKey.EXPENSE] as num?)?.toDouble() ?? 0;
      final double income = (current[DBKey.INCOME] as num?)?.toDouble() ?? 0;
      final double budget = (current[DBKey.BUDGET] as num?)?.toDouble() ?? 0;
      await database.insert(DBKey.TRANSACTION, entry.toJson());
      await database.update(
        DBKey.ACCOUNT,
        <String, Object>{
          if (isExpense) DBKey.EXPENSE: expense + entry.amount,
          if (isExpense) DBKey.BALANCE: budget - expense - entry.amount,
          if (!isExpense) DBKey.INCOME: income + entry.amount,
          DBKey.UPDATED_AT: DateTime.now().toString(),
        },
        where: '${DBKey.ACCOUNT_ID} = ?',
        whereArgs: <String>[account.accountId],
      );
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
