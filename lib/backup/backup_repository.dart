import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mybudget/util/app_logger.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../constant/db_keys.dart';
import '../model/budget_cycle.dart';
import '../model/transaction_labels.dart';
import '../repository/budget_cycle_repository.dart';
import '../resources/local_db.dart';
import '../resources/recurring_installment_migration.dart';

const Map<String, String> _columns = <String, String>{
  budgetCycleTable: 'effective_date start_day',
  DBKey.USER: 'id user_id name email created_at updated_at',
  DBKey.CURRENCY: 'id currency_id name symbol',
  DBKey.SETTINGS: 'id settings_id user_id first_install refresh_date '
      'currency_id last_transaction_budget created_at updated_at',
  DBKey.MONTHLY_SUMMARY: 'id monthly_summary_id user_id month year '
      'expense budget adjusted income balance created_at updated_at',
  DBKey.ACCOUNT: 'id account_id budget_series_id monthly_summary_id title '
      'budget expense balance adjusted income auto_deduct budget_alert_percent '
      'created_at updated_at user_id ${DBKey.ACCOUNT_INACTIVE} ${DBKey.ACCOUNT_TYPE}',
  DBKey.TRANSACTION: 'id transaction_id user_id account_id amount remarks '
      'transaction_date transaction_type created_at updated_at category tags',
  'recurring_bills':
      'bill_id budget_series_id name amount first_due paused generation_month '
          'frequency $billAutopayColumn',
  'recurring_bill_payments': 'bill_id due_month transaction_id account_id',
  billInstallmentsTable: 'recurring_bill_id due_date amount skipped',
  billAmountsTable: 'recurring_bill_id effective_due_date amount',
  installmentPaymentsTable:
      'recurring_bill_id due_date transaction_id account_id reversed_at',
};

const Set<String> _numbers = <String>{
  'budget',
  'income',
  'expense',
  'balance',
  'adjusted',
  'amount',
};

const Set<String> _integers = <String>{
  'start_day',
  'id',
  'month',
  'year',
  'first_install',
  'auto_deduct',
  'paused',
  'skipped',
  'budget_alert_percent',
  DBKey.ACCOUNT_INACTIVE,
};

const Map<String, Set<String>> _modelRequired = <String, Set<String>>{
  DBKey.USER: <String>{'name', 'email', 'created_at', 'updated_at'},
  DBKey.SETTINGS: <String>{
    'currency_id',
    'refresh_date',
    'created_at',
    'updated_at'
  },
  DBKey.CURRENCY: <String>{'name', 'symbol'},
  DBKey.ACCOUNT: <String>{
    'monthly_summary_id',
    'budget',
    'expense',
    'balance',
    DBKey.ACCOUNT_INACTIVE,
    DBKey.ACCOUNT_TYPE,
  },
  DBKey.TRANSACTION: <String>{'account_id', 'amount'},
  'recurring_bills': <String>{'frequency'},
  billInstallmentsTable: <String>{'skipped'},
};

class BudgetBackup {
  BudgetBackup._(this.createdAt, this._rows);

  final DateTime createdAt;
  final Map<String, List<Map<String, Object?>>> _rows;

  int get budgets => _rows[DBKey.ACCOUNT]!.length;
  int get transactions => _rows[DBKey.TRANSACTION]!.length;
  int get bills => _rows['recurring_bills']!.length;
  int get installments => _rows[billInstallmentsTable]!.length;

  Uint8List encode() => Uint8List.fromList(utf8.encode(jsonEncode(
        <String, Object>{
          'format': 'my-budget-backup',
          'version': 7,
          'createdAt': createdAt.toIso8601String(),
          'tables': _rows,
        },
      )));
}

class BackupRepository {
  BackupRepository({Database? database, Directory? recoveryDirectory})
      : _database = database ?? LocalDB().db,
        _recoveryDirectory = recoveryDirectory;

  static const int maxBytes = 32 * 1024 * 1024;
  final Database _database;
  final Directory? _recoveryDirectory;

  Future<File> _recoveryFile() async {
    final Directory directory =
        _recoveryDirectory ?? await getApplicationSupportDirectory();
    return File(path.join(directory.path, 'my-budget-recovery.json'));
  }

  Future<bool> hasRecovery() async => (await _recoveryFile()).exists();

  Future<BudgetBackup> export() => _database.transaction(_snapshot);

  Future<BudgetBackup> _snapshot(DatabaseExecutor database) async {
    final Map<String, List<Map<String, Object?>>> rows =
        <String, List<Map<String, Object?>>>{};
    for (final MapEntry<String, String> entry in _columns.entries) {
      rows[entry.key] = await database.query(
        entry.key,
        columns: entry.value.split(' '),
      );
    }
    return BudgetBackup._(DateTime.now().toUtc(), rows);
  }

  Future<BudgetBackup> readRecovery() async => read(await _recoveryFile());

  Future<BudgetBackup> read(File file) async {
    final BytesBuilder bytes = BytesBuilder(copy: false);
    await for (final List<int> chunk in file.openRead()) {
      if (bytes.length + chunk.length > maxBytes) {
        throw const FormatException('Backup files must be 32 MiB or smaller.');
      }
      bytes.add(chunk);
    }

    final BudgetBackup backup = _decode(bytes.takeBytes());
    await _validateDatabase(backup);
    return backup;
  }

  BudgetBackup _decode(Uint8List bytes) {
    final Object? document = jsonDecode(utf8.decode(bytes));
    if (document is! Map<String, dynamic> ||
        document['format'] != 'my-budget-backup') {
      throw const FormatException('This file is not a My Budgeter backup.');
    }
    final Object? version = document['version'];
    if (version is! int || version < 1 || version > 7) {
      throw const FormatException('This backup version is unsupported.');
    }
    final bool legacy = version == 1;
    final Object? timestamp = document['createdAt'];
    final DateTime? createdAt =
        timestamp is String ? DateTime.tryParse(timestamp) : null;
    final Object? tables = document['tables'];
    if (createdAt == null ||
        tables is! Map<String, dynamic> ||
        tables.length != _columns.length - (legacy ? 1 : 0)) {
      throw const FormatException('The backup is missing required data.');
    }

    final Map<String, List<Map<String, Object?>>> rows =
        <String, List<Map<String, Object?>>>{};
    for (final MapEntry<String, String> table in _columns.entries) {
      final Object? values = legacy && table.key == budgetCycleTable
          ? <dynamic>[]
          : tables[table.key];
      final List<String> columns = table.value.split(' ');
      if ((version == 1 || version == 2) && table.key == DBKey.TRANSACTION) {
        columns.removeWhere((String column) =>
            column == DBKey.CATEGORY || column == DBKey.TAGS);
      }
      if (version < 4) {
        if (table.key == 'recurring_bills') {
          columns.remove('frequency');
        }
        if (table.key == billInstallmentsTable) {
          columns.remove('skipped');
        }
      }
      if (version < 5 && table.key == 'recurring_bills') {
        columns.remove(billAutopayColumn);
      }
      if (version < 6 && table.key == DBKey.ACCOUNT) {
        columns.remove(DBKey.ACCOUNT_INACTIVE);
      }
      if (version < 7 && table.key == DBKey.ACCOUNT) {
        columns.remove(DBKey.ACCOUNT_TYPE);
      }
      if (values is! List<dynamic>) {
        throw const FormatException('The backup is missing required records.');
      }
      rows[table.key] = values.map((dynamic value) {
        if (value is! Map<String, dynamic> || value.length != columns.length) {
          throw const FormatException('The backup contains an invalid record.');
        }
        return <String, Object?>{
          for (final String column in columns)
            column: _validateValue(column, value, table.key),
          if (!columns.contains(DBKey.CATEGORY) &&
              table.key == DBKey.TRANSACTION)
            DBKey.CATEGORY: null,
          if (!columns.contains(DBKey.TAGS) && table.key == DBKey.TRANSACTION)
            DBKey.TAGS: null,
          if (version < 4 && table.key == 'recurring_bills')
            'frequency': 'monthly',
          if (version < 4 && table.key == billInstallmentsTable) 'skipped': 0,
          if (version < 5 && table.key == 'recurring_bills')
            billAutopayColumn: null,
          if (version < 6 && table.key == DBKey.ACCOUNT)
            DBKey.ACCOUNT_INACTIVE: 0,
          if (version < 7 && table.key == DBKey.ACCOUNT)
            DBKey.ACCOUNT_TYPE: 'regular',
        };
      }).toList();
    }
    if (rows[DBKey.USER]!.length != 1 || rows[DBKey.SETTINGS]!.length > 1) {
      throw const FormatException('The backup must contain one local profile.');
    }
    _validatePayments(rows);
    final List<CycleChange> changes = <CycleChange>[];
    final List<Map<String, Object?>> rules = rows[budgetCycleTable]!
      ..sort((Map<String, Object?> a, Map<String, Object?> b) =>
          (a['effective_date'] as String? ?? '')
              .compareTo(b['effective_date'] as String? ?? ''));
    for (final Map<String, Object?> rule in rules) {
      final Object? raw = rule['effective_date'];
      final DateTime? date = raw is String ? DateTime.tryParse(raw) : null;
      final Object? day = rule['start_day'];
      if (date == null ||
          budgetDateKey(date) != raw ||
          day is! int ||
          day < 1 ||
          day > 31 ||
          BudgetCycleSchedule(changes).at(dayBefore(date)).end != date) {
        throw const FormatException(
            'The backup contains an invalid budget cycle.');
      }
      changes.add((effective: date, day: day));
    }
    return BudgetBackup._(createdAt, rows);
  }

  Object? _validateValue(
      String column, Map<String, dynamic> row, String table) {
    final Object? value = row[column];
    final bool number = _numbers.contains(column);
    final bool integer = _integers.contains(column);
    if (!row.containsKey(column) ||
        (value == null && (_modelRequired[table]?.contains(column) ?? false)) ||
        (value != null &&
            (number
                ? value is! num || !value.isFinite
                : integer
                    ? value is! int
                    : value is! String))) {
      throw const FormatException('The backup contains an invalid field.');
    }

    if (table == DBKey.TRANSACTION && column == DBKey.TAGS) {
      decodeTransactionTags(value as String?);
    }
    if (column == DBKey.ACCOUNT_INACTIVE && value != 0 && value != 1) {
      throw const FormatException(
          'The backup contains an invalid account status.');
    }
    if (column == DBKey.ACCOUNT_TYPE &&
        value != 'regular' &&
        value != 'unregular') {
      throw const FormatException(
          'The backup contains an invalid account type.');
    }
    if (column == billAutopayColumn && value is String) {
      final DateTime? date = DateTime.tryParse(value);
      if (date == null || billDateKey(date) != value) {
        throw const FormatException(
            'The backup contains an invalid autopay date.');
      }
    }

    final bool requiresTimestamp =
        table == DBKey.ACCOUNT || table == DBKey.TRANSACTION;
    if ((column == DBKey.CREATED_AT || column == DBKey.UPDATED_AT) &&
        requiresTimestamp &&
        (value is! String || DateTime.tryParse(value) == null)) {
      throw const FormatException('The backup contains an invalid timestamp.');
    }
    if (column == DBKey.TRANSACTION_DATE ||
        column == 'first_due' ||
        column == 'due_date' ||
        column == 'effective_due_date' ||
        column == 'generation_month' ||
        column == 'effective_date') {
      if (value is String &&
          !(column == DBKey.TRANSACTION_DATE && value.isEmpty) &&
          DateTime.tryParse(value) == null) {
        throw const FormatException('The backup contains an invalid date.');
      }
    }
    if (column == DBKey.MONTH && value is int && (value < 1 || value > 12)) {
      throw const FormatException('The backup contains an invalid month.');
    }
    return value;
  }

  void _validatePayments(Map<String, List<Map<String, Object?>>> rows) {
    final Set<Object?> bills = rows['recurring_bills']!
        .map((Map<String, Object?> row) => row['bill_id'])
        .toSet();
    final Set<(Object?, Object?)> installments = rows[billInstallmentsTable]!
        .map((Map<String, Object?> row) =>
            (row['recurring_bill_id'], row['due_date']))
        .toSet();
    final Set<(Object?, Object?)> skipped = rows[billInstallmentsTable]!
        .where((row) => row['skipped'] == 1)
        .map((row) => (row['recurring_bill_id'], row['due_date']))
        .toSet();
    final Map<Object?, Map<String, Object?>> transactions =
        <Object?, Map<String, Object?>>{
      for (final Map<String, Object?> row in rows[DBKey.TRANSACTION]!)
        row['transaction_id']: row,
    };
    for (final String table in <String>[
      billInstallmentsTable,
      billAmountsTable,
      installmentPaymentsTable
    ]) {
      for (final Map<String, Object?> row in rows[table]!) {
        if (!bills.contains(row['recurring_bill_id'])) {
          throw const FormatException(
              'A bill record has no matching schedule.');
        }
      }
    }
    for (final Map<String, Object?> row in rows[installmentPaymentsTable]!) {
      final Object? transactionId = row['transaction_id'];
      final Map<String, Object?>? entry = transactions[transactionId];
      if (!installments.contains((row['recurring_bill_id'], row['due_date'])) ||
          (row['reversed_at'] == null &&
              skipped.contains((row['recurring_bill_id'], row['due_date']))) ||
          (row['reversed_at'] == null &&
              transactionId != null &&
              (entry == null ||
                  entry['account_id'] != row['account_id'] ||
                  (entry['transaction_type'] ?? 'expense') == 'income'))) {
        throw const FormatException(
            'A saved bill payment has an invalid link.');
      }
    }
  }

  Future<void> _validateDatabase(BudgetBackup backup) async {
    // Use the installed schema, never SQL from the selected file.
    final List<Map<String, Object?>> schema = await _database.rawQuery(
      'SELECT sql FROM sqlite_master WHERE sql IS NOT NULL AND tbl_name IN '
      '(${List<String>.filled(_columns.length, '?').join(',')}) '
      "ORDER BY CASE type WHEN 'table' THEN 0 WHEN 'index' THEN 1 ELSE 2 END",
      _columns.keys.toList(),
    );
    final Database scratch = await openDatabase(
      inMemoryDatabasePath,
      singleInstance: false,
    );
    try {
      for (final Map<String, Object?> item in schema) {
        await scratch.execute(item['sql']! as String);
      }
      await scratch.transaction(
        (Transaction transaction) => _insert(transaction, backup),
      );
    } on DatabaseException {
      AppLogger.error('Backup database operation failed');
      throw const FormatException(
          'The backup contains conflicting or incomplete records.');
    } finally {
      await scratch.close();
    }
  }

  Future<void> _insert(
    DatabaseExecutor database,
    BudgetBackup backup, {
    String password = '',
  }) async {
    final Batch batch = database.batch();
    for (final String table in _columns.keys) {
      for (final Map<String, Object?> row in backup._rows[table]!) {
        batch.insert(table, <String, Object?>{
          ...row,
          if (table == DBKey.USER) DBKey.PASSWORD: password,
        });
      }
    }
    await batch.commit(noResult: true);
  }

  Future<void> restore(BudgetBackup backup) async {
    final File recovery = await _recoveryFile();
    await _database.transaction((Transaction transaction) async {
      final BudgetBackup current = await _snapshot(transaction);
      final List<Map<String, Object?>> credentials = await transaction.query(
        DBKey.USER,
        columns: <String>[DBKey.PASSWORD],
        limit: 1,
      );
      final String password = credentials.isEmpty
          ? ''
          : credentials.single[DBKey.PASSWORD]?.toString() ?? '';

      final Uint8List recoveryBytes = current.encode();
      if (recoveryBytes.length > maxBytes) {
        throw const FormatException(
          'Current data exceeds the recovery file limit. No data was replaced.',
        );
      }
      await recovery.parent.create(recursive: true);
      final File pending = File('${recovery.path}.tmp');
      await pending.writeAsBytes(recoveryBytes, flush: true);
      await pending.rename(recovery.path);

      for (final String table in _columns.keys.toList().reversed) {
        await transaction.delete(table);
      }
      await _insert(transaction, backup, password: password);
    });
    AppLogger.info('Backup restored', action: 'restore_backup');
  }
}
