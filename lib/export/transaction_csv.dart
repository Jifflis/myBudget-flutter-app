import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:mybudget/util/app_logger.dart';

import '../constant/db_keys.dart';
import '../model/budget_cycle.dart';
import '../model/transaction.dart';
import '../repository/transaction_repository.dart';

class TransactionCsv {
  TransactionCsv._(this._entries, this._currency);

  final List<Transaction> _entries;
  final String _currency;

  static final RegExp _csvSpecial = RegExp(r'[",\r\n]');
  static final RegExp _formula = RegExp(r'^\s*[=+\-@＝＋－＠]');

  static Future<TransactionCsv> load(
    TransactionRepository repository, {
    required DateTime start,
    required DateTime end,
    required String currency,
  }) async {
    const String date =
        "COALESCE(NULLIF(${DBKey.TRANSACTION_DATE}, ''), ${DBKey.UPDATED_AT})";
    final List<Transaction> entries = await repository.getTransactions(
      where: '$date >= ? AND $date < ?',
      whereArgs: <String>[
        budgetDateKey(start),
        budgetDateKey(DateTime(end.year, end.month, end.day + 1)),
      ],
    );
    return TransactionCsv.fromEntries(entries, currency: currency);
  }

  factory TransactionCsv.fromEntries(
    Iterable<Transaction> entries, {
    required String currency,
  }) {
    final List<Transaction> sorted = List<Transaction>.of(entries)
      ..sort((Transaction a, Transaction b) {
        final int dateOrder = _dateOf(a).compareTo(_dateOf(b));
        return dateOrder == 0
            ? a.transactionID.compareTo(b.transactionID)
            : dateOrder;
      });
    return TransactionCsv._(sorted, currency);
  }

  Map<String, String> get accounts {
    final Map<String, (String, DateTime)> latest = <String, (String, DateTime)>{
      for (final Transaction entry in _entries)
        _accountId(entry): (_accountName(entry), _dateOf(entry)),
    };
    final Map<String, int> counts = <String, int>{};
    for (final (String name, _) in latest.values) {
      counts.update(name.toLowerCase(), (int count) => count + 1,
          ifAbsent: () => 1);
    }
    final DateFormat shortDate = DateFormat.yMMMd();
    final List<MapEntry<String, String>> labels = latest.entries.map((entry) {
      final (String name, DateTime date) = entry.value;
      return MapEntry<String, String>(
        entry.key,
        counts[name.toLowerCase()] == 1
            ? name
            : '$name · ${shortDate.format(date)}',
      );
    }).toList()
      ..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));
    return Map<String, String>.fromEntries(labels);
  }

  Iterable<Transaction> _matching(String? accountId) => accountId == null
      ? _entries
      : _entries.where((Transaction entry) => _accountId(entry) == accountId);

  int count(String? accountId) => _matching(accountId).length;

  Future<String?> save({required String fileName, String? accountId}) async {
    final String? path = await FilePicker.platform.saveFile(
      dialogTitle: 'Save transaction CSV',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: const <String>['csv'],
      bytes: encode(accountId: accountId),
    );
    if (path != null) {
      AppLogger.info('Transactions exported', action: 'export_transaction');
    }
    return path;
  }

  Uint8List encode({String? accountId}) {
    final StringBuffer csv = StringBuffer(
      '\uFEFFDate,Account,Type,Amount,Currency,Remarks,Category,Tags\r\n',
    );
    for (final Transaction entry in _matching(accountId)) {
      final List<String> cells = <String>[
        _dateOf(entry)
            .toIso8601String()
            .split('.')
            .first
            .replaceFirst('T', ' '),
        _textCell(_accountName(entry)),
        _textCell(entry.transactionType),
        entry.amount.toString(),
        _textCell(_currency),
        _textCell(entry.remarks ?? ''),
        _textCell(entry.category ?? ''),
        _textCell(entry.tags.join(', ')),
      ];
      csv
        ..write(cells.join(','))
        ..write('\r\n');
    }
    return Uint8List.fromList(utf8.encode(csv.toString()));
  }

  static DateTime _dateOf(Transaction entry) => entry.date ?? entry.updatedAT!;

  static String _accountId(Transaction entry) =>
      entry.account?.budgetSeriesId ?? entry.accountID;

  static String _accountName(Transaction entry) =>
      entry.account?.title ?? 'Unavailable budget';

  static String _textCell(String value) {
    final String text = _formula.hasMatch(value) ? "'$value" : value;
    return _csvSpecial.hasMatch(text)
        ? '"${text.replaceAll('"', '""')}"'
        : text;
  }
}
