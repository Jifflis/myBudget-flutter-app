import 'package:flutter/cupertino.dart';

import '../exception/failure.dart';
import '../model/account.dart';
import '../repository/acount_repository.dart';
import '../util/id_util.dart';
import 'base_controller.dart';

class AddBudgetController extends BaseController {
  AddBudgetController(this._accountRepository);

  final AccountRepository _accountRepository;

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  TextEditingController accountController = TextEditingController();
  TextEditingController amountController = TextEditingController();

  /// Save account
  ///
  ///
  Future<bool> save(Account account) async {
    if (await _accountRepository.getAccountByName(account.title) != null) {
      throw Failure('Account already exist');
    }

    await _accountRepository.upsert(account);
    return true;
  }

  /// Create account object
  ///
  Account getAccount() {
    return Account(
        summaryId: monthlySummaryID(),
        accountId: randomID(),
        title: accountController.text,
        budget: double.parse(amountController.text),
        balance: double.parse(amountController.text),
        userId: userProvider.user.userId);
  }

  /// Reset fields
  ///
  ///
  void resetFields() {
    accountController.clear();
    amountController.clear();
  }

  /// Text form field validator
  ///
  ///
  String? textFieldValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Empty value is invalid.';
    }
    return null;
  }
}
