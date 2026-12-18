import 'package:flutter/material.dart';
import 'package:mybudget/util/app_logger.dart';

import '../constant/general.dart';
import '../enum/transaction_type.dart';
import '../model/account.dart';
import '../model/transaction.dart';
import '../notification/bill_reminder_service.dart';
import '../notification/budget_alert_notification_service.dart';
import '../repository/acount_repository.dart';
import '../repository/recurring_bill_repository.dart';
import '../repository/transaction_repository.dart';
import '../util/id_util.dart';
import '../util/number_util.dart';
import 'base_controller.dart';

class ViewBudgetController extends BaseController {
  ViewBudgetController(
    this._accountRepository,
    this._transactionRepository,
  );

  final AccountRepository _accountRepository;
  final TransactionRepository _transactionRepository;

  bool _isFieldEnabled = false;
  bool _isAutoDeduct = false;
  late Account _account;
  late AccountType accountType;
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController accountNameController = TextEditingController();
  final TextEditingController budgetAmountController = TextEditingController();

  final TextEditingController alertPercentController = TextEditingController();
  bool alertsEnabled = false;

  void setAlertsEnabled(bool enabled) {
    AppLogger.info('Change budget alerts');
    alertsEnabled = enabled;
    update();
  }

  Account get account => _account;

  void setAccountType(AccountType type) {
    accountType = type;
    update();
  }

  /// set data [_isFieldEnabled]
  ///
  set isEnabled(bool isEnabled) {
    _isFieldEnabled = isEnabled;
    update();
  }

  /// get data [_isFieldEnabled]
  ///
  bool get isEnabled => _isFieldEnabled;

  /// set data [_isAutoDeduct]
  ///
  set isAutoDeduct(bool val) {
    AppLogger.info('Change budget auto-deduction');
    _isAutoDeduct = _account.autoDeduct && val;
    update();
  }

  /// get data [_isAutoDeduct]
  ///
  bool get isAutoDeduct => accountType == AccountType.regular && _isAutoDeduct;

  /// get params from route
  ///
  void initAccount(Account account) {
    _account = account;
    accountType = account.type;
    accountNameController.text = account.title;
    budgetAmountController.text = amountFormatter(account.budget);
    _isAutoDeduct = account.autoDeduct;
    alertsEnabled = account.budgetAlertPercent != null;
    alertPercentController.text =
        (account.budgetAlertPercent ?? Account.defaultAlertPercent).toString();
  }

  /// update budget account
  ///
  Future<bool> updateAccount() async {
    AppLogger.info('Update budget');
    if (!isEnabled || !(formKey.currentState?.validate() ?? false)) {
      AppLogger.error('Budget edit form validation failed');
      return false;
    }

    if (isAutoDeduct &&
        await localRecurringBills().conflictsWithAutoDeduction(_account)) {
      throw const RecurringBillException(
          'This budget has recurring bills and cannot use auto-deduction.');
    }

    final double previousBudget = _account.budget;
    _account.title = accountNameController.text;
    _account.budget =
        double.parse(budgetAmountController.text.replaceAll(',', ''));
    _account.autoDeduct = isAutoDeduct;
    _account.budgetAlertPercent =
        alertsEnabled ? int.parse(alertPercentController.text) : null;

    if (!_account.isInactive &&
        isAutoDeduct &&
        _account.budget != previousBudget) {
      await _transactionRepository
          .deleteSystemGeneratedTransaction(_account.accountId);
      _account.expense += _account.budget - previousBudget;
      await _transactionRepository.upsert(Transaction(
        transactionID: randomID(),
        userID: userProvider.user.userId,
        accountID: _account.accountId,
        remarks: SYSTEM_GEN,
        amount: _account.budget,
        transactionType: TransactionType.expense.valueString,
        date: DateTime.now(),
      ));
    }
    _account.balance = _account.budget - _account.expense;

    _account.type = accountType;
    await _accountRepository.updateBudget(_account);
    AppLogger.info('Budget updated', action: 'update_account');
    await budgetAlertNotifications.refresh();

    isEnabled = !isEnabled;
    return true;
  }

  /// edit | cancel text button
  ///
  ///
  Future<void> edit() async {
    AppLogger.info('Edit budget');
    if (isEnabled) {
      initAccount(_account);
    }
    isEnabled = !isEnabled;
  }

  TextEditingController formattedBudgetAmount() {
    if (!isEnabled) {
      budgetAmountController.text = amountFormatter(
          double.parse(budgetAmountController.text.replaceAll(',', '')));
    } else {
      budgetAmountController.text =
          budgetAmountController.text.replaceAll(',', '');
    }

    return budgetAmountController;
  }

  /// reset page
  ///
  ///
  Future<void> resetPage() async {
    initAccount(_account);
    isEnabled = false;
  }

  /// delete update account
  ///
  ///
  Future<void> deleteAccount() async {
    AppLogger.info('Delete budget');
    await _accountRepository.delete(_account.accountId);
    await _transactionRepository.deleteAll(_account.accountId);
    await billReminders.refresh();
    update();
  }

  /// text form field validator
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
    super.onClose();
    accountNameController.dispose();
    budgetAmountController.dispose();
    alertPercentController.dispose();
  }
}
