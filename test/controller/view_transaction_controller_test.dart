import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mybudget/controller/view_transaction_controller.dart';
import 'package:mybudget/enum/transaction_type.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/model/transaction.dart';
import 'package:mybudget/repository/acount_repository.dart';
import 'package:mybudget/repository/transaction_repository.dart';

import 'mock_object.dart';
import 'view_transaction_controller_test.mocks.dart';

@GenerateMocks(<Type>[TransactionRepository, AccountRepository])
void main() {
  final TransactionRepository transactionRepository =
      MockTransactionRepository();
  final AccountRepository accountRepository = MockAccountRepository();
  final ViewTransactionController controller = ViewTransactionController(
    transactionRepository: transactionRepository,
    accountRepository: accountRepository,
  );

  group('View Transaction Controller', () {
    final Account account = mockObjectAccount;
    final Transaction transaction = mockObjectTransaction;

    controller.getParams(transaction);

    group('Update Transaction', () {
      test('No changes in transaction type the expense should be 450',
          () async {
        when(transactionRepository.upsert(transaction))
            .thenAnswer((dynamic realInvocation) async {});
        when(accountRepository.upsert(account))
            .thenAnswer((dynamic realInvocation) async {});

        const double expectedExpense = 450;
        controller.amountController.text = '50';
        controller.categoryController.text = ' Dining ';
        controller.tagsController.text = 'weekly, Weekly, groceries';
        await controller.updateTransaction();
        expect(controller.transaction.account!.expense, expectedExpense);
        expect(controller.transaction.category, 'Dining');
        expect(controller.transaction.tags, <String>['weekly', 'groceries']);
      });

      test('No changes in transaction type the income should be 450', () async {
        when(transactionRepository.upsert(transaction))
            .thenAnswer((dynamic realInvocation) async {});
        when(accountRepository.upsert(account))
            .thenAnswer((dynamic realInvocation) async {});

        controller.transaction.transactionType =
            TransactionType.income.valueString;
        controller.transactionType = TransactionType.income;
        controller.transaction.account!.income = 500;
        controller.transaction.amount = 100;

        const double expectedIncome = 450;
        controller.amountController.text = '50';

        controller.categoryController.clear();
        controller.tagsController.clear();
        await controller.updateTransaction();
        expect(controller.transaction.account!.income, expectedIncome);
        expect(controller.transaction.category, isNull);
        expect(controller.transaction.tags, isEmpty);
      });

      test(
          'A changes from expense to income the income should be 1050 and expense is 400',
          () async {
        when(transactionRepository.upsert(transaction))
            .thenAnswer((dynamic realInvocation) async {});
        when(accountRepository.upsert(account))
            .thenAnswer((dynamic realInvocation) async {});

        controller.transaction.transactionType =
            TransactionType.expense.valueString;
        controller.transactionType = TransactionType.income;
        controller.transaction.account!.expense = 500;
        controller.transaction.account!.income = 1000;
        controller.transaction.amount = 100;
        controller.amountController.text = '50';

        const double expectedIncome = 1050;
        const double expectedExpense = 400;

        await controller.updateTransaction();

        expect(controller.transaction.account!.expense, expectedExpense);
        expect(controller.transaction.account!.income, expectedIncome);
      });

      test(
          'A changes from income to expense the income should be 900 and expense is 550',
          () async {
        when(transactionRepository.upsert(transaction))
            .thenAnswer((dynamic realInvocation) async {});
        when(accountRepository.upsert(account))
            .thenAnswer((dynamic realInvocation) async {});

        controller.transaction.transactionType =
            TransactionType.income.valueString;
        controller.transactionType = TransactionType.expense;
        controller.transaction.account!.expense = 500;
        controller.transaction.account!.income = 1000;
        controller.transaction.amount = 100;
        controller.amountController.text = '50';

        const double expectedIncome = 900;
        const double expectedExpense = 550;

        await controller.updateTransaction();

        expect(controller.transaction.account!.expense, expectedExpense);
        expect(controller.transaction.account!.income, expectedIncome);
      });
    });
  });
}
