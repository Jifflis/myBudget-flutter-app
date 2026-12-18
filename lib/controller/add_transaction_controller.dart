import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:mybudget/util/app_logger.dart';

import '../constant/general.dart';
import '../enum/status.dart';
import '../enum/transaction_type.dart';
import '../model/account.dart';
import '../model/transaction.dart';
import '../model/transaction_labels.dart';
import '../notification/budget_alert_notification_service.dart';
import '../repository/acount_repository.dart';
import '../repository/transaction_repository.dart';
import '../util/id_util.dart';
import 'base_controller.dart';

class AddTransactionController extends BaseController {
  AddTransactionController({
    required this.transactionRepository,
    required this.accountRepository,
    this.preferredBudget,
    this.duplicate,
  });

  final TransactionRepository transactionRepository;
  final AccountRepository accountRepository;
  final Account? preferredBudget;
  final Transaction? duplicate;

  final TextEditingController amountController = TextEditingController();
  final TextEditingController remarksController = TextEditingController();
  final TextEditingController categoryController = TextEditingController();
  final TextEditingController tagsController = TextEditingController();
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  DateTime _selectedDate = DateTime.now();
  List<Account> _accountList = <Account>[];
  Account? _selectedAccount;
  TransactionType _transactionType = TransactionType.expense;
  bool _saving = false;

  @override
  void onInit() {
    super.onInit();
    final Transaction? original = duplicate;
    if (original != null) {
      _transactionType =
          original.transactionType == TransactionType.income.valueString
              ? TransactionType.income
              : TransactionType.expense;
      amountController.text = original.amount.toStringAsFixed(2);
      remarksController.text =
          original.remarks == SYSTEM_GEN ? '' : original.remarks ?? '';
      categoryController.text = original.category ?? '';
      tagsController.text = original.tags.join(', ');
    }
    unawaited(getParams(preferredBudget ?? original?.account));
  }

  TransactionType get transactionType => _transactionType;
  set transactionType(TransactionType type) {
    AppLogger.info('Change new transaction type');
    _transactionType = type;
    update();
  }

  DateTime get selectedDate => _selectedDate;
  set selectedDate(DateTime date) {
    AppLogger.info('Change new transaction date');
    _selectedDate = date;
    update();
  }

  bool get saving => _saving;

  UnmodifiableListView<Account> get accountList =>
      UnmodifiableListView<Account>(_accountList);

  Account? get selectedAccount => _selectedAccount;
  set selectedAccount(Account? account) {
    AppLogger.info('Change new transaction budget');
    _selectedAccount = account;
    update();
  }

  Future<void> getParams(Account? account) async {
    status = Status.LOADING;
    final List<Account> accounts;
    try {
      accounts = await accountRepository.getAccountsForMonth(DateTime.now(),
          activeOnly: true);
    } catch (_) {
      AppLogger.error('Transaction form initialization failed');
      if (!isClosed) {
        status = Status.ERROR;
      }
      return;
    }
    if (isClosed) {
      return;
    }
    _accountList = accounts;
    final String? seriesId = account?.budgetSeriesId ??
        duplicate?.accountID ??
        settingsProvider.settings.lastTransactionBudgetSeriesId;
    _selectedAccount = accounts
        .where((Account candidate) =>
            candidate.budgetSeriesId == seriesId ||
            candidate.accountId == seriesId)
        .firstOrNull;
    if (account == null && duplicate == null) {
      _selectedAccount ??= accounts.firstOrNull;
    }
    status = Status.COMPLETED;
  }

  Future<bool> save() async {
    AppLogger.info('Create transaction');
    final Account? account = selectedAccount;
    final double? amount = double.tryParse(amountController.text);
    if (_saving ||
        account == null ||
        amount == null ||
        !amount.isFinite ||
        amount <= 0) {
      return false;
    }

    _saving = true;
    update();
    try {
      final Transaction entry = Transaction(
        transactionID: randomID(),
        userID: userProvider.user.userId,
        accountID: account.accountId,
        remarks: remarksController.text,
        category: transactionCategory(categoryController.text),
        tags: transactionTags(tagsController.text.split(',')),
        amount: amount,
        date: selectedDate,
        transactionType: transactionType.valueString,
      );
      await transactionRepository.recordEntry(
        entry,
        account,
        settingsProvider.settings.settingsId,
      );
      AppLogger.info('Transaction created', action: 'add_transaction');
      settingsProvider.settings.lastTransactionBudgetSeriesId =
          account.budgetSeriesId;
      unawaited(budgetAlertNotifications.refresh());
      return true;
    } finally {
      _saving = false;
      if (!isClosed) update();
    }
  }

  String? textFieldValidator(String? value) {
    final double? amount = double.tryParse(value ?? '');
    return amount == null || !amount.isFinite || amount <= 0
        ? 'Enter an amount greater than zero.'
        : null;
  }

  @override
  void onClose() {
    amountController.dispose();
    remarksController.dispose();
    categoryController.dispose();
    tagsController.dispose();
    super.onClose();
  }
}
