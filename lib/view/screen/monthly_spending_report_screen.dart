import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mybudget/util/app_logger.dart';

import '../../constant/db_keys.dart';
import '../../model/budget_cycle.dart';
import '../../model/monthly_spending_report.dart';
import '../../model/transaction.dart';
import '../../model/transaction_labels.dart';
import '../../repository/transaction_repository.dart';
import '../../routes.dart';
import '../../util/number_util.dart';
import '../widget/summary_totals.dart';
import '../widget/transaction_label_filter.dart';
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

typedef _ReportData = ({
  BudgetPeriod period,
  BudgetPeriod previous,
  List<Transaction> entries,
});

class _ReportBodyState extends State<_ReportBody> {
  static final DateTime _earliest = DateTime(1900);
  late BudgetPeriod _period = budgetCycles.at(DateTime.now());
  late Future<_ReportData> _report = _load(_period);
  TransactionLabel? _filter;

  Future<_ReportData> _load(BudgetPeriod period) => AppLogger.load(
        'Spending report could not be loaded',
        () => _readReport(period),
      );

  Future<_ReportData> _readReport(BudgetPeriod period) async {
    final BudgetPeriod previous = budgetCycles.at(dayBefore(period.start));
    const String date =
        "COALESCE(NULLIF(${DBKey.TRANSACTION_DATE}, ''), ${DBKey.UPDATED_AT})";
    final List<Transaction> entries =
        await TransactionRepository().getTransactions(
      where: '$date >= ? AND $date < ?',
      whereArgs: <String>[
        budgetDateKey(previous.start),
        budgetDateKey(period.end)
      ],
    );
    return (period: period, previous: previous, entries: entries);
  }

  void _selectMonth(DateTime date) {
    AppLogger.info('Change spending report month');
    setState(() {
      _period = budgetCycles.at(date);
      _report = _load(_period);
    });
  }

  Future<void> _pickMonth() async {
    AppLogger.info('Open spending report month picker');
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: _period.start,
      firstDate: _earliest,
      lastDate: DateTime.now(),
      helpText: 'Choose a date in the budget period',
    );
    if (mounted && date != null) {
      _selectMonth(date);
    }
  }

  Future<void> _openAccount(SpendingAccount account) async {
    AppLogger.info('Open spending report budget details');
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
              subtitle: Text(_period.label),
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
      _selectMonth(_period.start);
    }
  }

  String _money(double value) => '${widget.currency} ${amountFormatter(value)}';

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final DateTime next = _period.end;
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              IconButton(
                tooltip: 'Previous month',
                onPressed: _period.start.isAfter(_earliest)
                    ? () => _selectMonth(dayBefore(_period.start))
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Flexible(
                child: OutlinedButton(
                  onPressed: _pickMonth,
                  child: Text(_period.label),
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
          child: FutureBuilder<_ReportData>(
            future: _report,
            builder:
                (BuildContext context, AsyncSnapshot<_ReportData> snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: () => _selectMonth(_period.start),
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

  Widget _buildReport(BuildContext context, _ReportData data) {
    final TransactionLabel? filter = _filter;
    final MonthlySpendingReport report = MonthlySpendingReport(
      data.period,
      data.previous,
      filter == null
          ? data.entries
          : data.entries
              .where(
                  (Transaction entry) => matchesTransactionLabel(entry, filter))
              .toList(),
    );
    final double difference = report.expenses - report.previousExpenses;
    final String change = amountFormatter(difference.abs()) == '0.00'
        ? 'No change in spending'
        : '${_money(difference.abs())} ${difference > 0 ? 'more' : 'less'} spent';
    final ColorScheme colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: TransactionLabelFilter(
            options: transactionLabelOptions(data.entries),
            selected: _filter,
            onChanged: (TransactionLabel? filter) =>
                setState(() => _filter = filter),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (_period.isTransition)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text('Transition period'),
                  ),
                SummaryTotals(
                  currency: widget.currency,
                  totals: <(String, double)>[
                    ('Income', report.income),
                    ('Expenses', report.expenses),
                    ('Previous period', report.previousExpenses),
                  ],
                ),
                const SizedBox(height: 12),
                Text(change, style: TextStyle(color: colors.onSurfaceVariant)),
                if (budgetCycles.at(dayBefore(_period.start)).isTransition)
                  const Text('Compared with a transition period'),
              ],
            ),
          ),
        ),
        if (report.categories.isNotEmpty) ...<Widget>[
          const SizedBox(height: 20),
          Text('Spending by category',
              style: Theme.of(context).textTheme.titleMedium),
          for (final SpendingCategory category in report.categories)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(category.name ?? 'Uncategorized'),
              trailing: Text(_money(category.total)),
            ),
        ],
        const SizedBox(height: 20),
        Text('Spending by budget',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (report.accounts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(filter == null
                ? 'No expenses recorded in this period.'
                : 'No expenses match this filter.'),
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
