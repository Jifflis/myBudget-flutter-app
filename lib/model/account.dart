import 'package:flutter/material.dart';

import '../constant/db_keys.dart';
import 'base_model.dart';

class Account extends BaseModel {
  Account({
    required this.accountId,
    String? budgetSeriesId,
    required this.title,
    required this.summaryId,
    required this.userId,
    this.budget = 0.0,
    this.expense = 0.0,
    this.balance = 0.0,
    this.income = 0.0,
    this.adjusted,
    this.autoDeduct = false,
    DateTime? createdAt,
    DateTime? updatedAT,
    Map<String, dynamic>? json,
    List<String>? notIncludeInMapping,
  })  : budgetSeriesId = budgetSeriesId ?? accountId,
        super(
          notIncludeInMapping: notIncludeInMapping,
          json: json,
          createdAt: createdAt,
          updatedAT: updatedAT,
        );

  String accountId;
  String budgetSeriesId;
  String title;
  double budget;
  double expense;
  double balance;
  double? adjusted;
  double income;
  bool autoDeduct;
  String userId;
  String summaryId;

  @override
  void fromJson(Map<String, dynamic> json) {
    accountId = json[DBKey.ACCOUNT_ID];
    budgetSeriesId = json[DBKey.BUDGET_SERIES_ID] as String? ?? accountId;
    title = json[DBKey.TITLE]?.toString() ?? '';
    budget = json[DBKey.BUDGET];
    expense = json[DBKey.EXPENSE];
    balance = json[DBKey.BALANCE];
    autoDeduct = json[DBKey.AUTO_DEDUCT] != 0;
    adjusted = json[DBKey.ADJUSTED];
    createdAt = DateTime.parse(json[DBKey.CREATED_AT]);
    updatedAT = DateTime.parse(json[DBKey.UPDATED_AT]);
    summaryId = json[DBKey.MONTHLY_SUMMARY_ID];
    userId = json[DBKey.USER_ID];

    //set income
    if (json[DBKey.INCOME] == null || json[DBKey.INCOME].toString().isEmpty) {
      income = 0.0;
    } else {
      income = json[DBKey.INCOME];
    }
  }

  @override
  Map<String, dynamic> toJson() {
    final Map<String, dynamic> map = <String, dynamic>{};
    map[DBKey.ACCOUNT_ID] = accountId;
    map[DBKey.BUDGET_SERIES_ID] = budgetSeriesId;
    map[DBKey.TITLE] = title;
    map[DBKey.BUDGET] = budget;
    map[DBKey.EXPENSE] = expense;
    map[DBKey.BALANCE] = balance;
    map[DBKey.ADJUSTED] = adjusted;
    map[DBKey.INCOME] = income;
    map[DBKey.AUTO_DEDUCT] = autoDeduct ? 1 : 0;
    map[DBKey.CREATED_AT] = createdAt.toString();
    map[DBKey.UPDATED_AT] = updatedAT.toString();
    map[DBKey.USER_ID] = userId;
    map[DBKey.MONTHLY_SUMMARY_ID] = summaryId;
    return filterToJson(map);
  }

  @override
  String toString() {
    return 'Account{accountId: $accountId, title: $title, budget: $budget, expense: $expense, balance: $balance, adjusted: $adjusted, autoDeduct: $autoDeduct}';
  }
}
