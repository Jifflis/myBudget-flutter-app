import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../controller/home_controller.dart';
import '../../model/account.dart';
import '../../model/recurring_bill.dart';
import '../../repository/recurring_bill_repository.dart';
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

class _BillListState extends State<_BillList> {
  late Future<List<RecurringBill>> _bills = widget.repository.list();
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on RecurringBillException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Could not update the bill. Try again.');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _bills = widget.repository.list();
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit([RecurringBill? bill]) => _run(() async {
        final List<Account> budgets =
            await widget.repository.availableBudgets();
        if (!mounted) return;
        if (budgets.isEmpty) {
          _showMessage('Add a budget with auto-deduction turned off first.');
          return;
        }
        final RecurringBill? updated = await showDialog<RecurringBill>(
          context: context,
          builder: (_) => _BillEditor(budgets: budgets, bill: bill),
        );
        if (updated != null) await widget.repository.save(updated);
      });

  Future<void> _pay(RecurringBill bill) => _run(() async {
        final (double, DateTime)? payment =
            await showDialog<(double, DateTime)>(
          context: context,
          builder: (_) => _PaymentEditor(bill: bill),
        );
        if (payment == null) return;
        final bool recorded = await widget.repository.recordPayment(
          billId: bill.id,
          due: bill.nextDue,
          amount: payment.$1,
          paymentDate: payment.$2,
        );
        if (recorded && Get.isRegistered<HomeController>()) {
          await Get.find<HomeController>().updateCurrentMonthlyBudgetList();
        }
        if (mounted) {
          _showMessage(recorded
              ? 'Payment recorded.'
              : 'This payment was already recorded.');
        }
      });

  Future<void> _toggle(RecurringBill bill) => _run(() async {
        if (bill.paused) {
          await widget.repository.save(RecurringBill(
            id: bill.id,
            budgetSeriesId: bill.budgetSeriesId,
            name: bill.name,
            amount: bill.amount,
            firstDue: bill.firstDue,
          ));
        } else {
          await widget.repository.pause(bill.id);
        }
      });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<RecurringBill>>(
      future: _bills,
      builder:
          (BuildContext context, AsyncSnapshot<List<RecurringBill>> snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () =>
                  setState(() => _bills = widget.repository.list()),
              child: const Text('Could not load bills. Try again'),
            ),
          );
        }
        final List<RecurringBill>? bills = snapshot.data;
        if (bills == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final DateTime today = DateUtils.dateOnly(DateTime.now());
        final List<RecurringBill> upcoming = <RecurringBill>[];
        final List<RecurringBill> overdue = <RecurringBill>[];
        final List<RecurringBill> paid = <RecurringBill>[];
        final List<RecurringBill> paused = <RecurringBill>[];
        for (final RecurringBill bill in bills) {
          if (bill.paused) {
            paused.add(bill);
          } else if (bill.nextDue.isBefore(today)) {
            overdue.add(bill);
          } else if (bill.isPaidForMonth(today)) {
            paid.add(bill);
          } else {
            upcoming.add(bill);
          }
        }

        return DefaultTabController(
          length: 4,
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
              const TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: <Widget>[
                  Tab(text: 'Upcoming'),
                  Tab(text: 'Overdue'),
                  Tab(text: 'Paid'),
                  Tab(text: 'Paused'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: <Widget>[
                    _buildBillTab(upcoming, 'No upcoming bills.'),
                    _buildBillTab(overdue, 'No overdue bills.'),
                    _buildBillTab(paid, 'No bills paid for this month.',
                        paid: true),
                    _buildBillTab(paused, 'No paused bills.'),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBillTab(List<RecurringBill> bills, String emptyMessage,
      {bool paid = false}) {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: bills.isEmpty ? 1 : bills.length,
      itemBuilder: (BuildContext context, int index) => bills.isEmpty
          ? Text(emptyMessage)
          : _billCard(bills[index], paid: paid),
    );
  }

  Widget _billCard(RecurringBill bill, {required bool paid}) {
    final DateTime now = DateTime.now();
    final bool availableThisMonth =
        !DateTime(bill.nextDue.year, bill.nextDue.month).isAfter(now);
    final String currency = widget.currency;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(bill.name, style: Theme.of(context).textTheme.titleMedium),
            Text('$currency ${amountFormatter(bill.amount)} monthly'),
            Text(
              '${paid ? 'Next due' : 'Due'} ${DateFormat.yMMMd().format(bill.nextDue)}',
            ),
            Text(
              bill.budgetName ?? 'Budget account unavailable',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: <Widget>[
                if (!bill.paused && !paid && availableThisMonth)
                  FilledButton.tonal(
                    onPressed: _busy ? null : () => _pay(bill),
                    child: const Text('Mark as paid'),
                  ),
                TextButton(
                    onPressed: _busy ? null : () => _edit(bill),
                    child: const Text('Edit')),
                TextButton(
                  onPressed: _busy ? null : () => _toggle(bill),
                  child: Text(bill.paused ? 'Resume' : 'Pause'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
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
  late DateTime _due =
      widget.bill?.firstDue ?? DateUtils.dateOnly(DateTime.now());
  late String? _series = widget.budgets
          .where((Account budget) =>
              budget.budgetSeriesId == widget.bill?.budgetSeriesId)
          .firstOrNull
          ?.budgetSeriesId ??
      (widget.bill == null ? widget.budgets.first.budgetSeriesId : null);

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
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
              _amountField(_amount),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _series,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Budget account'),
                items: widget.budgets
                    .map((Account account) => DropdownMenuItem<String>(
                          value: account.budgetSeriesId,
                          child: Text(account.title,
                              overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (String? value) => _series = value,
                validator: (String? value) =>
                    value == null ? 'Choose a budget account' : null,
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
                  if (date != null && mounted) setState(() => _due = date);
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
              if (!_form.currentState!.validate()) return;
              Navigator.pop(
                  context,
                  RecurringBill(
                    id: widget.bill?.id ?? randomID(),
                    budgetSeriesId: _series!,
                    name: _name.text,
                    amount: double.parse(_amount.text),
                    firstDue: _due,
                    paused: widget.bill?.paused ?? false,
                  ));
            },
            child: const Text('Save bill'),
          ),
        ],
      );
}

class _PaymentEditor extends StatefulWidget {
  const _PaymentEditor({required this.bill});

  final RecurringBill bill;

  @override
  State<_PaymentEditor> createState() => _PaymentEditorState();
}

class _PaymentEditorState extends State<_PaymentEditor> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _amount =
      TextEditingController(text: widget.bill.amount.toStringAsFixed(2));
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
                  '${widget.bill.name} · due ${DateFormat.yMMMd().format(widget.bill.nextDue)}'),
              const SizedBox(height: 12),
              _amountField(_amount),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.event_outlined),
                label: Text(DateFormat.yMMMd().format(_paymentDate)),
                onPressed: () async {
                  final DateTime due = widget.bill.nextDue;
                  final DateTime? date = await showDatePicker(
                    context: context,
                    initialDate: _paymentDate,
                    firstDate: DateTime(due.year, due.month),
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

TextFormField _amountField(TextEditingController controller) => TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: const InputDecoration(labelText: 'Amount'),
      validator: (String? value) {
        final double? amount = double.tryParse(value ?? '');
        return amount == null || !amount.isFinite || amount <= 0
            ? 'Enter an amount greater than zero'
            : null;
      },
    );
