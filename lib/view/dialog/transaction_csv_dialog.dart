import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mybudget/util/app_logger.dart';

import '../../export/transaction_csv.dart';
import '../../model/budget_cycle.dart';
import '../../repository/transaction_repository.dart';

class TransactionCsvDialog extends StatefulWidget {
  const TransactionCsvDialog({
    super.key,
    required this.repository,
    required this.initialRange,
    required this.currency,
  });

  final TransactionRepository repository;
  final DateTimeRange<DateTime> initialRange;
  final String currency;

  @override
  State<TransactionCsvDialog> createState() => _TransactionCsvDialogState();
}

class _TransactionCsvDialogState extends State<TransactionCsvDialog> {
  late DateTimeRange<DateTime> _range = widget.initialRange;
  late Future<TransactionCsv> _data = _load();
  String? _accountId;
  bool _saving = false;
  bool _saveFailed = false;

  Future<TransactionCsv> _load() => AppLogger.load(
        'Transaction CSV data could not be loaded',
        () => TransactionCsv.load(
          widget.repository,
          start: _range.start,
          end: _range.end,
          currency: widget.currency,
        ),
      );

  Future<void> _chooseRange() async {
    AppLogger.info('Choose CSV export dates');
    final DateTimeRange<DateTime>? range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateUtils.dateOnly(DateTime.now()),
      initialDateRange: _range,
      helpText: 'Choose export dates',
    );
    if (mounted && range != null) {
      setState(() {
        _range = range;
        _accountId = null;
        _saveFailed = false;
        _data = _load();
      });
    }
  }

  Future<void> _save(TransactionCsv data) async {
    AppLogger.info('Save transaction CSV');
    if (_saving) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      final String? path = await data.save(
        fileName: 'my-budget-transactions-${budgetDateKey(_range.start)}'
            '-to-${budgetDateKey(_range.end)}.csv',
        accountId: _accountId,
      );
      if (path != null && mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      AppLogger.error('Transaction CSV save failed');
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TransactionCsv>(
      future: _data,
      builder: (BuildContext context, AsyncSnapshot<TransactionCsv> snapshot) {
        final TransactionCsv? data =
            snapshot.connectionState == ConnectionState.done
                ? snapshot.data
                : null;
        final Map<String, String> accounts =
            data?.accounts ?? <String, String>{};
        final int count = data?.count(_accountId) ?? 0;
        final DateFormat format = DateFormat.yMMMd();
        return PopScope(
          canPop: !_saving,
          child: AlertDialog(
            scrollable: true,
            title: const Text('Export transactions'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: _saving ? null : _chooseRange,
                  icon: const Icon(Icons.date_range_outlined),
                  label: Text(
                      '${format.format(_range.start)} – ${format.format(_range.end)}'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  key: ValueKey<Future<TransactionCsv>>(_data),
                  initialValue: _accountId ?? '',
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Budget account'),
                  items: <DropdownMenuItem<String>>[
                    const DropdownMenuItem<String>(
                      value: '',
                      child: Text('All budget accounts'),
                    ),
                    for (final MapEntry<String, String> account
                        in accounts.entries)
                      DropdownMenuItem<String>(
                        value: account.key,
                        child: Text(account.value,
                            overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: accounts.isEmpty || _saving
                      ? null
                      : (String? value) {
                          setState(() {
                            _accountId = value == '' ? null : value;
                            _saveFailed = false;
                          });
                        },
                ),
                const SizedBox(height: 16),
                if (snapshot.connectionState != ConnectionState.done)
                  const LinearProgressIndicator()
                else if (snapshot.hasError)
                  TextButton(
                    onPressed: () => setState(() => _data = _load()),
                    child: const Text('Could not load transactions. Retry'),
                  )
                else
                  Text(switch (count) {
                    0 => 'No transactions in this range.',
                    1 => '1 transaction',
                    _ => '$count transactions',
                  }),
                if (_saveFailed)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      'Could not save the CSV. Please try again.',
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: _saving || data == null || count == 0
                    ? null
                    : () => _save(data),
                child: Text(_saving ? 'Saving…' : 'Save CSV'),
              ),
            ],
          ),
        );
      },
    );
  }
}
