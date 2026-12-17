import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mybudget/constant/db_keys.dart';
import 'package:mybudget/export/transaction_csv.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/transaction.dart';
import 'package:mybudget/repository/transaction_repository.dart';
import 'package:mybudget/resources/local_db.dart';
import 'package:sqflite/sqflite.dart' as sqlite;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'CSV uses recorded dates and filters budget accounts across cycles',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('transaction_csv');
    final LocalDB local = LocalDB();
    await local.initialize(databasePath: '${directory.path}/budget.db');
    final sqlite.Database db = local.db;
    addTearDown(() async {
      await db.close();
      await directory.delete(recursive: true);
    });

    for (final (String id, String series, String summary, String name)
        in <(String, String, String, String)>[
      ('food-jan', 'food', '1-2026', 'Food'),
      ('food-feb', 'food', '2-2026', 'Groceries'),
      ('rent-feb', 'rent', '2-2026', 'Rent'),
    ]) {
      await db.insert(
        DBKey.ACCOUNT,
        Account(
          accountId: id,
          budgetSeriesId: series,
          summaryId: summary,
          userId: 'user',
          title: name,
          budget: 100,
          balance: 100,
        ).toJson(),
      );
    }
    for (final (String id, String account, DateTime date, bool legacy)
        in <(String, String, DateTime, bool)>[
      ('before', 'food-jan', DateTime(2026, 1, 30, 23, 59, 59), false),
      ('start', 'food-jan', DateTime(2026, 1, 31), false),
      ('last-second', 'food-feb', DateTime(2026, 2, 1, 23, 59, 59), false),
      ('after', 'food-feb', DateTime(2026, 2, 2), false),
      ('legacy', 'rent-feb', DateTime(2026, 2, 1, 10), true),
    ]) {
      final Map<String, dynamic> row = Transaction(
        transactionID: id,
        userID: 'user',
        accountID: account,
        remarks: id,
        amount: 10,
        transactionType: 'expense',
        date: date,
        updatedAT: legacy ? date : DateTime(2026, 3, 1),
      ).toJson();
      if (legacy) row[DBKey.TRANSACTION_DATE] = '';
      await db.insert(DBKey.TRANSACTION, row);
    }

    final TransactionCsv csv = await TransactionCsv.load(
      TransactionRepository(),
      start: DateTime(2026, 1, 31),
      end: DateTime(2026, 2, 1),
      currency: 'USD',
    );
    expect(csv.accounts, <String, String>{'food': 'Groceries', 'rent': 'Rent'});
    expect(csv.count(null), 3);
    expect(csv.count('food'), 2);
    final String output = utf8.decode(csv.encode(accountId: 'food'));
    expect(output, contains('2026-01-31 00:00:00,Food,expense,10.0,USD,start'));
    expect(output,
        contains('2026-02-01 23:59:59,Groceries,expense,10.0,USD,last-second'));
    expect(utf8.decode(csv.encode()), contains('2026-02-01 10:00:00,Rent'));
    expect(output, isNot(contains('before')));
    expect(output, isNot(contains('after')));
    expect(output, isNot(contains('legacy')));
  });
}
