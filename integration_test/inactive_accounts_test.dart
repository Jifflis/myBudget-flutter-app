import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/budget_cycle.dart';
import 'package:mybudget/model/transaction.dart';
import 'package:mybudget/model/user.dart';
import 'package:mybudget/repository/acount_repository.dart';
import 'package:mybudget/repository/monthly_repository.dart';
import 'package:mybudget/repository/recurring_bill_repository.dart';
import 'package:mybudget/repository/transaction_repository.dart';
import 'package:mybudget/resources/local_db.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('inactive accounts retain history and carry over without charges',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('inactive_account');
    final LocalDB local = LocalDB();
    final String path = '${directory.path}/budget.db';
    await local.initialize(databasePath: path);
    addTearDown(() async {
      await local.db.close();
      await directory.delete(recursive: true);
    });
    final DateTime now = DateTime.now();
    final BudgetPeriod cycle = budgetCycles.at(now);
    final User user = User.factory();
    final AccountRepository accounts = AccountRepository();
    final TransactionRepository entries = TransactionRepository();
    final Account account = Account(
      accountId: 'housing',
      title: 'Housing',
      summaryId: cycle.id,
      userId: user.userId,
      budget: 100,
      balance: 100,
      type: AccountType.occasional,
    );
    await accounts.upsert(account);
    final Transaction entry = Transaction(
      transactionID: 'first-expense',
      userID: user.userId,
      accountID: account.accountId,
      remarks: 'Expense',
      amount: 10,
      transactionType: 'expense',
      date: now,
    );
    await entries.recordEntry(entry, account, null);
    expect(
        await accounts.setInactive(account.accountId, inactive: true), isTrue);
    expect(await accounts.getAccountsForMonth(now, activeOnly: true), isEmpty);
    expect(await localRecurringBills().availableBudgets(), isEmpty);
    final MonthlySummaryRepository summaries = MonthlySummaryRepository();
    expect(
        (await summaries.getUpdatedMonthlySummary(cycle.id))!
            .accountList
            .single
            .accountId,
        account.accountId);
    expect((await entries.getTransactions()).single.transactionID,
        entry.transactionID);
    expect((await accounts.getAccount(account.accountId))?.balance, 90);
    await expectLater(entries.recordEntry(entry, account, null),
        throwsA(isA<InactiveAccount>()));

    final Account inactive = (await accounts.getAccount(account.accountId))!;
    inactive.autoDeduct = true;
    await accounts.upsert(inactive);
    final BudgetPeriod next = budgetCycles.at(cycle.end);
    await accounts.monthlyRefresh(cycle.id, next.id, user, entries);
    final Account copied =
        (await accounts.getAccountsForMonth(next.start)).single;
    expect(copied.isInactive, isTrue);
    expect(copied.type, AccountType.occasional);
    expect(copied.budget, 90);
    expect(copied.balance, 90);
    expect(copied.expense, 0);
    expect(copied.income, 0);
    expect(copied.autoDeduct, isFalse);
    expect(await entries.getTransactions(), hasLength(1));
    expect((await summaries.getUpdatedMonthlySummary(next.id))!.accountList,
        isEmpty);

    expect(
        await accounts.setInactive(account.accountId, inactive: false), isTrue);
    expect(
        (await accounts.getAccountsForMonth(now, activeOnly: true))
            .single
            .accountId,
        account.accountId);
    expect(
        (await summaries.getUpdatedMonthlySummary(next.id))!
            .accountList
            .single
            .isInactive,
        isFalse);
    entry.transactionID = 'after-reactivating';
    await entries.recordEntry(entry, account, null);
    expect(await entries.getTransactions(), hasLength(2));

    final Account edited = (await accounts.getAccount(account.accountId))!;
    edited.type = AccountType.regular;
    await accounts.updateBudget(edited);
    expect((await accounts.getAccount(account.accountId))?.type,
        AccountType.regular);
    expect((await accounts.getAccount(copied.accountId))?.type,
        AccountType.occasional);

    final Account regular = Account(
      accountId: 'regular',
      title: 'Groceries',
      summaryId: next.id,
      userId: user.userId,
      budget: 200,
      expense: 40,
      balance: 160,
    );
    await accounts.upsert(regular);
    final Transaction nextExpense = Transaction(
      transactionID: 'next-expense',
      userID: user.userId,
      accountID: copied.accountId,
      remarks: 'Later expense',
      amount: 100,
      transactionType: 'expense',
      date: next.start,
    );
    final Account reactivated = (await accounts.getAccount(copied.accountId))!;
    await entries.recordEntry(nextExpense, reactivated, null);
    await entries.recordEntry(
      Transaction(
        transactionID: 'backdated-expense',
        userID: user.userId,
        accountID: reactivated.accountId,
        remarks: 'Backdated expense',
        amount: 5,
        transactionType: 'expense',
        date: cycle.start,
      ),
      reactivated,
      null,
    );
    expect((await accounts.getAccount(account.accountId))?.expense, 25);
    expect((await accounts.getAccount(reactivated.accountId))?.expense, 100);
    final BudgetPeriod following = budgetCycles.at(next.end);
    await accounts.monthlyRefresh(next.id, following.id, user, entries);
    await accounts.monthlyRefresh(next.id, following.id, user, entries);
    final List<Account> rolled =
        await accounts.getAccountsForMonth(following.start);
    expect(rolled, hasLength(2));
    final Account shortfall = rolled.singleWhere(
        (Account account) => account.type == AccountType.occasional);
    expect(shortfall.budget, -10);
    expect(shortfall.balance, -10);
    expect(shortfall.expense, 0);
    expect(
        rolled
            .singleWhere(
                (Account account) => account.type == AccountType.regular)
            .balance,
        200);
    final List<Transaction> history = await entries.getBudgetTransactions(
        shortfall,
        start: cycle.start,
        endExclusive: following.end);
    expect(
        history.fold<double>(
            0, (double sum, Transaction entry) => sum + entry.amount),
        125);
  });
}
