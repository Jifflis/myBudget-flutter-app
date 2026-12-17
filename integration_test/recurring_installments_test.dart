import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mybudget/constant/db_keys.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/bill_installment.dart';
import 'package:mybudget/model/budget_cycle.dart';
import 'package:mybudget/model/recurring_bill.dart';
import 'package:mybudget/model/transaction.dart' as model;
import 'package:mybudget/repository/acount_repository.dart';
import 'package:mybudget/repository/recurring_bill_repository.dart';
import 'package:mybudget/repository/transaction_repository.dart';
import 'package:mybudget/repository/upcoming_bill_preferences.dart';
import 'package:mybudget/resources/local_db.dart';
import 'package:mybudget/resources/migrations_script.dart';
import 'package:mybudget/resources/recurring_installment_migration.dart';
import 'package:mybudget/util/id_util.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('1,000 autopay installments allow reads during catch-up',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('autopay-batches');
    final LocalDB local = LocalDB();
    await local.initialize(databasePath: '${directory.path}/budget.db');
    final Database db = local.db;
    addTearDown(() async {
      await db.close();
      await directory.delete(recursive: true);
    });

    const int total = 1000;
    final DateTime today = DateTime.now();
    final String day = billDateKey(today);
    final String period = budgetCycles.at(today).id;
    await db.insert(
      DBKey.ACCOUNT,
      Account(
        accountId: 'bulk-account',
        budgetSeriesId: 'bulk-series',
        title: 'Bills',
        summaryId: period,
        userId: 'local',
        budget: 2000,
        balance: 2000,
      ).toJson(),
    );
    final Batch fixture = db.batch();
    for (int index = 0; index < total; index++) {
      fixture.insert('recurring_bills', <String, Object>{
        'bill_id': 'bulk-$index',
        'budget_series_id': 'bulk-series',
        'name': 'Bill $index',
        'amount': 1,
        'first_due': day,
        'paused': 0,
        billAutopayColumn: day,
      });
    }
    await fixture.commit(noResult: true);

    final RecurringBillRepository bills = RecurringBillRepository(db);
    final Stopwatch stopwatch = Stopwatch()..start();
    bool finished = false;
    final Future<int> recording = bills
        .recordDueAutopay(through: today)
        .whenComplete(() => finished = true);
    bool readBetweenBatches = false;
    while (!finished && !readBetweenBatches) {
      final int count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM $installmentPaymentsTable'),
      )!;
      readBetweenBatches = count > 0 && count < total;
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(await recording, total);
    stopwatch.stop();
    print(
        'Recorded $total installments in ${stopwatch.elapsedMilliseconds} ms.');
    expect(readBetweenBatches, isTrue);
    expect(await bills.recordDueAutopay(through: today), 0);
    expect((await db.query(DBKey.ACCOUNT)).single[DBKey.BALANCE], 1000);
  });

  testWidgets('autopay catches up once and leaves ineligible installments open',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('autopay-installments');
    final LocalDB local = LocalDB();
    await local.initialize(databasePath: '${directory.path}/budget.db');
    final Database db = local.db;
    addTearDown(() async {
      await db.close();
      await directory.delete(recursive: true);
    });

    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime yesterday = DateTime(now.year, now.month, now.day - 1);
    final DateTime nextMonth = DateTime(now.year, now.month + 1);
    final DateTime catchUp = DateTime(now.year, now.month + 1, 2);
    final String currentPeriod = budgetCycles.at(today).id;
    final String futurePeriod = budgetCycles.at(nextMonth).id;
    for (final String period in <String>{currentPeriod, futurePeriod}) {
      await db.insert(
        DBKey.ACCOUNT,
        Account(
          accountId: 'utilities-$period',
          budgetSeriesId: 'autopay-utilities',
          title: 'Utilities',
          summaryId: period,
          userId: 'local',
          budget: 500,
          balance: 500,
        ).toJson(),
      );
      await db.insert(DBKey.MONTHLY_SUMMARY, <String, Object>{
        DBKey.MONTHLY_SUMMARY_ID: period,
        DBKey.USER_ID: 'local',
        DBKey.CREATED_AT: today.toIso8601String(),
        DBKey.UPDATED_AT: today.toIso8601String(),
      });
    }
    final RecurringBillRepository bills = RecurringBillRepository(db);
    Future<void> save(String id, DateTime date, {bool autopay = true}) =>
        bills.save(RecurringBill(
          id: id,
          budgetSeriesId: 'autopay-utilities',
          name: id,
          amount: 20,
          firstDue: date,
          autopay: autopay,
          frequency: BillFrequency.yearly,
        ));
    await save('due today', today);
    await save('old overdue', yesterday);
    await save('next month', nextMonth);
    await save('manual', today, autopay: false);
    await save('paused', today);
    await bills.pause('paused', at: today);
    await save('skipped', today);
    await bills.setSkipped(
      (await bills.installments()).singleWhere(
        (BillInstallment item) => item.bill.id == 'skipped',
      ),
      skipped: true,
    );
    await save('already paid', today);
    await bills.recordPayment(
      billId: 'already paid',
      due: today,
      amount: 25,
      paymentDate: today,
    );

    expect(await bills.recordDueAutopay(through: today), 1);
    expect(await bills.recordDueAutopay(through: today), 0);
    final List<Map<String, Object?>> todayExpenses =
        await db.query(DBKey.TRANSACTION, orderBy: DBKey.AMOUNT);
    expect(todayExpenses.map((Map<String, Object?> row) => row[DBKey.REMARKS]),
        <String>['due today', 'already paid']);

    await db.delete(DBKey.TRANSACTION,
        where: '${DBKey.TRANSACTION_ID} = ?',
        whereArgs: <Object>[todayExpenses.first[DBKey.TRANSACTION_ID]!]);
    expect(await bills.recordDueAutopay(through: catchUp), 1);
    expect(await bills.recordDueAutopay(through: catchUp), 0);
    final Map<String, Object?> caughtUp = (await db.query(
      DBKey.TRANSACTION,
      where: '${DBKey.REMARKS} = ?',
      whereArgs: <String>['next month'],
    ))
        .single;
    expect(
        DateTime.parse(caughtUp[DBKey.TRANSACTION_DATE]! as String), nextMonth);
    expect(caughtUp[DBKey.ACCOUNT_ID], 'utilities-$futurePeriod');
    expect(
        (await db.query(DBKey.MONTHLY_SUMMARY,
                where: '${DBKey.MONTHLY_SUMMARY_ID} = ?',
                whereArgs: <String>[futurePeriod]))
            .single[DBKey.EXPENSE],
        20);
    expect(await db.query(DBKey.TRANSACTION), hasLength(2));
  });

  testWidgets('upcoming window includes its end date across a month boundary',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('upcoming-installments');
    final LocalDB local = LocalDB();
    await local.initialize(databasePath: '${directory.path}/budget.db');
    final Database db = local.db;
    addTearDown(() async {
      await db.close();
      await directory.delete(recursive: true);
    });

    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month + 1, 0);
    final DateTime end = UpcomingBillPreferences.endDate(
        today, UpcomingBillPreferences.defaultDays);
    final DateTime outside = DateTime(end.year, end.month, end.day + 1);
    final Account account = Account(
      accountId: 'upcoming-utilities',
      budgetSeriesId: 'upcoming-utilities-series',
      title: 'Utilities',
      summaryId: monthlySummaryID(date: now),
      userId: 'local',
    );
    await db.insert(DBKey.ACCOUNT, account.toJson());
    final RecurringBillRepository bills = RecurringBillRepository(db);

    for (final DateTime due in <DateTime>[today, end, outside]) {
      await bills.save(RecurringBill(
        id: billDateKey(due),
        budgetSeriesId: account.budgetSeriesId,
        name: 'Utilities due ${billDateKey(due)}',
        amount: 20,
        firstDue: due,
      ));
    }

    Future<List<BillInstallment>> load() =>
        bills.installments(through: today, upcomingThrough: end);

    final List<BillInstallment> installments = await load();
    expect(installments.map((BillInstallment item) => item.dueDate),
        <DateTime>[today, end]);
    expect(await db.query(billInstallmentsTable), hasLength(1));

    await bills.editAmount(installments.last, 25, future: false);
    expect((await load()).last.amount, 25);
    await bills.setSkipped(installments.last, skipped: true);
    final List<BillInstallment> afterSkip = await load();
    expect(afterSkip, hasLength(2));
    expect(afterSkip.last.skipped, isTrue);
  });

  testWidgets(
      'migrate linked history and the known obligation without inferring gaps',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('legacy_installments');
    final String path = '${directory.path}/budget.db';
    final Database legacy = await openDatabase(path, version: 5,
        onCreate: (Database db, int version) async {
      await db.execute('''
        CREATE TABLE ${DBKey.ACCOUNT} (
          ${DBKey.ACCOUNT_ID} TEXT PRIMARY KEY,
          ${DBKey.TITLE} TEXT,
          ${DBKey.MONTHLY_SUMMARY_ID} TEXT,
          ${DBKey.AUTO_DEDUCT} INTEGER,
          ${DBKey.EXPENSE} REAL,
          ${DBKey.BUDGET} REAL,
          ${DBKey.BALANCE} REAL,
          ${DBKey.UPDATED_AT} TEXT
        )
        ''');
      await db.execute('''
        CREATE TABLE ${DBKey.TRANSACTION} (
          ${DBKey.TRANSACTION_ID} TEXT PRIMARY KEY,
          ${DBKey.ACCOUNT_ID} TEXT,
          ${DBKey.TRANSACTION_TYPE} TEXT,
          ${DBKey.AMOUNT} REAL,
          ${DBKey.TRANSACTION_DATE} TEXT,
          ${DBKey.UPDATED_AT} TEXT
        )
        ''');
      for (final String statement in migrationScript4) {
        await db.execute(statement);
      }
      await db.insert(DBKey.ACCOUNT, <String, Object>{
        DBKey.ACCOUNT_ID: 'historical-housing',
        DBKey.BUDGET_SERIES_ID: 'housing',
        DBKey.TITLE: 'Housing',
        DBKey.MONTHLY_SUMMARY_ID: '3-2024',
        DBKey.AUTO_DEDUCT: 0,
        DBKey.BUDGET: 300,
        DBKey.EXPENSE: 110,
        DBKey.BALANCE: 190,
      });
      await db.insert('recurring_bills', <String, Object>{
        'bill_id': 'legacy-rent',
        'budget_series_id': 'housing',
        'name': 'Rent',
        'amount': 100,
        'first_due': '2024-01-31',
        'paused': 1,
      });
      await db.insert('recurring_bills', <String, Object>{
        'bill_id': 'legacy-active',
        'budget_series_id': 'housing',
        'name': 'Active bill',
        'amount': 25,
        'first_due': '2024-01-15',
        'paused': 0,
      });
      await db.insert(DBKey.TRANSACTION, <String, Object>{
        DBKey.TRANSACTION_ID: 'known',
        DBKey.ACCOUNT_ID: 'historical-housing',
        DBKey.TRANSACTION_TYPE: 'expense',
        DBKey.AMOUNT: 110,
        DBKey.TRANSACTION_DATE: '2024-03-31 12:00:00',
      });
      for (final (String month, String id) in <(String, String)>[
        ('2024-01', 'missing'),
        ('2024-03', 'known'),
      ]) {
        await db.insert('recurring_bill_payments', <String, Object>{
          'bill_id': 'legacy-rent',
          'due_month': month,
          'transaction_id': id,
          'account_id': 'historical-housing',
        });
      }
    });
    await legacy.close();

    final LocalDB local = LocalDB();
    await local.initialize(databasePath: path);
    addTearDown(() async {
      await local.db.close();
      await directory.delete(recursive: true);
    });
    final List<BillInstallment> all =
        await localRecurringBills().installments();
    final List<BillInstallment> items = all
        .where((BillInstallment item) => item.bill.id == 'legacy-rent')
        .toList();
    final DateTime now = DateTime.now();
    expect(
      all
          .where((BillInstallment item) => item.bill.id == 'legacy-active')
          .map((BillInstallment item) => item.dueDate),
      <DateTime>[DateTime(2024, 1, 15), DateTime(now.year, now.month, 15)],
    );
    expect(items.map((BillInstallment item) => item.dueDate), <DateTime>[
      DateTime(2024, 1, 31),
      DateTime(2024, 3, 31),
      DateTime(2024, 4, 30),
    ]);
    expect(items.map((BillInstallment item) => item.paid),
        <bool>[true, true, false]);
    expect(items.first.paymentDate, isNull);
    expect(items.first.bill.frequency, BillFrequency.monthly);
    expect(items.every((BillInstallment item) => !item.skipped), isTrue);
    expect(items[1].paidAmount, 110);
    expect((await local.db.query(DBKey.ACCOUNT)).single[DBKey.BALANCE], 190);
    expect(await local.db.query(DBKey.TRANSACTION), hasLength(1));
    await local.db.close();
    await local.initialize(databasePath: path);
    expect(await localRecurringBills().installments(), hasLength(5));
  });

  testWidgets(
      'catch up installments, pay ahead, edit amounts, pause and reverse',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('installments');
    final LocalDB local = LocalDB();
    await local.initialize(databasePath: '${directory.path}/budget.db');
    addTearDown(() async {
      await local.db.close();
      await directory.delete(recursive: true);
    });

    final DateTime today = DateTime.now();
    DateTime due(int offset) => DateTime(today.year, today.month + offset, 1);
    final AccountRepository accounts = AccountRepository();
    final RecurringBillRepository bills = localRecurringBills();
    final TransactionRepository transactions = TransactionRepository();

    Account budget(DateTime date) => Account(
          accountId: 'rent-${monthlySummaryID(date: date)}',
          budgetSeriesId: 'housing',
          title: 'Housing',
          summaryId: monthlySummaryID(date: date),
          userId: 'local',
          budget: 1000,
          balance: 1000,
        );
    final Account current = budget(today);
    await accounts.upsert(current);
    await accounts.upsert(budget(due(3)));

    final RecurringBill bill = RecurringBill(
      id: 'rent',
      budgetSeriesId: current.budgetSeriesId,
      name: 'Rent',
      amount: 100,
      firstDue: due(-2),
    );
    await bills.save(bill);
    await bills.generateInstallments();
    List<BillInstallment> items = await bills.installments();
    expect(items.map((BillInstallment item) => item.dueDate), <DateTime>[
      due(-2),
      due(-1),
      due(0),
    ]);

    Future<List<DateTime>> reminderDates() => bills.unpaidReminderDates(
          today: today,
          through: DateTime(today.year, today.month + 4),
        );

    final List<DateTime> projected = await reminderDates();
    expect(projected, containsAll(<DateTime>[due(0), due(1), due(2)]));
    expect(await bills.installments(), hasLength(3));
    final BillInstallment advance = await bills.advanceDraft(bill, due(1));
    expect(await bills.installments(), hasLength(3));
    expect(
        await bills.recordPayment(
          billId: bill.id,
          due: advance.dueDate,
          amount: 90,
          paymentDate: today,
        ),
        isTrue);
    expect(
        await bills.recordPayment(
          billId: bill.id,
          due: advance.dueDate,
          amount: 90,
          paymentDate: today,
        ),
        isFalse);
    items = await bills.installments();
    expect(items.where((BillInstallment item) => item.paid).single.dueDate,
        due(1));
    expect(await reminderDates(), isNot(contains(due(1))));
    expect(items.first.paid, isFalse);
    expect((await accounts.getAccount(current.accountId))!.balance, 910);
    final model.Transaction payment =
        (await transactions.getTransactions()).single;
    expect(payment.isBillPayment, isTrue);
    expect(payment.accountID, current.accountId);
    expect(monthlySummaryID(date: payment.date), monthlySummaryID(date: today));

    await bills.editAmount(items.first, 105, future: false);
    expect((await bills.installments())[1].amount, 100);
    await bills.editAmount(items[2], 120, future: true);
    items = await bills.installments();
    expect(items.map((BillInstallment item) => item.amount),
        <double>[105, 100, 120, 100]);

    await bills.pause(bill.id);
    expect(await reminderDates(), contains(due(-1)));
    expect(await reminderDates(), isNot(contains(due(2))));
    expect(await bills.installments(through: due(2)), hasLength(4));
    await bills.resume(bill.id, at: due(3));
    items = await bills.installments(through: due(3));
    expect(items.map((BillInstallment item) => item.dueDate), <DateTime>[
      due(-2),
      due(-1),
      due(0),
      due(1),
      due(3),
    ]);
    expect(items.last.amount, 120);

    await transactions.delete(payment.transactionID);
    await transactions.delete(payment.transactionID);
    expect(await reminderDates(), contains(due(1)));
    expect((await accounts.getAccount(current.accountId))!.balance, 1000);
    items = await bills.installments();
    expect(
        items
            .singleWhere((BillInstallment item) => item.dueDate == due(1))
            .paid,
        isFalse);
    final List<Map<String, Object?>> history =
        await local.db.query(installmentPaymentsTable);
    expect(history.single['reversed_at'], isNotNull);
    expect(
        await bills.recordPayment(
          billId: bill.id,
          due: due(1),
          amount: 95,
          paymentDate: today,
        ),
        isTrue);
    expect((await accounts.getAccount(current.accountId))!.balance, 905);
  });
  testWidgets('weekly skip preserves future occurrences and excludes reminders',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('weekly-bill');
    final LocalDB local = LocalDB();
    await local.initialize(databasePath: '${directory.path}/budget.db');
    final Database db = local.db;
    addTearDown(() async {
      await db.close();
      await directory.delete(recursive: true);
    });

    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final Account account = Account(
      accountId: 'utilities',
      budgetSeriesId: 'utilities-series',
      title: 'Utilities',
      summaryId: monthlySummaryID(date: today),
      userId: 'local',
      budget: 100,
      balance: 100,
    );
    await db.insert(DBKey.ACCOUNT, account.toJson());
    final RecurringBillRepository repository = RecurringBillRepository(db);
    final RecurringBill bill = RecurringBill(
      id: 'weekly-bill',
      budgetSeriesId: account.budgetSeriesId,
      name: 'Weekly bill',
      amount: 10,
      frequency: BillFrequency.weekly,
      firstDue: today,
    );
    await repository.save(bill);
    final DateTime next = DateTime(today.year, today.month, today.day + 7);
    final BillInstallment first = (await repository.installments()).first;
    expect(first.dueDate, today);

    await repository.setSkipped(first, skipped: true);
    await repository.setSkipped(first, skipped: true);
    final List<BillInstallment> installments =
        await repository.installments(through: next);
    expect(installments.first.skipped, isTrue);
    expect(installments[1].dueDate, next);
    expect(installments[1].isOpen, isTrue);
    expect(
      await repository.unpaidReminderDates(today: today, through: next),
      <DateTime>[next],
    );
    await expectLater(
      repository.recordPayment(
          billId: bill.id, due: today, amount: 10, paymentDate: today),
      throwsA(isA<RecurringBillException>()),
    );
    expect(await db.query(DBKey.TRANSACTION), isEmpty);
    expect((await db.query(DBKey.ACCOUNT)).single[DBKey.BALANCE], 100);

    await repository.setSkipped(first, skipped: false);
    expect(await repository.unpaidReminderDates(today: today, through: next),
        <DateTime>[today, next]);
    expect(
        await repository.recordPayment(
            billId: bill.id, due: today, amount: 10, paymentDate: today),
        isTrue);
    await expectLater(
      repository.setSkipped(first, skipped: true),
      throwsA(isA<RecurringBillException>()),
    );
    expect(await db.query(DBKey.TRANSACTION), hasLength(1));
  });
}
