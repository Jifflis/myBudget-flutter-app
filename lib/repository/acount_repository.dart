import 'package:sqflite/sqflite.dart' as sqlite;

import '../model/budget_cycle.dart';
import '../constant/db_keys.dart';
import '../constant/general.dart';
import '../enum/transaction_type.dart';
import '../model/account.dart';
import '../model/filter.dart';
import '../model/transaction.dart';
import '../model/user.dart';
import '../resources/local_provider.dart';
import '../util/id_util.dart';
import 'transaction_repository.dart';

class AccountRepository {
  factory AccountRepository() => _instance;

  AccountRepository._();

  static final AccountRepository _instance = AccountRepository._();

  final LocalProvider _localProvider = LocalProvider();

  Future<void> upsert(Account account) => _save(account, updateType: false);

  Future<void> updateBudget(Account account) =>
      _save(account, updateType: true);

  Future<void> _save(Account account, {required bool updateType}) async {
    await _localProvider.db.transaction((sqlite.Transaction database) async {
      final List<Map<String, Object?>> existing = await database.query(
        DBKey.ACCOUNT,
        columns: <String>[DBKey.ACCOUNT_INACTIVE, DBKey.ACCOUNT_TYPE],
        where: '${DBKey.ACCOUNT_ID} = ?',
        whereArgs: <String>[account.accountId],
        limit: 1,
      );
      await database.insert(
        DBKey.ACCOUNT,
        <String, Object?>{
          ...account.toJson(),
          if (existing.isNotEmpty)
            DBKey.ACCOUNT_INACTIVE: existing.single[DBKey.ACCOUNT_INACTIVE],
          if (!updateType && existing.isNotEmpty)
            DBKey.ACCOUNT_TYPE: existing.single[DBKey.ACCOUNT_TYPE],
        },
        conflictAlgorithm: sqlite.ConflictAlgorithm.replace,
      );
    });
  }

  Future<bool> setInactive(String accountId, {required bool inactive}) async {
    final int updated = await _localProvider.db.update(
      DBKey.ACCOUNT,
      <String, Object>{DBKey.ACCOUNT_INACTIVE: inactive ? 1 : 0},
      where: 'COALESCE(${DBKey.BUDGET_SERIES_ID}, ${DBKey.ACCOUNT_ID}) = ('
          'SELECT COALESCE(${DBKey.BUDGET_SERIES_ID}, ${DBKey.ACCOUNT_ID}) '
          'FROM ${DBKey.ACCOUNT} WHERE ${DBKey.ACCOUNT_ID} = ? '
          'AND ${DBKey.MONTHLY_SUMMARY_ID} = ?)',
      whereArgs: <String>[accountId, budgetCycles.at(DateTime.now()).id],
    );
    return updated > 0;
  }

  Future<bool> updateSpendingAlert(String accountId, int? percent) async {
    final int updated = await _localProvider.db.update(
      DBKey.ACCOUNT,
      <String, Object?>{DBKey.BUDGET_ALERT_PERCENT: percent},
      where: '${DBKey.ACCOUNT_ID} = ? AND ${DBKey.MONTHLY_SUMMARY_ID} = ?',
      whereArgs: <String>[accountId, budgetCycles.at(DateTime.now()).id],
    );
    return updated == 1;
  }

  Future<void> delete(String accountID) async {
    await _localProvider.delete<Account>(
        where: '${DBKey.ACCOUNT_ID}=?', whereArgs: <dynamic>[accountID]);
  }

  Future<List<Account>> getAccountsWithFiltr(List<Filter> filters) async {
    final Map<String, dynamic>? filter =
        Filter.generateFilter(filters, dateColumn: DBKey.UPDATED_AT);

    if (filter == null) {
      return <Account>[];
    }

    return await _localProvider.list<Account>(
        where: filter['where'],
        whereArgs: filter['whereArgs'],
        orderBy: 'id desc');
  }

  Future<List<Account>> getAccounts() async {
    return await _localProvider.list<Account>(orderBy: 'id desc');
  }

  Future<List<Account>> getAccountsForMonth(DateTime date,
      {bool activeOnly = false}) {
    return _localProvider.list<Account>(
      where: '${DBKey.MONTHLY_SUMMARY_ID} = ?'
          '${activeOnly ? ' AND ${DBKey.ACCOUNT_INACTIVE} = 0' : ''}',
      whereArgs: <String>[budgetCycles.at(date).id],
      orderBy: 'id desc',
    );
  }

  Future<List<Account>> getInactiveAccounts() => _localProvider.list<Account>(
        where:
            '${DBKey.MONTHLY_SUMMARY_ID} = ? AND ${DBKey.ACCOUNT_INACTIVE} = 1',
        whereArgs: <String>[budgetCycles.at(DateTime.now()).id],
        orderBy: '${DBKey.TITLE} COLLATE NOCASE',
      );

  Future<Account?> getAccountByName(String accountName) async {
    print(accountName);
    return await _localProvider.get<Account>(
      where: '${DBKey.TITLE} = ? and ${DBKey.MONTHLY_SUMMARY_ID} = ?',
      whereArgs: <dynamic>[accountName, budgetCycles.at(DateTime.now()).id],
    );
  }

  Future<Account?> getAccount(String accountID) async {
    return await _localProvider.get<Account>(
      where: '${DBKey.ACCOUNT_ID} = ?',
      whereArgs: <dynamic>[accountID],
    );
  }

  Future<void> monthlyRefresh(
    String oldMonthlySummaryID,
    String newMonthlySummaryID,
    User user,
    TransactionRepository transactionRepository,
  ) async {
    final DateTime start = budgetCycles.fromId(newMonthlySummaryID).start;
    await _localProvider.db.transaction((sqlite.Transaction database) async {
      final List<Map<String, Object?>> previous = await database.query(
        DBKey.ACCOUNT,
        where: '${DBKey.MONTHLY_SUMMARY_ID} = ?',
        whereArgs: <String>[oldMonthlySummaryID],
      );
      for (final Map<String, Object?> account in previous) {
        final String series = (account[DBKey.BUDGET_SERIES_ID] ??
            account[DBKey.ACCOUNT_ID])! as String;
        final List<Map<String, Object?>> existing = await database.query(
          DBKey.ACCOUNT,
          where:
              '${DBKey.BUDGET_SERIES_ID} = ? AND ${DBKey.MONTHLY_SUMMARY_ID} = ?',
          whereArgs: <String>[series, newMonthlySummaryID],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          continue;
        }
        final String id = randomID();
        final bool occasional =
            account[DBKey.ACCOUNT_TYPE] == AccountType.occasional.storageValue;
        final String openingAmount = occasional ? DBKey.BALANCE : DBKey.BUDGET;
        final double budget = (account[openingAmount] as num?)?.toDouble() ?? 0;
        final bool automatic = !occasional &&
            account[DBKey.AUTO_DEDUCT] == 1 &&
            account[DBKey.ACCOUNT_INACTIVE] == 0;
        await database.insert(DBKey.ACCOUNT, <String, Object?>{
          ...account,
          'id': null,
          DBKey.ACCOUNT_ID: id,
          DBKey.BUDGET_SERIES_ID: series,
          DBKey.MONTHLY_SUMMARY_ID: newMonthlySummaryID,
          DBKey.BUDGET: budget,
          if (occasional) DBKey.AUTO_DEDUCT: 0,
          DBKey.BALANCE: automatic ? 0.0 : budget,
          DBKey.EXPENSE: automatic ? budget : 0.0,
          DBKey.INCOME: 0.0,
        });
        if (automatic) {
          final Transaction entry = Transaction(
            transactionID: randomID(),
            userID: user.userId,
            accountID: id,
            remarks: SYSTEM_GEN,
            amount: budget,
            date: start,
            transactionType: TransactionType.expense.valueString,
          );
          await database.insert(DBKey.TRANSACTION, entry.toJson());
        }
      }
    });
  }
}
