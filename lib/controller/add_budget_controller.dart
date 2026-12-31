import 'package:flutter/cupertino.dart';
import 'package:mybudget/util/app_logger.dart';

import '../model/budget_cycle.dart';
import '../exception/failure.dart';
import '../model/account.dart';
import '../repository/acount_repository.dart';
import '../util/id_util.dart';
import 'base_controller.dart';

class AddBudgetController extends BaseController {
  AddBudgetController(this._accountRepository,
      {this.initialAccountType = AccountType.regular})
      : accountType = initialAccountType;

  final AccountRepository _accountRepository;
  final AccountType initialAccountType;
  AccountType accountType;

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  TextEditingController accountController = TextEditingController();
  TextEditingController amountController = TextEditingController();
  final TextEditingController alertPercentController =
      TextEditingController(text: Account.defaultAlertPercent.toString());
  bool alertsEnabled = false;

  void setAccountType(AccountType type) {
    accountType = type;
    update();
  }

  void setAlertsEnabled(bool enabled) {
    AppLogger.info('Change new budget alerts');
    alertsEnabled = enabled;
    update();
  }

  /// Save account
  ///
  ///
  Future<bool> save(Account account) async {
    AppLogger.info('Create budget');
    if (await _accountRepository.getAccountByName(account.title) != null) {
      throw Failure('Account already exist');
    }

    await _accountRepository.upsert(account);
    AppLogger.info('Budget created', action: 'add_account');
    return true;
  }

  /// Create account object
  ///
  Account getAccount() {
    return Account(
        summaryId: budgetCycles.at(DateTime.now()).id,
        accountId: randomID(),
        title: accountController.text,
        type: accountType,
        budget: double.parse(amountController.text),
        balance: double.parse(amountController.text),
        budgetAlertPercent:
            alertsEnabled ? int.parse(alertPercentController.text) : null,
        userId: userProvider.user.userId);
  }

  /// Reset fields
  ///
  ///
  void resetFields() {
    accountController.clear();
    amountController.clear();
    accountType = initialAccountType;
    alertPercentController.text = Account.defaultAlertPercent.toString();
    setAlertsEnabled(false);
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

  @override
  void onClose() {
    accountController.dispose();
    amountController.dispose();
    alertPercentController.dispose();
    super.onClose();
  }
}
