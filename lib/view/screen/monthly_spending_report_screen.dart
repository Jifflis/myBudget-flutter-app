import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../constant/db_keys.dart';
import '../../model/monthly_spending_report.dart';
import '../../model/transaction.dart';
import '../../repository/transaction_repository.dart';
import '../../routes.dart';
import '../../util/number_util.dart';
import '../widget/summary_totals.dart';
import 'template_screen.dart';

class MonthlySpendingReportScreen extends TemplateScreen {
  MonthlySpendingReportScreen({required this.currency});

  final String currency;

  @override
  Widget get title => const Text('Reports');

  @override
  Widget getLeading(BuildContext context) => const BackButton();

  @override
  double get maxContentWidth => 960;

  @override
  Widget buildBody(BuildContext context) => _ReportBody(currency: currency);
}

class _ReportBody extends StatefulWidget {
  const _ReportBody({required this.currency});

  final String currency;

  @override
  State<_ReportBody> createState() => _ReportBodyState();
}

class _ReportBodyState extends State<_ReportBody> {
  static final DateTime _earliest = DateTime(1900);
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  late Future<MonthlySpendingReport> _report = _load(_month);

  Future<MonthlySpendingReport> _load(DateTime month) async {
    final DateFormat dateFormat = DateFormat('yyyy-MM-dd');
    final List<Transaction> entries =
        await TransactionRepository().getTransactions(
      where: '${DBKey.TRANSACTION_DATE} >= ? AND ${DBKey.TRANSACTION_DATE} < ?',
      whereArgs: <String>[
        dateFormat.format(DateTime(month.year, month.month - 1)),
        dateFormat.format(DateTime(month.year, month.month + 1)),
      ],
    );
    return MonthlySpendingReport(month, entries);
  }

  void _selectMonth(DateTime date) {
    final DateTime month = DateTime(date.year, date.month);
    setState(() {
      _month = month;
      _report = _load(month);
    });
  }

  Future<void> _pickMonth() async {
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: _month,
      firstDate: _earliest,
      lastDate: DateTime.now(),
      helpText: 'Choose a date in the report month',
    );
    if (mounted && date != null) {
      _selectMonth(date);
    }
  }

  Future<void> _openAccount(SpendingAccount account) async {
    final Transaction? entry = await showModalBottomSheet<Transaction>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext context) => FractionallySizedBox(
        heightFactor: 0.75,
        child: Column(
          children: <Widget>[
            ListTile(
              title: Text(account.title),
              subtitle: Text(DateFormat.yMMMM().format(_month)),
              trailing: IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: account.expenses.length,
                itemBuilder: (BuildContext context, int index) {
                  final Transaction item = account.expenses[index];
                  final String remarks = item.remarks?.trim() ?? '';
                  return ListTile(
                    title: Text(remarks.isEmpty ? 'Expense' : remarks),
                    subtitle: Text(DateFormat.MMMd().format(item.date!)),
                    trailing: Text(_money(item.amount)),
                    onTap: item.account == null
                        ? null
                        : () => Navigator.pop(context, item),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (entry == null || !mounted) {
      return;
    }
    await Navigator.of(context).pushNamed(
      Routes.SCREEN_VIEW_TRANSACTION,
      arguments: entry,
    );
    if (mounted) {
      _selectMonth(_month);
    }
  }

  String _money(double value) => '${widget.currency} ${amountFormatter(value)}';

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final DateTime next = DateTime(_month.year, _month.month + 1);
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              IconButton(
                tooltip: 'Previous month',
                onPressed: _month.isAfter(_earliest)
                    ? () =>
                        _selectMonth(DateTime(_month.year, _month.month - 1))
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Flexible(
                child: OutlinedButton(
                  onPressed: _pickMonth,
                  child: Text(DateFormat.yMMMM().format(_month)),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: next.isAfter(now) ? null : () => _selectMonth(next),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<MonthlySpendingReport>(
            future: _report,
            builder: (BuildContext context,
                AsyncSnapshot<MonthlySpendingReport> snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: () => _selectMonth(_month),
                    child: const Text('Could not load report. Retry'),
                  ),
                );
              }
              return _buildReport(context, snapshot.requireData);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildReport(BuildContext context, MonthlySpendingReport report) {
    final double difference = report.expenses - report.previousExpenses;
    final String change = amountFormatter(difference.abs()) == '0.00'
        ? 'No change in spending'
        : '${_money(difference.abs())} ${difference > 0 ? 'more' : 'less'} spent';
    final ColorScheme colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SummaryTotals(
                  currency: widget.currency,
                  totals: <(String, double)>[
                    ('Income', report.income),
                    ('Expenses', report.expenses),
                    ('Previous month', report.previousExpenses),
                  ],
                ),
                const SizedBox(height: 12),
                Text(change, style: TextStyle(color: colors.onSurfaceVariant)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('Spending by budget',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (report.accounts.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('No expenses recorded this month.'),
          ),
        for (final SpendingAccount account in report.accounts)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(account.title),
              subtitle: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: LinearProgressIndicator(
                        value: report.expenses > 0
                            ? (account.total / report.expenses).clamp(0.0, 1.0)
                            : 0,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(_money(account.total)),
                  ],
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openAccount(account),
            ),
          ),
      ],
    );
  }
}
