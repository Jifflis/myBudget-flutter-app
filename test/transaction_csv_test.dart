import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/export/transaction_csv.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/transaction.dart';
import 'package:mybudget/repository/transaction_repository.dart';
import 'package:mybudget/view/dialog/transaction_csv_dialog.dart';
import 'package:mybudget/view/widget/transaction_csv_button.dart';

class ExportTestRepository extends Fake implements TransactionRepository {
  ExportTestRepository(this.entries);

  final List<Transaction> entries;
  List<dynamic>? args;

  @override
  Future<List<Transaction>> getTransactions({
    String? where,
    List<dynamic> whereArgs = const <dynamic>[],
  }) async {
    args = whereArgs;
    return entries;
  }
}

class ExportTestFilePicker extends FilePicker {
  String? savedFileName;
  Uint8List? savedBytes;
  int attempts = 0;

  @override
  Future<String?> saveFile({
    String? dialogTitle,
    String? fileName,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Uint8List? bytes,
    bool lockParentWindow = false,
  }) async {
    attempts += 1;
    if (attempts == 1) return null;
    if (attempts == 2) throw StateError('Write failed');
    savedFileName = fileName;
    savedBytes = bytes;
    return '/tmp/$fileName';
  }
}

Transaction _entry(
  String id,
  DateTime date,
  String series,
  String title, {
  String? remarks,
}) {
  return Transaction(
    transactionID: id,
    userID: 'user',
    accountID: id,
    remarks: remarks,
    amount: 12.5,
    transactionType: 'expense',
    category: 'Dining',
    tags: <String>['weekend', 'family'],
    date: date,
    account: Account(
      accountId: id,
      budgetSeriesId: series,
      title: title,
      summaryId: '',
      userId: 'user',
    ),
  );
}

void main() {
  test('CSV preserves amounts and escapes spreadsheet cells', () async {
    final ExportTestRepository repository = ExportTestRepository(<Transaction>[
      _entry('3', DateTime(2026, 2, 1), 'food', 'Pagkain', remarks: ' =1+2'),
      _entry('2', DateTime(2026, 2, 1), 'rent', 'Rent'),
      _entry('1', DateTime(2026, 1, 31, 23, 59, 59), 'food', 'Food',
          remarks: 'Dinner, "shared"\n₱'),
    ]);

    final TransactionCsv csv = await TransactionCsv.load(
      repository,
      start: DateTime(2026, 1, 31),
      end: DateTime(2026, 2, 1),
      currency: 'PHP',
    );

    expect(repository.args, <String>['2026-01-31', '2026-02-02']);
    expect(csv.accounts, <String, String>{'food': 'Pagkain', 'rent': 'Rent'});
    expect(csv.count(null), 3);
    expect(csv.count('food'), 2);
    final Uint8List bytes = csv.encode(accountId: 'food');
    expect(bytes.take(3), <int>[0xef, 0xbb, 0xbf]);
    expect(
      utf8.decode(bytes),
      'Date,Account,Type,Amount,Currency,Remarks,Category,Tags\r\n'
      '2026-01-31 23:59:59,Food,expense,12.5,PHP,"Dinner, ""shared""\n₱",Dining,"weekend, family"\r\n'
      "2026-02-01 00:00:00,Pagkain,expense,12.5,PHP,' =1+2,Dining,\"weekend, family\"\r\n",
    );
  });

  testWidgets('export dialog can filter, cancel the file picker, and retry',
      (WidgetTester tester) async {
    final ExportTestFilePicker picker = ExportTestFilePicker();
    FilePicker.platform = picker;
    final ExportTestRepository repository = ExportTestRepository(<Transaction>[
      _entry('1', DateTime(2026, 1, 1), 'food', 'Food'),
      _entry('2', DateTime(2026, 1, 3), 'rent', 'Rent'),
    ]);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () => showDialog<bool>(
              context: context,
              builder: (_) => TransactionCsvDialog(
                repository: repository,
                initialRange: DateTimeRange<DateTime>(
                  start: DateTime(2026, 1, 1),
                  end: DateTime(2026, 1, 3),
                ),
                currency: 'PHP',
              ),
            ),
            child: const Text('Export CSV'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Export CSV'));
    await tester.pumpAndSettle();
    expect(find.text('2 transactions'), findsOneWidget);

    await tester.tap(find.text('All budget accounts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food').last);
    await tester.pumpAndSettle();
    expect(find.text('1 transaction'), findsOneWidget);

    await tester.tap(find.text('Save CSV'));
    await tester.pumpAndSettle();
    expect(find.text('Export transactions'), findsOneWidget);
    expect(
        find.text('Could not save the CSV. Please try again.'), findsNothing);

    await tester.tap(find.text('Save CSV'));
    await tester.pumpAndSettle();
    expect(
        find.text('Could not save the CSV. Please try again.'), findsOneWidget);

    await tester.tap(find.text('Save CSV'));
    await tester.pumpAndSettle();
    expect(find.text('Export transactions'), findsNothing);
    expect(picker.savedFileName,
        'my-budget-transactions-2026-01-01-to-2026-01-03.csv');
    final String saved = utf8.decode(picker.savedBytes!);
    expect(saved, contains(',Food,'));
    expect(saved, isNot(contains(',Rent,')));
  });
  testWidgets('contextual export saves the supplied transaction only',
      (WidgetTester tester) async {
    final ExportTestFilePicker picker = ExportTestFilePicker()..attempts = 2;
    FilePicker.platform = picker;
    final Transaction entry = _entry(
      'single',
      DateTime(2026, 1, 3),
      'food',
      'Food',
      remarks: 'The open transaction',
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          actions: <Widget>[
            TransactionCsvButton(
              loadEntries: () => <Transaction>[entry],
              currency: 'PHP',
              fileName: 'my-budget-transaction-2026-01-03.csv',
            ),
          ],
        ),
      ),
    ));
    await tester.tap(find.byTooltip('Export CSV'));
    await tester.pumpAndSettle();

    final String saved = utf8.decode(picker.savedBytes!);
    expect(saved.split('\r\n').where((String line) => line.isNotEmpty),
        hasLength(2));
    expect(saved, contains(',Food,expense,12.5,PHP,The open transaction,'));
    expect(picker.savedFileName, 'my-budget-transaction-2026-01-03.csv');
    expect(find.text('CSV saved.'), findsOneWidget);
  });
}
