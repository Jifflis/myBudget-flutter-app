import 'dart:collection';

import 'package:flutter/material.dart';

import '../controller/base_controller.dart';
import '../enum/status.dart';
import '../enum/transaction_type.dart';
import '../model/account.dart';
import '../model/transaction.dart';
import '../repository/acount_repository.dart';
import '../repository/transaction_repository.dart';
import '../util/id_util.dart';

class AddTransactionController extends BaseController {
  AddTransactionController({
    required this.transactionRepository,
    required this.accountRepository,
  });

  final TransactionRepository transactionRepository;
  final AccountRepository accountRepository;

  final TextEditingController amountController = TextEditingController();
  final TextEditingController remarksController = TextEditingController();
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  DateTime _selectedDate = DateTime.now();
  List<Account> _accountList = <Account>[];
  Account? _selectedAccount;
  TransactionType _transactionType = TransactionType.expense;

  /// A getter for [_transactionViewType]
  ///
  TransactionType get transactionType => _transactionType;

  /// A setter for [_transactionType]
  ///
  set transactionType(TransactionType transactionType) {
    _transactionType = transactionType;
    update();
  }

  /// get data [_selectedDate]
  ///
  ///
  DateTime get selectedDate => _selectedDate;

  /// set data [_selectedData]
  ///
  ///
  set selectedDate(DateTime dateTime) {
    _selectedDate = dateTime;
    update();
  }

  /// get params
  ///
  ///
  Future<void> getParams(Account? account) async {
    status = Status.LOADING;
    _accountList = await accountRepository.getAccounts();

    _selectedAccount = _accountList.firstOrNull;
    for (final Account candidate in _accountList) {
      if (candidate.accountId == account?.accountId) {
        _selectedAccount = candidate;
        break;
      }
    }

    status = Status.COMPLETED;
  }

  /// save transaction
  ///
  ///
  Future<bool> save() async {
    final Account? account = selectedAccount;
    final double? amount = double.tryParse(amountController.text);
    if (account == null || amount == null || !amount.isFinite || amount <= 0) {
      return false;
    }

    final Transaction transaction = Transaction(
      transactionID: randomID(),
      userID: userProvider.user.userId,
      accountID: account.accountId,
      remarks: remarksController.text,
      amount: amount,
      date: selectedDate,
      transactionType: _transactionType.valueString,
    );
    await transactionRepository.upsert(transaction);

    // update account
    if (_transactionType == TransactionType.expense) {
      account.expense += amount;
      account.balance = account.budget - account.expense;
    }
    if (_transactionType == TransactionType.income) {
      account.income += amount;
    }
    await accountRepository.upsert(account);

    return true;
  }

  /// reset fields
  ///
  ///
  void resetFields() {
    amountController.clear();
    remarksController.clear();
    _selectedDate = DateTime.now();
  }

  /// get unmodified [accountList]
  ///
  ///
  UnmodifiableListView<Account> get accountList =>
      UnmodifiableListView<Account>(_accountList);

  /// get data [_selectedAccount]
  ///
  ///
  Account? get selectedAccount => _selectedAccount;

  /// set data [_selectedAccount]
  ///
  ///
  set selectedAccount(Account? account) {
    _selectedAccount = account;
    update();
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
    super.onClose();
    amountController.dispose();
    remarksController.dispose();
  }
}
