import '../constant/db_keys.dart';
import 'base_model.dart';

enum BudgetAlertStatus { approachingLimit, overBudget }

enum AccountType {
  regular('Regular', 'regular'),
  // Preserve the value used by existing databases and backups.
  occasional('Occasional', 'unregular');

  const AccountType(this.label, this.storageValue);

  final String label;
  final String storageValue;
}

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
    this.isInactive = false,
    this.hasTransactionsInCycle = false,
    this.type = AccountType.regular,
    this.budgetAlertPercent,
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

  static const int defaultAlertPercent = 80;

  String accountId;
  String budgetSeriesId;
  String title;
  double budget;
  double expense;
  double balance;
  double? adjusted;
  double income;
  bool autoDeduct;
  bool isInactive;

  /// Derived from dated transactions for the selected Home budget cycle.
  bool hasTransactionsInCycle;
  AccountType type;
  int? budgetAlertPercent;
  String userId;
  String summaryId;

  BudgetAlertStatus? get budgetAlertStatus {
    final int? threshold = budgetAlertPercent;
    if (threshold == null || !expense.isFinite || !budget.isFinite) {
      return null;
    }
    final double spent = (expense * 100).roundToDouble();
    final double limit = (budget * 100).roundToDouble();
    if (spent > limit) {
      return BudgetAlertStatus.overBudget;
    }
    if (limit > 0 && spent * 100 >= limit * threshold) {
      return BudgetAlertStatus.approachingLimit;
    }
    return null;
  }

  @override
  void fromJson(Map<String, dynamic> json) {
    accountId = json[DBKey.ACCOUNT_ID];
    budgetSeriesId = json[DBKey.BUDGET_SERIES_ID] as String? ?? accountId;
    title = json[DBKey.TITLE]?.toString() ?? '';
    budget = json[DBKey.BUDGET];
    expense = json[DBKey.EXPENSE];
    balance = json[DBKey.BALANCE];
    autoDeduct = json[DBKey.AUTO_DEDUCT] != 0;
    isInactive = json[DBKey.ACCOUNT_INACTIVE] == 1;
    hasTransactionsInCycle = json['has_period_transactions'] == 1;
    type = json[DBKey.ACCOUNT_TYPE] == AccountType.occasional.storageValue
        ? AccountType.occasional
        : AccountType.regular;
    budgetAlertPercent = (json[DBKey.BUDGET_ALERT_PERCENT] as num?)?.toInt();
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
    map[DBKey.ACCOUNT_INACTIVE] = isInactive ? 1 : 0;
    map[DBKey.ACCOUNT_TYPE] = type.storageValue;
    map[DBKey.BUDGET_ALERT_PERCENT] = budgetAlertPercent;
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
