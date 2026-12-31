import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:mybudget/util/app_logger.dart';

import '../../controller/home_controller.dart';
import '../../controller/main_controller.dart';
import '../../model/account.dart';
import '../../model/bill_installment.dart';
import '../../model/recurring_bill.dart';
import '../../notification/budget_alert_notification_service.dart';
import '../../repository/recurring_bill_repository.dart';
import '../../repository/upcoming_bill_preferences.dart';
import '../../util/id_util.dart';
import '../../util/number_util.dart';
import 'template_screen.dart';

class RecurringBillsScreen extends TemplateScreen {
  RecurringBillsScreen({required this.currency});

  final String currency;

  @override
  Widget get title => const Text('Recurring bills');

  @override
  Widget buildBody(BuildContext context) =>
      _BillList(repository: localRecurringBills(), currency: currency);
}

class _BillList extends StatefulWidget {
  const _BillList({required this.repository, required this.currency});

  final RecurringBillRepository repository;
  final String currency;

  @override
  State<_BillList> createState() => _BillListState();
}

typedef _BillListData = ({
  List<BillInstallment> installments,
  List<RecurringBill> schedules,
  DateTime today,
  DateTime upcomingThrough,
});

class _BillListState extends State<_BillList> with WidgetsBindingObserver {
  late Future<_BillListData> _data = _load();
  StreamSubscription<void>? _autopaySubscription;
  bool _busy = false;

  Future<_BillListData> _load() => AppLogger.load(
        'Recurring bills could not be loaded',
        () async {
          final int days = await UpcomingBillPreferences().readDays();
          final DateTime today = DateUtils.dateOnly(DateTime.now());
          final DateTime upcomingThrough =
              UpcomingBillPreferences.endDate(today, days);
          return (
            installments: await widget.repository
                .installments(through: today, upcomingThrough: upcomingThrough),
            schedules: await widget.repository.list(),
            today: today,
            upcomingThrough: upcomingThrough,
          );
        },
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (Get.isRegistered<MainController>()) {
      _autopaySubscription =
          Get.find<MainController>().autopayChanges.listen((_) {
        if (mounted && !_busy) {
          _reload();
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_autopaySubscription?.cancel());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_busy) {
      _reload();
    }
  }

  void _reload() {
    setState(() {
      _data = _load();
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
      if (Get.isRegistered<MainController>()) {
        Get.find<MainController>().requestAutopay();
      }
    } on RecurringBillException catch (error) {
      AppLogger.error('Recurring bill update rejected');
      if (mounted) {
        _showMessage(error.message);
      }
    } catch (_) {
      AppLogger.error('Recurring bill update failed');
      if (mounted) {
        _showMessage('Could not update the bill. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _data = _load();
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit([RecurringBill? bill]) => _run(() async {
        AppLogger.info('Open recurring bill editor');
        final List<Account> budgets =
            await widget.repository.availableBudgets();
        if (!mounted) return;
        if (budgets.isEmpty) {
          AppLogger.error('No eligible budget for recurring bills');
          _showMessage('Add a budget with auto-deduction turned off first.');
          return;
        }
        final RecurringBill? updated = await showDialog<RecurringBill>(
          context: context,
          builder: (_) => _BillEditor(budgets: budgets, bill: bill),
        );
        if (updated != null) await widget.repository.save(updated);
      });

  Future<void> _editAmount(BillInstallment installment) => _run(() async {
        AppLogger.info('Edit installment amount');
        final (double, bool)? edit = await showDialog<(double, bool)>(
          context: context,
          builder: (_) => _InstallmentAmountEditor(installment: installment),
        );
        if (edit != null) {
          await widget.repository
              .editAmount(installment, edit.$1, future: edit.$2);
        }
      });

  Future<void> _advance(RecurringBill bill) => _run(() async {
        AppLogger.info('Start advance bill payment');
        final DateTime now = DateTime.now();
        final DateTime nextMonth = DateTime(now.year, now.month + 1);
        final DateTime first = bill.occurrenceOnOrAfter(nextMonth);
        final DateTime? target = await showDatePicker(
          context: context,
          helpText: 'Choose the installment due date',
          initialDate: first,
          firstDate: first,
          lastDate: DateTime(first.year + 10, 12, 31),
          selectableDayPredicate: (DateTime date) =>
              bill.occurrenceOnOrAfter(date) == date,
        );
        if (target == null || !mounted) {
          return;
        }
        final BillInstallment draft =
            await widget.repository.advanceDraft(bill, target);
        if (!mounted) {
          return;
        }
        if (draft.paid) {
          _showMessage('This installment is already paid.');
          return;
        }
        if (draft.skipped) {
          _showMessage('Restore this installment before recording a payment.');
          return;
        }
        await _recordPayment(draft, advance: true);
      });

  Future<void> _recordPayment(
    BillInstallment installment, {
    bool advance = false,
  }) async {
    AppLogger.info('Start bill payment');
    final (double, DateTime)? payment = await showDialog<(double, DateTime)>(
      context: context,
      builder: (_) => _PaymentEditor(installment: installment),
    );
    if (payment == null) {
      return;
    }
    final bool recorded = await widget.repository.recordPayment(
      billId: installment.bill.id,
      due: installment.dueDate,
      amount: payment.$1,
      paymentDate: payment.$2,
    );
    if (recorded) {
      if (advance) {
        AppLogger.info('Advance payment recorded', action: 'advance_payment');
      }
      await budgetAlertNotifications.refresh();
      if (Get.isRegistered<HomeController>()) {
        await Get.find<HomeController>().updateCurrentMonthlyBudgetList();
      }
    }
    if (mounted) {
      _showMessage(recorded
          ? 'Payment recorded.'
          : 'This payment was already recorded.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_BillListData>(
      future: _data,
      builder: (BuildContext context, AsyncSnapshot<_BillListData> snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: _reload,
              child: const Text('Could not load bills. Try again'),
            ),
          );
        }
        final _BillListData? data = snapshot.data;
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final List<BillInstallment> unpaid = data.installments
            .where((BillInstallment item) => item.isOpen)
            .toList();
        final List<BillInstallment> overdue = unpaid
            .where((BillInstallment item) => item.dueDate.isBefore(data.today))
            .toList();
        final List<BillInstallment> upcoming = unpaid
            .where((BillInstallment item) =>
                !item.dueDate.isBefore(data.today) &&
                !item.dueDate.isAfter(data.upcomingThrough))
            .toList()
          ..sort((BillInstallment first, BillInstallment second) {
            final int byDate = first.dueDate.compareTo(second.dueDate);
            return byDate == 0
                ? first.bill.name
                    .toLowerCase()
                    .compareTo(second.bill.name.toLowerCase())
                : byDate;
          });
        final List<BillInstallment> paid = data.installments.reversed
            .where((BillInstallment item) => item.paid)
            .toList();
        final List<BillInstallment> skipped = data.installments.reversed
            .where((BillInstallment item) => item.skipped)
            .toList();
        final List<RecurringBill> paused =
            data.schedules.where((RecurringBill bill) => bill.paused).toList();
        return DefaultTabController(
          length: 6,
          initialIndex: overdue.isEmpty ? 0 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : () => _edit(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add bill'),
                  ),
                ),
              ),
              TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: <Widget>[
                  _countedTab('Upcoming', upcoming.length),
                  _countedTab('Overdue', overdue.length),
                  const Tab(text: 'Paid'),
                  const Tab(text: 'Skipped'),
                  const Tab(text: 'Paused'),
                  const Tab(text: 'Schedules'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: <Widget>[
                    _list(
                      upcoming,
                      (BillInstallment item) =>
                          _installmentCard(item, today: data.today),
                      'No bills due through ${DateFormat.yMMMd().format(data.upcomingThrough)}.',
                    ),
                    _list(
                      overdue,
                      (BillInstallment item) =>
                          _installmentCard(item, today: data.today),
                      'No overdue bills.',
                    ),
                    _list(paid, _installmentCard, 'No payments recorded.'),
                    _list(
                      skipped,
                      _installmentCard,
                      'No skipped installments.',
                    ),
                    _list(
                      paused,
                      (RecurringBill bill) =>
                          _scheduleCard(bill, showEdit: false),
                      'No paused schedules.',
                    ),
                    _list(data.schedules, _scheduleCard,
                        'No recurring schedules.'),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Tab _countedTab(String title, int count) {
    if (count == 0) {
      return Tab(text: title);
    }
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(title),
          const SizedBox(width: 6),
          Badge(label: Text('$count')),
        ],
      ),
    );
  }

  Widget _list<T>(List<T> items, Widget Function(T) buildItem, String empty) =>
      ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: items.isEmpty ? 1 : items.length,
        itemBuilder: (_, int index) =>
            items.isEmpty ? Text(empty) : buildItem(items[index]),
      );

  static const ButtonStyle _compactActionStyle = ButtonStyle(
    minimumSize: WidgetStatePropertyAll<Size>(Size(48, 32)),
    padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: 8)),
    tapTargetSize: MaterialTapTargetSize.padded,
  );
  static const TextStyle _compactActionText = TextStyle(fontSize: 12);

  Widget _installmentCard(BillInstallment item, {DateTime? today}) {
    final bool compact = today != null;
    return _card(
      bill: item.bill,
      compact: compact,
      dueStatus: today == null ? null : _dueStatusBadge(item.dueDate, today),
      subtitle: item.skipped
          ? 'Skipped · Due ${DateFormat.yMMMd().format(item.dueDate)}'
          : item.paymentDate == null
              ? 'Due ${DateFormat.yMMMd().format(item.dueDate)}'
              : 'Paid ${DateFormat.yMMMd().format(item.paymentDate!)} · '
                  'Due ${DateFormat.yMMMd().format(item.dueDate)}',
      amount: item.paidAmount ?? item.amount,
      actions: <Widget>[
        if (item.isOpen) ...<Widget>[
          FilledButton.tonal(
            style: compact ? _compactActionStyle : null,
            onPressed: _busy ? null : () => _run(() => _recordPayment(item)),
            child: Text('Mark as paid',
                style: compact ? _compactActionText : null),
          ),
          TextButton(
            style: compact ? _compactActionStyle : null,
            onPressed: _busy ? null : () => _editAmount(item),
            child:
                Text('Edit amount', style: compact ? _compactActionText : null),
          ),
          TextButton(
            style: compact ? _compactActionStyle : null,
            onPressed: _busy ? null : () => _skip(item),
            child: Text('Skip installment',
                style: compact ? _compactActionText : null),
          ),
        ],
        if (item.skipped)
          TextButton(
            onPressed: _busy
                ? null
                : () => _run(
                    () => widget.repository.setSkipped(item, skipped: false)),
            child: const Text('Restore installment'),
          ),
      ],
    );
  }

  Widget _dueStatusBadge(DateTime due, DateTime today) {
    final int days = DateTime.utc(due.year, due.month, due.day)
        .difference(DateTime.utc(today.year, today.month, today.day))
        .inDays;
    final ColorScheme colors = Theme.of(context).colorScheme;
    final (Color background, Color foreground) = switch (days) {
      <= 0 => (colors.errorContainer, colors.onErrorContainer),
      <= 3 => (colors.tertiaryContainer, colors.onTertiaryContainer),
      _ => (colors.secondaryContainer, colors.onSecondaryContainer),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          switch (days) {
            -1 => '1 day overdue',
            < -1 => '${-days} days overdue',
            0 => 'Due today',
            1 => '1 day left',
            _ => '$days days left',
          },
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(color: foreground),
        ),
      ),
    );
  }

  Future<void> _skip(BillInstallment item) =>
      _run(() => widget.repository.setSkipped(item, skipped: true));

  Future<void> _deleteSchedule(RecurringBill bill) => _run(() async {
        final bool? confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            title: const Text('Delete schedule?'),
            content: Text(
              'Delete “${bill.name}” and all its unpaid and skipped '
              'installments? You can only delete bills with no payment history.',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Delete schedule'),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          await widget.repository.deleteSchedule(bill.id);
          if (mounted) _showMessage('Schedule deleted.');
        }
      });

  Widget _scheduleCard(RecurringBill bill, {bool showEdit = true}) => _card(
        bill: bill,
        subtitle: <String>[
          if (bill.paused) 'Paused',
          bill.frequency.label,
          if (!bill.paused)
            'First due ${DateFormat.yMMMd().format(bill.firstDue)}',
          if (bill.autopay) 'Autopay',
        ].join(' · '),
        actions: <Widget>[
          if (!bill.paused)
            FilledButton.tonal(
              onPressed: _busy ? null : () => _advance(bill),
              child: const Text('Pay in advance'),
            ),
          if (showEdit)
            TextButton(
              onPressed: _busy ? null : () => _edit(bill),
              child: const Text('Edit schedule'),
            ),
          TextButton(
            onPressed: _busy
                ? null
                : () => _run(() => bill.paused
                    ? widget.repository.resume(bill.id)
                    : widget.repository.pause(bill.id)),
            child: Text(bill.paused ? 'Resume' : 'Pause'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: _busy ? null : () => _deleteSchedule(bill),
            child: const Text('Delete schedule'),
          ),
        ],
      );

  Widget _card({
    required RecurringBill bill,
    required String subtitle,
    required List<Widget> actions,
    double? amount,
    bool compact = false,
    Widget? dueStatus,
  }) =>
      Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: EdgeInsets.all(compact ? 12 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (compact && amount != null)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      flex: 2,
                      child: Text(bill.name,
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                          '${widget.currency} ${amountFormatter(amount)}',
                          textAlign: TextAlign.end,
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                  ],
                )
              else ...<Widget>[
                Text(bill.name, style: Theme.of(context).textTheme.titleMedium),
                if (amount != null)
                  Text('${widget.currency} ${amountFormatter(amount)}'),
              ],
              if (dueStatus == null)
                Text(subtitle)
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[Text(subtitle), dueStatus],
                  ),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(bill.budgetName ?? 'Budget account unavailable',
                      style: Theme.of(context).textTheme.bodySmall),
                  if (bill.budgetInactive)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        child: Text(
                          'Account inactive',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ),
                    ),
                ],
              ),
              if (actions.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Wrap(
                  spacing: compact ? 4 : 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: actions,
                ),
              ],
            ],
          ),
        ),
      );
}

class _InstallmentAmountEditor extends StatefulWidget {
  const _InstallmentAmountEditor({required this.installment});

  final BillInstallment installment;

  @override
  State<_InstallmentAmountEditor> createState() =>
      _InstallmentAmountEditorState();
}

class _InstallmentAmountEditorState extends State<_InstallmentAmountEditor> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _amount =
      TextEditingController(text: widget.installment.amount.toStringAsFixed(2));
  bool _future = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: const Text('Edit installment amount'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _amountField(_amount),
              const SizedBox(height: 12),
              DropdownButtonFormField<bool>(
                initialValue: false,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Apply to'),
                items: const <DropdownMenuItem<bool>>[
                  DropdownMenuItem<bool>(
                      value: false, child: Text('This installment only')),
                  DropdownMenuItem<bool>(
                      value: true, child: Text('This and future installments')),
                ],
                onChanged: (bool? future) => _future = future ?? false,
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (_form.currentState!.validate()) {
                Navigator.pop(context, (double.parse(_amount.text), _future));
              }
            },
            child: const Text('Save amount'),
          ),
        ],
      );
}

class _BillEditor extends StatefulWidget {
  const _BillEditor({required this.budgets, this.bill});

  final List<Account> budgets;
  final RecurringBill? bill;

  @override
  State<_BillEditor> createState() => _BillEditorState();
}

class _BillEditorState extends State<_BillEditor> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: widget.bill?.name);
  late final TextEditingController _amount =
      TextEditingController(text: widget.bill?.amount.toStringAsFixed(2));
  late BillFrequency _frequency =
      widget.bill?.frequency ?? BillFrequency.monthly;
  late bool _autopay = widget.bill?.autopay ?? false;
  late DateTime _due =
      widget.bill?.firstDue ?? DateUtils.dateOnly(DateTime.now());
  late Account? _budget = widget.bill == null
      ? widget.budgets.firstOrNull
      : widget.budgets
          .where((Account budget) =>
              budget.budgetSeriesId == widget.bill?.budgetSeriesId)
          .firstOrNull;

  late final TextEditingController _budgetName =
      TextEditingController(text: _budget?.title);
  bool _showBudgetSuggestions = false;

  List<Account> get _budgetMatches {
    final String query = _budgetName.text.trim().toLowerCase();
    return widget.budgets
        .where((Account account) => account.title.toLowerCase().contains(query))
        .toList();
  }

  void _selectBudget(Account account) {
    setState(() {
      _budget = account;
      _budgetName.text = account.title;
      _showBudgetSuggestions = false;
    });
    FocusScope.of(context).unfocus();
  }

  Widget _buildBudgetSuggestions() {
    final List<Account> matches = _budgetMatches;
    if (matches.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text('No matching budget accounts.'),
      );
    }
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final Account account in matches)
            ListTile(
              dense: true,
              title: Text(account.title),
              onTap: () => _selectBudget(account),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _budgetName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: Text(
            widget.bill == null ? 'Add recurring bill' : 'Edit recurring bill'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Bill name'),
                validator: (String? value) =>
                    value == null || value.trim().isEmpty
                        ? 'Enter a bill name'
                        : null,
              ),
              const SizedBox(height: 12),
              if (widget.bill == null) ...<Widget>[
                _amountField(_amount, label: 'Estimated amount'),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _budgetName,
                decoration: const InputDecoration(
                  labelText: 'Budget account',
                  hintText: 'Type to search accounts',
                ),
                onTap: () {
                  if (_budget != null) {
                    _budgetName.selection = TextSelection(
                        baseOffset: 0, extentOffset: _budgetName.text.length);
                  }
                },
                onChanged: (_) => setState(() {
                  _budget = null;
                  _showBudgetSuggestions = true;
                }),
                onFieldSubmitted: (_) {
                  if (_budgetMatches.length == 1) {
                    _selectBudget(_budgetMatches.single);
                  }
                },
                validator: (_) => _budget == null
                    ? 'Choose a budget account from the suggestions'
                    : null,
              ),
              if (_showBudgetSuggestions) _buildBudgetSuggestions(),
              if (widget.bill == null) ...<Widget>[
                const SizedBox(height: 12),
                DropdownButtonFormField<BillFrequency>(
                  initialValue: _frequency,
                  decoration: const InputDecoration(labelText: 'Frequency'),
                  items: <DropdownMenuItem<BillFrequency>>[
                    for (final BillFrequency frequency in BillFrequency.values)
                      DropdownMenuItem<BillFrequency>(
                        value: frequency,
                        child: Text(frequency.label),
                      ),
                  ],
                  onChanged: (BillFrequency? frequency) {
                    if (frequency != null) _frequency = frequency;
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event_outlined),
                  label: Text('First due ${DateFormat.yMMMd().format(_due)}'),
                  onPressed: () async {
                    final DateTime? date = await showDatePicker(
                      context: context,
                      initialDate: _due,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(DateTime.now().year + 10, 12, 31),
                    );
                    if (date != null && mounted) {
                      setState(() => _due = date);
                    }
                  },
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Autopay'),
                subtitle: const Text(
                    'Record an expense on the due date for bills paid automatically elsewhere.'),
                value: _autopay,
                onChanged: (bool value) => setState(() => _autopay = value),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (!_form.currentState!.validate()) {
                AppLogger.error('Recurring bill form validation failed');
                return;
              }
              Navigator.pop(
                  context,
                  RecurringBill(
                    id: widget.bill?.id ?? randomID(),
                    budgetSeriesId: _budget!.budgetSeriesId,
                    name: _name.text,
                    amount: double.parse(_amount.text),
                    firstDue: _due,
                    frequency: _frequency,
                    paused: widget.bill?.paused ?? false,
                    autopay: _autopay,
                  ));
            },
            child: const Text('Save bill'),
          ),
        ],
      );
}

class _PaymentEditor extends StatefulWidget {
  const _PaymentEditor({required this.installment});

  final BillInstallment installment;

  @override
  State<_PaymentEditor> createState() => _PaymentEditorState();
}

class _PaymentEditorState extends State<_PaymentEditor> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _amount =
      TextEditingController(text: widget.installment.amount.toStringAsFixed(2));
  DateTime _paymentDate = DateUtils.dateOnly(DateTime.now());

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: const Text('Record payment'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                  '${widget.installment.bill.name} · due ${DateFormat.yMMMd().format(widget.installment.dueDate)}'),
              const SizedBox(height: 12),
              _amountField(_amount),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.event_outlined),
                label: Text(DateFormat.yMMMd().format(_paymentDate)),
                onPressed: () async {
                  final DateTime? date = await showDatePicker(
                    context: context,
                    initialDate: _paymentDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );
                  if (date != null && mounted)
                    setState(() => _paymentDate = date);
                },
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (_form.currentState!.validate()) {
                Navigator.pop(
                    context, (double.parse(_amount.text), _paymentDate));
              }
            },
            child: const Text('Record payment'),
          ),
        ],
      );
}

TextFormField _amountField(TextEditingController controller,
        {String label = 'Amount'}) =>
    TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
      validator: (String? value) {
        final double? amount = double.tryParse(value ?? '');
        return amount == null || !amount.isFinite || amount <= 0
            ? 'Enter an amount greater than zero'
            : null;
      },
    );
