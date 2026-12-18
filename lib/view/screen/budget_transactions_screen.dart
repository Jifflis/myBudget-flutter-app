import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:mybudget/util/app_logger.dart';

import '../../enum/transaction_type.dart';
import '../../model/account.dart';
import '../../model/budget_cycle.dart';
import '../../model/transaction.dart';
import '../../provider/settings_provider.dart';
import '../../repository/transaction_repository.dart';
import '../../routes.dart';
import '../widget/summary_totals.dart';
import '../widget/transaction_csv_button.dart';
import 'template_screen.dart';
import 'transactions_screen.dart';

class BudgetTransactionsScreen extends TemplateScreen {
  BudgetTransactionsScreen({required this.budget, required this.currency});

  final Account budget;
  final String currency;

  @override
  Widget get title => Text(budget.title);

  @override
  Widget getLeading(BuildContext context) => const BackButton();

  @override
  Widget buildBody(BuildContext context) => _BudgetTransactions(
        budget: budget,
        currency: currency,
      );
}

class _BudgetTransactions extends StatefulWidget {
  const _BudgetTransactions({required this.budget, required this.currency});

  final Account budget;
  final String currency;

  @override
  State<_BudgetTransactions> createState() => _BudgetTransactionsState();
}

enum _RangePreset { currentCycle, lastCycle, last30Days }

class _BudgetTransactionsState extends State<_BudgetTransactions> {
  late final BudgetPeriod _period =
      budgetCycles.fromId(widget.budget.summaryId);
  DateTimeRange<DateTime>? _dateRange;
  _RangePreset? _preset = _RangePreset.currentCycle;
  late Future<List<Transaction>> _entries = _load();

  Future<List<Transaction>> _load() {
    final DateTimeRange<DateTime>? range = _dateRange;
    return AppLogger.load(
      'Budget transactions could not be loaded',
      () => TransactionRepository().getBudgetTransactions(
        widget.budget,
        start: range?.start ?? _period.start,
        endExclusive: range == null
            ? _period.end
            : DateTime(range.end.year, range.end.month, range.end.day + 1),
      ),
    );
  }

  String get _rangeLabel {
    final DateTimeRange<DateTime>? range = _dateRange;
    if (range == null) {
      return _period.label;
    }
    final DateFormat format = DateFormat.yMMMd();
    return '${format.format(range.start)} – ${format.format(range.end)}';
  }

  Future<void> _pickRange() async {
    AppLogger.info('Open budget transaction date picker');
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final DateTime cycleEnd = dayBefore(_period.end);
    final DateTimeRange<DateTime>? range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: today,
      initialDateRange: _dateRange ??
          DateTimeRange<DateTime>(
            start: _period.start,
            end: cycleEnd.isAfter(today) ? today : cycleEnd,
          ),
      helpText: 'Choose a transaction date range',
      fieldStartLabelText: 'Start date',
      fieldEndLabelText: 'End date',
      saveText: 'Apply',
      confirmText: 'Apply',
    );
    if (mounted && range != null) {
      _setRange(range);
    }
  }

  void _selectPreset(_RangePreset preset) {
    AppLogger.info('Choose budget transaction date preset');
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final BudgetPeriod previous = budgetCycles.at(dayBefore(_period.start));
    final DateTimeRange<DateTime>? range = switch (preset) {
      _RangePreset.currentCycle => null,
      _RangePreset.lastCycle => DateTimeRange<DateTime>(
          start: previous.start,
          end: dayBefore(previous.end),
        ),
      _RangePreset.last30Days => DateTimeRange<DateTime>(
          start: DateTime(today.year, today.month, today.day - 29),
          end: today,
        ),
    };
    _setRange(range, preset: preset);
  }

  void _setRange(DateTimeRange<DateTime>? range, {_RangePreset? preset}) {
    setState(() {
      _dateRange = range;
      _preset = preset;
      _entries = _load();
    });
  }

  void _reload() => setState(() {
        _entries = _load();
      });

  Future<void> _open(String route, Object arguments) async {
    await Navigator.of(context).pushNamed(route, arguments: arguments);
    if (mounted) {
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Transactions',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(_rangeLabel),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    TransactionCsvButton(
                      loadEntries: () => _entries,
                      currency: Get.find<SettingsProvider>()
                              .settings
                              .currency
                              ?.currencyID ??
                          '',
                      fileName: 'my-budget-account-transactions-'
                          '${budgetDateKey(_dateRange?.start ?? _period.start)}'
                          '-to-${budgetDateKey(_dateRange?.end ?? dayBefore(_period.end))}.csv',
                    ),
                    if (!widget.budget.isInactive)
                      IconButton.filledTonal(
                        tooltip: 'Add transaction',
                        icon: const Icon(Icons.add),
                        onPressed: () =>
                            _open(Routes.SCREEN_ADD_TRANSACTION, widget.budget),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: <Widget>[
                    for (final (_RangePreset preset, String label)
                        in const <(_RangePreset, String)>[
                      (_RangePreset.currentCycle, 'Current cycle'),
                      (_RangePreset.lastCycle, 'Last cycle'),
                      (_RangePreset.last30Days, 'Last 30 days'),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _preset == preset,
                        onSelected: (bool selected) {
                          if (selected) {
                            _selectPreset(preset);
                          }
                        },
                      ),
                    TextButton.icon(
                      onPressed: _pickRange,
                      icon: const Icon(Icons.date_range_outlined),
                      label: const Text('Date range'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Transaction>>(
              future: _entries,
              builder: (BuildContext context,
                  AsyncSnapshot<List<Transaction>> snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: _reload,
                      child: const Text('Could not load transactions. Retry'),
                    ),
                  );
                }
                final List<Transaction> entries = snapshot.requireData;
                double income = 0;
                double expenses = 0;
                for (final Transaction entry in entries) {
                  if (entry.transactionType ==
                      TransactionType.income.valueString) {
                    income += entry.amount;
                  } else {
                    expenses += entry.amount;
                  }
                }
                return ListView.builder(
                  itemCount: entries.isEmpty ? 2 : entries.length + 1,
                  itemBuilder: (BuildContext context, int index) {
                    if (index == 0) {
                      return Card(
                        margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: SummaryTotals(
                            currency: widget.currency,
                            totals: <(String, double)>[
                              ('Total income', income),
                              ('Total expenses', expenses),
                            ],
                          ),
                        ),
                      );
                    }
                    if (entries.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                            child: Text(_dateRange == null
                                ? 'No transactions this cycle.'
                                : 'No transactions in this date range.')),
                      );
                    }
                    final Transaction entry = entries[index - 1];
                    return TransactionItem(
                      transaction: entry,
                      currency: widget.currency,
                      onTap: () => _open(Routes.SCREEN_VIEW_TRANSACTION, entry),
                    );
                  },
                );
              },
            ),
          ),
        ],
      );
}
