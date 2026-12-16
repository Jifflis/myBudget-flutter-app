import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mybudget/controller/add_budget_controller.dart';
import 'package:mybudget/model/account.dart';
import 'package:mybudget/repository/acount_repository.dart';
import 'package:mybudget/repository/transaction_repository.dart';

import 'add_budget_controller_test.mocks.dart';
import 'mock_object.dart';

@GenerateMocks(<Type>[AccountRepository, TransactionRepository])
Future<void> main() async {
  test('save a new budget without recording an expense', () async {
    final MockAccountRepository repository = MockAccountRepository();
    final AddBudgetController controller = AddBudgetController(repository);
    final Account account = mockObjectAccount
      ..budget = 1000
      ..expense = 0
      ..balance = 1000;
    when(repository.getAccountByName(account.title))
        .thenAnswer((_) async => null);
    when(repository.upsert(account)).thenAnswer((_) async {});

    expect(await controller.save(account), isTrue);
    expect(account.autoDeduct, isFalse);
    expect(account.expense, 0);
    expect(account.balance, 1000);
    verify(repository.upsert(account)).called(1);
  });
}
