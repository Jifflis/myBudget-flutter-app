import '../enum/transaction_type.dart';
import 'budget_cycle.dart';
import 'transaction.dart';

class SpendingAccount {
  SpendingAccount(this.title);

  final String title;
  final List<Transaction> expenses = <Transaction>[];
  double total = 0;
}

class MonthlySpendingReport {
  MonthlySpendingReport(BudgetPeriod period, BudgetPeriod previous,
      List<Transaction> transactions) {
    final DateTime start = period.start;
    final DateTime prior = previous.start;
    final DateTime end = period.end;
    final Map<String, SpendingAccount> byAccount = <String, SpendingAccount>{};

    for (final Transaction entry in transactions) {
      final DateTime? date = entry.date;
      if (date == null || date.isBefore(prior) || !date.isBefore(end)) {
        continue;
      }
      final bool isIncome =
          entry.transactionType == TransactionType.income.valueString;
      if (date.isBefore(start)) {
        if (!isIncome) {
          previousExpenses += entry.amount;
        }
      } else if (isIncome) {
        income += entry.amount;
      } else {
        expenses += entry.amount;
        final String? category = entry.category;
        final String? key = category?.toLowerCase();
        final SpendingCategory existing =
            _categories[key] ?? SpendingCategory(category, 0);
        _categories[key] =
            SpendingCategory(existing.name, existing.total + entry.amount);
        final SpendingAccount account = byAccount.putIfAbsent(
          entry.account?.budgetSeriesId ?? entry.accountID,
          () => SpendingAccount(entry.account?.title ?? 'Unavailable budget'),
        );
        account.expenses.add(entry);
        account.total += entry.amount;
      }
    }
    accounts.addAll(byAccount.values);
    accounts.sort((SpendingAccount a, SpendingAccount b) {
      final int amountOrder = b.total.compareTo(a.total);
      return amountOrder == 0 ? a.title.compareTo(b.title) : amountOrder;
    });
    for (final SpendingAccount account in accounts) {
      account.expenses.sort(
        (Transaction a, Transaction b) => b.date!.compareTo(a.date!),
      );
    }
  }

  final Map<String?, SpendingCategory> _categories =
      <String?, SpendingCategory>{};

  List<SpendingCategory> get categories =>
      _categories.values.toList()..sort((a, b) => b.total.compareTo(a.total));

  final List<SpendingAccount> accounts = <SpendingAccount>[];
  double income = 0;
  double expenses = 0;
  double previousExpenses = 0;
}

class SpendingCategory {
  SpendingCategory(this.name, this.total);

  final String? name;
  final double total;
}
