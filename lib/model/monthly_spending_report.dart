import '../enum/transaction_type.dart';
import 'transaction.dart';

class SpendingAccount {
  SpendingAccount(this.title);

  final String title;
  final List<Transaction> expenses = <Transaction>[];
  double total = 0;
}

class MonthlySpendingReport {
  MonthlySpendingReport(DateTime month, List<Transaction> transactions) {
    final DateTime start = DateTime(month.year, month.month);
    final DateTime prior = DateTime(month.year, month.month - 1);
    final DateTime end = DateTime(month.year, month.month + 1);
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

  final List<SpendingAccount> accounts = <SpendingAccount>[];
  double income = 0;
  double expenses = 0;
  double previousExpenses = 0;
}
