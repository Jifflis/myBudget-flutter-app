import 'package:flutter/material.dart';
import 'package:mybudget/util/app_logger.dart';

import '../controller/base_controller.dart';
import '../enum/transaction_type.dart';
import '../model/account.dart';
import '../model/budget_cycle.dart';
import '../model/transaction.dart';
import '../model/transaction_labels.dart';
import '../notification/bill_reminder_service.dart';
import '../notification/budget_alert_notification_service.dart';
import '../repository/acount_repository.dart';
import '../repository/transaction_repository.dart';
import '../util/number_util.dart';

class ViewTransactionController extends BaseController {
  ViewTransactionController({
    required this.transactionRepository,
    required this.accountRepository,
  });

  final TransactionRepository transactionRepository;
  final AccountRepository accountRepository;

  bool _isFieldEnabled = false;
  late Transaction _transaction;

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController titleController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController remarksController = TextEditingController();
  final TextEditingController categoryController = TextEditingController();
  final TextEditingController tagsController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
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

  /// set data [_selectedDate]
  ///
  ///
  set selectedDate(DateTime dateTime) {
    _selectedDate = dateTime;
    update();
  }

  /// get params
  ///
  ///
  void getParams(Transaction transaction) {
    _transaction = transaction;
    titleController.text = transaction.account?.title ?? '';
    amountController.text = transaction.amount.toString();
    _selectedDate = transaction.date ?? DateTime.now();
    remarksController.text = transaction.remarks ?? '';
    categoryController.text = transaction.category ?? '';
    tagsController.text = transaction.tags.join(', ');

    if (transaction.transactionType == TransactionType.income.valueString) {
      _transactionType = TransactionType.income;
    } else {
      _transactionType = TransactionType.expense;
    }
  }

  /// get data [_transaction]
  ///
  ///
  Transaction get transaction => _transaction;

  /// set data [_isFieldEnabled]
  ///
  ///
  set isEnabled(bool isEnabled) {
    _isFieldEnabled = isEnabled;
    update();
  }

  /// get data [_isFieldEnabled]
  ///
  ///
  bool get isEnabled => _isFieldEnabled;

  /// update transaction
  ///
  ///
  Future<bool> updateTransaction() async {
    AppLogger.info('Update transaction');
    final Account? account = _transaction.account;
    final double? amount = double.tryParse(amountController.text);
    if (_transaction.isBillPayment ||
        account == null ||
        amount == null ||
        !amount.isFinite ||
        amount <= 0) {
      return false;
    }

    if ((account.type == AccountType.occasional ||
            budgetCycles.changeAt(DateTime.now()) != null) &&
        budgetCycles.at(selectedDate).id !=
            budgetCycles.at(_transaction.date ?? DateTime.now()).id) {
      final Transaction edited = Transaction(
        transactionID: _transaction.transactionID,
        userID: _transaction.userID,
        accountID: account.accountId,
        remarks: remarksController.text,
        category: transactionCategory(categoryController.text),
        tags: transactionTags(tagsController.text.split(',')),
        amount: amount,
        transactionType: _transactionType.valueString,
        date: selectedDate,
        createdAt: _transaction.createdAt,
        updatedAT: DateTime.now(),
      );
      await transactionRepository.moveEntry(edited, account);
      AppLogger.info('Transaction updated', action: 'update_transaction');
      await budgetAlertNotifications.refresh();
      return true;
    }

    final double difference = amount - _transaction.amount;

    final Transaction originalTransaction = Transaction(
      transactionID: '',
      userID: '',
      accountID: '',
      remarks: '',
      amount: _transaction.amount,
      transactionType: _transaction.transactionType,
    );

    _transaction.amount = amount;
    _transaction.remarks = remarksController.text;
    _transaction.category = transactionCategory(categoryController.text);
    _transaction.tags = transactionTags(tagsController.text.split(','));
    _transaction.updatedAT = DateTime.now();
    _transaction.date = selectedDate;
    _transaction.transactionType = _transactionType.valueString;
    await transactionRepository.upsert(transaction);

    if (originalTransaction.transactionType ==
            TransactionType.expense.valueString &&
        originalTransaction.transactionType == _transaction.transactionType) {
      account.expense += difference;
    }
    //if there is no changes in transaction type
    //and transaction type is equal to income.
    if (originalTransaction.transactionType ==
            TransactionType.income.valueString &&
        originalTransaction.transactionType == _transaction.transactionType) {
      account.income += difference;
    }
    //if there's changes in transaction type
    //and the changes is from expense to income
    if (originalTransaction.transactionType ==
            TransactionType.expense.valueString &&
        originalTransaction.transactionType != _transaction.transactionType) {
      account.expense -= originalTransaction.amount;
      account.income += _transaction.amount;
    }
    //if there's changes in transaction type
    //and the changes is from income to expense
    if (originalTransaction.transactionType ==
            TransactionType.income.valueString &&
        originalTransaction.transactionType != _transaction.transactionType) {
      account.income -= originalTransaction.amount;
      account.expense += _transaction.amount;
    }
    account.balance = account.budget - account.expense;
    await accountRepository.upsert(account);
    AppLogger.info('Transaction updated', action: 'update_transaction');
    await budgetAlertNotifications.refresh();

    return true;
  }

  /// delete transaction
  ///
  ///
  Future<void> deleteTransaction() async {
    AppLogger.info('Delete transaction');
    final Account? account = _transaction.account;

    if (account != null && !_transaction.isBillPayment) {
      if (_transaction.transactionType == TransactionType.income.valueString) {
        account.income -= _transaction.amount;
      } else {
        account.expense -= _transaction.amount;
        account.balance = account.budget - account.expense;
      }
      await accountRepository.upsert(account);
    }
    await transactionRepository.delete(_transaction.transactionID);
    if (_transaction.isBillPayment) {
      await billReminders.refresh();
    }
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

  /// reset fields
  ///
  ///
  Future<void> resetFields() async {
    isEnabled = false;
  }

  TextEditingController formattedAmount() {
    if (!isEnabled) {
      amountController.text = amountFormatter(
          double.parse(amountController.text.replaceAll(',', '')));
    } else {
      amountController.text = amountController.text.replaceAll(',', '');
    }

    return amountController;
  }

  @override
  void onClose() {
    super.onClose();
    titleController.dispose();
    amountController.dispose();
    remarksController.dispose();
    categoryController.dispose();
    tagsController.dispose();
  }
}
