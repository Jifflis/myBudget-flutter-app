import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mybudget/backup/backup_repository.dart';
import 'package:mybudget/constant/db_keys.dart';
import 'package:mybudget/resources/local_db.dart';
import 'package:mybudget/resources/recurring_installment_migration.dart';
import 'package:sqflite/sqflite.dart';

const String _timestamp = '2026-12-01 10:00:00';

Future<void> _profile(Database database, String id, String password) async {
  await database.insert(DBKey.USER, <String, Object>{
    'user_id': id,
    'name': 'Budget user',
    'email': '',
    'password': password,
    'created_at': _timestamp,
    'updated_at': _timestamp,
  });
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('restores portable records, preserves credentials and recovers',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('backups');
    final LocalDB local = LocalDB();
    await local.initialize(databasePath: '${directory.path}/source.db');
    final Database source = local.db;
    addTearDown(() async {
      await source.close();
      await directory.delete(recursive: true);
    });
    await _profile(source, 'source-user', 'source-password');
    await source.insert(DBKey.CURRENCY, <String, Object>{
      'currency_id': 'currency',
      'name': 'USD',
      'symbol': r'$',
    });
    await source.insert(DBKey.SETTINGS, <String, Object>{
      'settings_id': 'settings',
      'user_id': 'source-user',
      'first_install': 0,
      'currency_id': 'currency',
      'refresh_date': _timestamp,
      'created_at': _timestamp,
      'updated_at': _timestamp,
    });
    await source.insert(DBKey.MONTHLY_SUMMARY, <String, Object>{
      'monthly_summary_id': '12-2026',
      'user_id': 'source-user',
      'month': 12,
      'year': 2026,
      'created_at': _timestamp,
      'updated_at': _timestamp,
    });
    await source.insert(DBKey.ACCOUNT, <String, Object>{
      'account_id': 'rent',
      'budget_series_id': 'rent-series',
      'monthly_summary_id': '12-2026',
      'title': 'Housing',
      'budget': 200,
      'balance': 50,
      'expense': 150,
      'user_id': 'source-user',
      'created_at': _timestamp,
      'updated_at': _timestamp,
      'budget_alert_percent': 80,
      DBKey.ACCOUNT_INACTIVE: 1,
      DBKey.ACCOUNT_TYPE: 'unregular',
    });
    await source.insert(DBKey.TRANSACTION, <String, Object>{
      'transaction_id': 'payment',
      'user_id': 'source-user',
      'account_id': 'rent',
      'amount': 150,
      'transaction_type': 'expense',
      'category': 'Housing',
      'tags': '["monthly","rent"]',
      'transaction_date': _timestamp,
      'created_at': _timestamp,
      'updated_at': _timestamp,
    });
    await source.insert('recurring_bills', <String, Object>{
      'bill_id': 'schedule',
      'budget_series_id': 'rent-series',
      'name': 'Rent',
      'frequency': 'quarterly',
      'amount': 150,
      'first_due': '2026-12-01',
      'paused': 0,
      billAutopayColumn: '2026-12-01',
    });
    await source.insert(billInstallmentsTable, <String, Object>{
      'recurring_bill_id': 'schedule',
      'due_date': '2026-12-01',
      'amount': 150,
    });
    await source.insert(billInstallmentsTable, <String, Object>{
      'recurring_bill_id': 'schedule',
      'due_date': '2027-03-01',
      'amount': 150,
      'skipped': 1,
    });
    await source.insert(installmentPaymentsTable, <String, Object>{
      'recurring_bill_id': 'schedule',
      'due_date': '2026-12-01',
      'transaction_id': 'payment',
      'account_id': 'rent',
    });
    await source.insert('budget_cycle_changes', <String, Object>{
      'effective_date': '2026-12-01',
      'start_day': 15,
    });
    final BudgetBackup original =
        await BackupRepository(database: source).export();
    final File file = File('${directory.path}/export.json');
    await file.writeAsBytes(original.encode());
    expect(await file.readAsString(), isNot(contains('source-password')));

    await local.initialize(databasePath: '${directory.path}/target.db');
    final Database target = local.db;
    addTearDown(target.close);
    await _profile(target, 'target-user', 'device-password');
    await target.insert('notification_preferences', <String, Object>{
      'key': 'bill_reminders_enabled',
      'value': 'true',
    });
    final BackupRepository repository =
        BackupRepository(database: target, recoveryDirectory: directory);

    final BudgetBackup preview = await repository.read(file);
    expect((
      preview.budgets,
      preview.transactions,
      preview.bills,
      preview.installments
    ), (
      1,
      1,
      1,
      2
    ));
    expect(await target.query(DBKey.ACCOUNT), isEmpty);

    final File corrupt = File('${directory.path}/bad.json');
    final Map<String, dynamic> document =
        jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    await corrupt.writeAsString(
        jsonEncode(<String, dynamic>{...document, 'version': 999}));
    await expectLater(repository.read(corrupt), throwsFormatException);
    final Map<String, dynamic> currentTables =
        document['tables'] as Map<String, dynamic>;
    List<Map<String, dynamic>> omit(String table, List<String> keys) => [
          for (final dynamic row in currentTables[table] as List<dynamic>)
            <String, dynamic>{...row as Map<String, dynamic>}
              ..removeWhere((String key, _) => keys.contains(key)),
        ];
    for (final int version in <int>[6, 5, 4, 3, 2, 1]) {
      final Map<String, dynamic> legacyTables = <String, dynamic>{
        ...currentTables,
        DBKey.ACCOUNT: omit(DBKey.ACCOUNT, <String>[
          DBKey.ACCOUNT_TYPE,
          if (version < 6) DBKey.ACCOUNT_INACTIVE,
        ]),
        if (version < 5)
          'recurring_bills': omit('recurring_bills', <String>[
            billAutopayColumn,
            if (version < 4) 'frequency',
          ]),
        if (version < 4)
          billInstallmentsTable:
              omit(billInstallmentsTable, <String>['skipped']),
        if (version < 3)
          DBKey.TRANSACTION:
              omit(DBKey.TRANSACTION, <String>[DBKey.CATEGORY, DBKey.TAGS]),
      };
      if (version == 1) legacyTables.remove('budget_cycle_changes');
      await corrupt.writeAsString(jsonEncode(<String, dynamic>{
        ...document,
        'version': version,
        'tables': legacyTables,
      }));
      final BudgetBackup legacy = await repository.read(corrupt);
      expect(legacy.transactions, 1);
      final Map<String, dynamic> upgraded =
          jsonDecode(utf8.decode(legacy.encode())) as Map<String, dynamic>;
      final Map<String, dynamic> upgradedTables =
          upgraded['tables'] as Map<String, dynamic>;
      expect(upgradedTables[DBKey.ACCOUNT].single[DBKey.ACCOUNT_INACTIVE],
          version < 6 ? 0 : 1);
      expect(
          upgradedTables[DBKey.ACCOUNT].single[DBKey.ACCOUNT_TYPE], 'regular');
      if (version < 5) {
        expect(upgradedTables['recurring_bills'].single[billAutopayColumn],
            isNull);
      }
      expect(upgradedTables['recurring_bills'].single['frequency'],
          version >= 4 ? 'quarterly' : 'monthly');
      expect(upgradedTables[billInstallmentsTable].last['skipped'],
          version >= 4 ? 1 : 0);
    }
    final Map<String, dynamic> tables =
        document['tables'] as Map<String, dynamic>;
    final List<dynamic> schedules = tables['recurring_bills'] as List<dynamic>;
    schedules.clear();
    await corrupt.writeAsString(jsonEncode(document));
    await expectLater(repository.read(corrupt), throwsFormatException);
    expect((await target.query(DBKey.USER)).single['user_id'], 'target-user');

    final File blocked = File('${directory.path}/blocked');
    await blocked.writeAsString('');
    final BackupRepository cannotRecover = BackupRepository(
      database: target,
      recoveryDirectory: Directory(blocked.path),
    );
    await expectLater(
        cannotRecover.restore(preview), throwsA(isA<FileSystemException>()));
    expect((await target.query(DBKey.USER)).single['user_id'], 'target-user');

    await repository.restore(preview);
    expect((await target.query(DBKey.ACCOUNT)).single[DBKey.ACCOUNT_TYPE],
        'unregular');
    expect(
        (await target.query(DBKey.ACCOUNT)).single[DBKey.ACCOUNT_INACTIVE], 1);
    expect(
        (await target.query(DBKey.USER)).single['password'], 'device-password');
    expect((await target.query('notification_preferences')).single['value'],
        'true');
    final Map<String, dynamic> exportedAgain =
        jsonDecode(utf8.decode((await repository.export()).encode()))
            as Map<String, dynamic>;
    expect(
        exportedAgain['tables'],
        (jsonDecode(await file.readAsString())
            as Map<String, dynamic>)['tables']);

    await repository.restore(await repository.readRecovery());
    expect((await target.query(DBKey.USER)).single['user_id'], 'target-user');
    expect(await target.query(DBKey.TRANSACTION), isEmpty);
  });
}
