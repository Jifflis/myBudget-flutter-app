import 'dart:collection';

import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';

import '../model/budget_cycle.dart';
import '../enum/status.dart';
import '../model/currency.dart';
import '../model/monthly_summary.dart';
import '../repository/monthly_repository.dart';
import 'base_controller.dart';

class HomeController extends BaseController {
  final MonthlySummaryRepository _monthlySummaryRepository =
      MonthlySummaryRepository();

  List<MonthlySummary> _monthlyBudgetList = <MonthlySummary>[];
  PageController pageController = PageController();

  @override
  void onInit() {
    //set loading status
    reloadMonthlySummaries();
    super.onInit();
  }

  /// get unmodifiable [_monthlyBudgetList]
  ///
  ///
  UnmodifiableListView<MonthlySummary> get monthlyBudgetList =>
      UnmodifiableListView<MonthlySummary>(_monthlyBudgetList);

  /// Initialize [_monthlyBudgetList] data
  ///
  ///
  Future<void> reloadMonthlySummaries({bool showLoading = true}) async {
    if (showLoading) {
      status = Status.LOADING;
    }
    await _monthlySummaryRepository
        .updateMonthlySummary(budgetCycles.at(DateTime.now()).id);
    _monthlyBudgetList =
        await _monthlySummaryRepository.getMonthlySummaryList();
    status = Status.COMPLETED;
  }

  /// Update current monthly budget list
  ///
  ///
  Future<void> updateCurrentMonthlyBudgetList() async {
    await _monthlySummaryRepository
        .updateMonthlySummary(budgetCycles.at(DateTime.now()).id);
    final MonthlySummary? monthlySummary =
        await _monthlySummaryRepository.currentMonthlySummary();

    if (monthlySummary != null) {
      if (_monthlyBudgetList.isEmpty) {
        _monthlyBudgetList.add(monthlySummary);
      } else {
        _monthlyBudgetList[0] = monthlySummary;
      }
      update();
    }
  }

  String getCurrency() {
    final Currency? currency = settingsProvider.settings.currency;
    if (currency == null) {
      return '';
    }
    if (currency.symbol.isNotEmpty) {
      return currency.symbol;
    }

    return NumberFormat.simpleCurrency(name: currency.name).currencySymbol;
  }

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }
}
