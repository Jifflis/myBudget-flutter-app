import 'package:mybudget/util/app_logger.dart';

import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';

import '../constant/db_keys.dart';
import '../enum/status.dart';
import '../enum/transaction_type.dart';
import '../enum/transaction_view_type.dart';
import '../model/account.dart';
import '../model/budget_cycle.dart';
import '../model/transaction.dart';
import '../model/transaction_labels.dart';
import '../repository/transaction_repository.dart';
import '../util/date_util.dart';
import '../util/number_util.dart';
import 'base_controller.dart';

class TransactionsController extends BaseController {
  TransactionsController({
    required this.transactionRepository,
  });

  final TransactionRepository transactionRepository;

  static const TransactionViewType defaultViewType = TransactionViewType.month;

  bool _isSearching = false;

  bool get isSearching => _isSearching;
  String _query = '';
  int _loadId = 0;

  TransactionLabel? _labelFilter;
  TransactionLabel? get labelFilter => _labelFilter;
  AccountType? _accountTypeFilter;
  AccountType? get accountTypeFilter => _accountTypeFilter;
  Map<TransactionLabel, String> labelOptions = <TransactionLabel, String>{};

  bool get hasSheetFilters => _labelFilter != null || _accountTypeFilter != null;
  bool get hasFilter => hasSearchQuery || hasSheetFilters;

  void applyFilters({
    required TransactionViewType viewType,
    required DateTime date,
    required TransactionLabel? label,
    required AccountType? accountType,
  }) {
    final bool periodChanged = viewType != _transactionViewType ||
        !DateUtils.isSameDay(date, _selectedDate);
    final bool filtersChanged =
        label != _labelFilter || accountType != _accountTypeFilter;
    _labelFilter = label;
    _accountTypeFilter = accountType;
    if (periodChanged) {
      _transactionViewType = viewType;
      _selectedDate = date;
      setIsCurrentDate();
      getTransactionList();
    } else if (filtersChanged) {
      AppLogger.info('Change transaction filters');
      _applySearch();
      update();
    }
  }

  bool get hasSearchQuery => _query.isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    unawaited(getTransactionList());
  }

  /// Holds the data for the list of transactions
  ///
  List<Transaction> _transactions = <Transaction>[];

  /// Holds the data for the list of filtered transactions
  ///
  List<Transaction> _filteredTransactions = <Transaction>[];

  /// Holds the data for the total amount expenses
  ///
  double totalExpense = 0.0;

  /// Holds the data for the total amount income
  ///
  double totalIncome = 0.0;

  /// Holds the data for the selected viewing type either [day] or [month]
  ///
  TransactionViewType _transactionViewType = defaultViewType;

  /// Holds the data for the selected date
  ///
  DateTime _selectedDate = DateTime.now();

  /// Holds the data if the [_selectedDate] is current day or current month
  ///
  bool isCurrentDate = true;

  void openSearch() {
    AppLogger.info('Open transaction search');
    _isSearching = true;
    update();
  }

  void closeSearch() {
    AppLogger.info('Close transaction search');
    _isSearching = false;
    search('');
  }

  void search(String text) {
    _query = text.trim().toLowerCase();
    _applySearch();
    update();
  }

  void _applySearch() {
    final bool searchAmounts = RegExp(r'[0-9]').hasMatch(_query);
    final TransactionLabel? label = _labelFilter;
    final AccountType? accountType = _accountTypeFilter;
    _filteredTransactions = hasFilter
        ? _transactions.where((Transaction entry) {
            return (accountType == null || entry.account?.type == accountType) &&
                (label == null || matchesTransactionLabel(entry, label)) &&
                (!hasSearchQuery || _matchesSearch(entry, searchAmounts));
          }).toList()
        : _transactions;
    _setTotalValues();
  }

  bool _matchesSearch(Transaction transaction, bool searchAmounts) {
    return (transaction.remarks?.toLowerCase() ?? '').contains(_query) ||
        (transaction.account?.title.toLowerCase() ?? '').contains(_query) ||
        (searchAmounts &&
            (transaction.amount.toString().contains(_query) ||
                transaction.amount.toStringAsFixed(2).contains(_query) ||
                amountFormatter(transaction.amount.abs()).contains(_query)));
  }

  void _setTotalValues() {
    double overAllExpense = 0.0;
    double overAllIncome = 0.0;
    for (final Transaction transaction in _filteredTransactions) {
      if (transaction.transactionType == TransactionType.income.valueString) {
        overAllIncome += transaction.amount;
      } else {
        overAllExpense += transaction.amount;
      }
    }
    totalExpense = overAllExpense;
    totalIncome = overAllIncome;
  }

  /// Get unmodifiable [_filteredTransactions]
  ///
  ///
  UnmodifiableListView<Transaction> get filteredTransaction =>
      UnmodifiableListView<Transaction>(_filteredTransactions);

  Future<void> getTransactionList({bool showLoading = true}) async {
    final int loadId = ++_loadId;
    final List<String> whereArgs = _getWhereArgs();
    if (showLoading) {
      status = Status.LOADING;
    }
    try {
      final List<Transaction> transactions =
          await transactionRepository.getTransactions(
        where:
            "COALESCE(NULLIF(${DBKey.TRANSACTION_DATE}, ''), ${DBKey.UPDATED_AT}) >= ? "
            "AND COALESCE(NULLIF(${DBKey.TRANSACTION_DATE}, ''), ${DBKey.UPDATED_AT}) < ?",
        whereArgs: whereArgs,
      );
      if (isClosed || loadId != _loadId) {
        return;
      }
      _transactions = transactions;
      labelOptions = transactionLabelOptions(transactions);
      _applySearch();
      status = Status.COMPLETED;
    } catch (_) {
      AppLogger.error('Transaction list load failed');
      if (!isClosed && loadId == _loadId) {
        status = Status.ERROR;
      }
    }
  }

  /// A getter for [_transactionViewType]
  ///
  TransactionViewType get transactionViewType => _transactionViewType;

  /// A setter for [_transactionViewType]
  ///
  /// It will set [isCurrentDate].
  /// It will fetch transaction list
  ///
  set transactionViewType(TransactionViewType viewType) {
    AppLogger.info('Change transaction grouping');
    _transactionViewType = viewType;
    setIsCurrentDate();
    getTransactionList();
  }

  /// Check and return true if [_selectedDate] is a current date
  /// and [_transactionViewType] is equals [TransactionViewType.day]
  ///
  bool get isCurrentDay {
    final DateTime dateNow = DateTime.now();
    final DateTime selected =
        DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    final DateTime currentDate =
        DateTime(dateNow.year, dateNow.month, dateNow.day);

    return selected.isAtSameMomentAs(currentDate) &&
        _transactionViewType == TransactionViewType.day;
  }

  /// Set is [isCurrentDate]
  ///
  void setIsCurrentDate() {
    final DateTime dateNow = DateTime.now();
    final DateTime selectedDate =
        DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);

    DateTime currentDate;
    if (_transactionViewType == TransactionViewType.day) {
      currentDate = DateTime(dateNow.year, dateNow.month, dateNow.day);
    } else {
      currentDate = budgetCycles.at(dateNow).start;
    }

    if (selectedDate.isBefore(currentDate)) {
      isCurrentDate = false;
    } else {
      isCurrentDate = true;
    }
  }

  /// A getter for [_selectedDate]
  ///
  DateTime get selectedDate => _selectedDate;

  /// A setter for [_selectedDate]
  ///
  /// It will set [isCurrentDate].
  /// It will fetch transaction list
  ///
  set selectedDate(DateTime selectedDate) {
    AppLogger.info('Choose transaction period');
    _selectedDate = selectedDate;
    setIsCurrentDate();
    getTransactionList();
  }

  /// View today's transactions
  /// This will set [_transactionViewType] into [TransactionViewType.day]
  ///
  void viewTodayTransaction() {
    AppLogger.info('Show today’s transactions');
    _transactionViewType = TransactionViewType.day;
    selectedDate = DateTime.now();
  }

  /// Retrieve previous date.
  /// It will trigger to fetch the list of transactions
  ///
  void previous() {
    AppLogger.info('Show previous transaction period');
    if (_transactionViewType == TransactionViewType.day) {
      selectedDate = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day - 1,
      );
    } else {
      selectedDate = dayBefore(budgetCycles.at(selectedDate).start);
    }
  }

  /// Retrieve next date.
  /// It will trigger to fetch the list of transactions
  ///
  void next() {
    AppLogger.info('Show next transaction period');
    if (_transactionViewType == TransactionViewType.day) {
      selectedDate = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day + 1,
      );
    } else {
      selectedDate = budgetCycles.at(selectedDate).end;
    }
  }

  ({DateTime start, DateTime endExclusive}) get selectedPeriod {
    if (_transactionViewType == TransactionViewType.day) {
      return (
        start: DateTime(
            _selectedDate.year, _selectedDate.month, _selectedDate.day),
        endExclusive: DateTime(
            _selectedDate.year, _selectedDate.month, _selectedDate.day + 1),
      );
    }
    final BudgetPeriod period = budgetCycles.at(_selectedDate);
    return (start: period.start, endExclusive: period.end);
  }

  List<String> _getWhereArgs() {
    final (:start, :endExclusive) = selectedPeriod;
    return <String>[budgetDateKey(start), budgetDateKey(endExclusive)];
  }

  /// Get title
  /// This will display into the appbar
  ///
  String getTitle() {
    if (_transactionViewType == TransactionViewType.day) {
      return '${getFullMonth(_selectedDate.month)} '
          '${_selectedDate.day.toString().padLeft(2, '0')}, '
          '${selectedDate.year}';
    } else {
      return budgetCycles.at(_selectedDate).label;
    }
  }

  /// Get currency name
  ///
  String getCurrency() => settingsProvider.settings.currency?.name ?? 'P';
}
