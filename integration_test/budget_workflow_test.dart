import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mybudget/constant/general.dart';
import 'package:mybudget/controller/add_budget_controller.dart';
import 'package:mybudget/controller/add_transaction_controller.dart';
import 'package:mybudget/controller/change_currency_controller.dart';
import 'package:mybudget/controller/introduction_controller.dart';
import 'package:mybudget/controller/view_budget_controller.dart';
import 'package:mybudget/controller/view_transaction_controller.dart';
import 'package:mybudget/enum/status.dart';
import 'package:mybudget/enum/transaction_type.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/recurring_bill.dart';
import 'package:mybudget/model/settings.dart';
import 'package:mybudget/model/transaction.dart';
import 'package:mybudget/model/user.dart';
import 'package:mybudget/provider/settings_provider.dart';
import 'package:mybudget/provider/user_provider.dart';
import 'package:mybudget/repository/acount_repository.dart';
import 'package:mybudget/repository/recurring_bill_repository.dart';
import 'package:mybudget/repository/currency_repository.dart';
import 'package:mybudget/repository/settings_repository.dart';
import 'package:mybudget/repository/transaction_repository.dart';
import 'package:mybudget/repository/user_repository.dart';
import 'package:mybudget/resources/local_db.dart';
import 'package:mybudget/view/screen/add_transaction_screen.dart';
import 'package:mybudget/view/screen/view_budget_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('persist onboarding, currency, budget and transaction changes',
      (WidgetTester tester) async {
    final Directory directory =
        await Directory.systemTemp.createTemp('budget_workflow');
    final LocalDB database = LocalDB();
    expect(await database.initialize(databasePath: '${directory.path}/test.db'),
        isTrue);
    addTearDown(() async {
      Get.reset();
      await database.db.close();
      await directory.delete(recursive: true);
    });

    final User user = User.factory();
    await UserRepository().upsert(user);
    Get.put(UserProvider(user));
    final CurrencyRepository currencies = CurrencyRepository();
    await currencies.saveDefaultCurrencies();
    final SettingsRepository settings = SettingsRepository();
    final IntroductionController onboarding =
        Get.put(IntroductionController(currencies, settings));
    expect(await onboarding.save(), Status.COMPLETED);
    final Settings saved = (await settings.getSettings())!;
    expect(saved.firstInstall, isFalse);
    Get.put(SettingsProvider(saved));

    final ChangeCurrencyController currency =
        Get.put(ChangeCurrencyController(currencies));
    currency.selectedCurrency = currency.currencyList[1];
    await currency.save();
    expect((await settings.getSettings())!.currency!.currencyID,
        currency.selectedCurrency.currencyID);

    final AccountRepository accounts = AccountRepository();
    final TransactionRepository transactions = TransactionRepository();
    final AddTransactionController addTransaction =
        Get.put(AddTransactionController(
      transactionRepository: transactions,
      accountRepository: accounts,
    ));
    await tester.pumpWidget(MaterialApp(home: AddTransactionScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Add a budget account before recording a transaction.'),
        findsOneWidget);
    expect(addTransaction.selectedAccount, isNull);
    expect(await addTransaction.save(), isFalse);

    final AddBudgetController budget = Get.put(AddBudgetController(accounts));
    budget.accountController.text = 'Groceries';
    budget.amountController.text = '200';
    final Account account = budget.getAccount();
    expect(await budget.save(account), isTrue);
    expect((await accounts.getAccount(account.accountId))!.balance, 200);

    await addTransaction.getParams(null);
    expect(addTransaction.selectedAccount!.accountId, account.accountId);
    addTransaction.amountController.text = '25';
    expect(await addTransaction.save(), isTrue);
    expect((await accounts.getAccount(account.accountId))!.balance, 175);

    final ViewBudgetController editBudget =
        Get.put(ViewBudgetController(accounts, transactions));
    editBudget.initAccount((await accounts.getAccount(account.accountId))!);
    await tester.pumpWidget(MaterialApp(home: ViewBudgetScreen(editBudget)));
    await tester.pumpAndSettle();
    expect(find.text('Auto-deduction'), findsNothing);
    editBudget.isEnabled = true;
    editBudget.isAutoDeduct = true;
    expect(editBudget.isAutoDeduct, isFalse);
    expect(await editBudget.updateAccount(), isTrue);
    expect(await transactions.getTransactions(), hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());

    final Transaction original = (await transactions.getTransactions()).single;
    final ViewTransactionController edit = Get.put(ViewTransactionController(
      transactionRepository: transactions,
      accountRepository: accounts,
    ));
    edit.getParams(original);
    edit.transactionType = TransactionType.income;
    edit.amountController.text = '40';
    expect(await edit.updateTransaction(), isTrue);
    final Account updated = (await accounts.getAccount(account.accountId))!;
    expect(updated.income, 40);
    expect(updated.expense, 0);
    expect(updated.balance, 200);

    await edit.deleteTransaction();
    expect(await transactions.getTransactions(), isEmpty);
    final Account afterDelete = (await accounts.getAccount(account.accountId))!;
    expect(afterDelete.income, 0);
    expect(afterDelete.expense, 0);
    expect(afterDelete.balance, 200);
    final Account legacy = Account(
      accountId: 'legacy-bills',
      title: 'Bills',
      summaryId: account.summaryId,
      userId: account.userId,
      budget: 80,
      expense: 80,
      autoDeduct: true,
    );
    await accounts.upsert(legacy);
    final Transaction legacyExpense = Transaction(
      transactionID: 'legacy-expense',
      userID: legacy.userId,
      accountID: legacy.accountId,
      amount: 80,
      remarks: SYSTEM_GEN,
      transactionType: TransactionType.expense.valueString,
    );
    await transactions.upsert(legacyExpense);
    editBudget.initAccount(legacy);
    await tester.pumpWidget(MaterialApp(home: ViewBudgetScreen(editBudget)));
    await tester.pumpAndSettle();
    expect(find.text('Auto-deduction'), findsOneWidget);
    editBudget.isEnabled = true;
    await tester.pumpAndSettle();
    final Finder autoDeduction =
        find.widgetWithText(SwitchListTile, 'Auto-deduction');
    await tester.ensureVisible(autoDeduction);
    await tester.tap(autoDeduction);
    await tester.pumpAndSettle();
    expect(await editBudget.updateAccount(), isTrue);
    final Account migrated = (await accounts.getAccount(legacy.accountId))!;
    expect(migrated.autoDeduct, isFalse);
    expect(migrated.expense, 80);
    expect(migrated.balance, 0);
    expect(await transactions.getTransaction(legacyExpense.transactionID),
        isNotNull);
    await tester.pumpAndSettle();
    expect(find.text('Auto-deduction'), findsNothing);
    final RecurringBillRepository bills = localRecurringBills();
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    await bills.save(RecurringBill(
      id: 'legacy-recurring-bill',
      budgetSeriesId: legacy.budgetSeriesId,
      name: 'Bills',
      amount: 80,
      firstDue: today,
    ));
    await expectLater(
      bills.recordPayment(
        billId: 'legacy-recurring-bill',
        due: today,
        amount: 80,
        paymentDate: today,
      ),
      throwsA(isA<RecurringBillException>()),
    );
    editBudget.initAccount(afterDelete);
    await editBudget.deleteAccount();
    expect(await accounts.getAccount(account.accountId), isNull);
  });
}
