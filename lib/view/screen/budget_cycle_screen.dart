import 'package:flutter/material.dart';
import 'package:mybudget/util/app_logger.dart';

import '../../model/budget_cycle.dart';
import '../../repository/budget_cycle_repository.dart';
import 'template_screen.dart';

class BudgetCycleScreen extends TemplateScreen {
  @override
  Widget get title => const Text('Budget cycle');

  @override
  Widget getLeading(BuildContext context) => const BackButton();

  @override
  Widget buildBody(BuildContext context) => const _CycleSettings();
}

class _CycleSettings extends StatefulWidget {
  const _CycleSettings();

  @override
  State<_CycleSettings> createState() => _CycleSettingsState();
}

class _CycleSettingsState extends State<_CycleSettings> {
  late int _day = budgetCycles.pending(DateTime.now())?.day ??
      budgetCycles.changeAt(DateTime.now())?.day ??
      1;
  bool _saving = false;

  Future<void> _save(int day) async {
    AppLogger.info('Save budget cycle setting');
    setState(() => _saving = true);
    try {
      await BudgetCycleRepository().schedule(DateTime.now(), day);
      AppLogger.info('Budget cycle saved', action: 'save_budget_cycle');
      if (mounted) {
        setState(() => _day = day);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
            budgetCycles.pending(DateTime.now()) == null
                ? 'Budget cycle kept.'
                : 'Budget cycle change scheduled.',
          )),
        );
      }
    } catch (_) {
      AppLogger.error('Budget cycle setting failed');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not save the budget cycle. Try again.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final BudgetPeriod current = budgetCycles.at(now);
    final int activeDay = budgetCycles.changeAt(now)?.day ?? 1;
    final int? pendingDay = budgetCycles.pending(now)?.day;
    final BudgetCycleSchedule preview = BudgetCycleSchedule(<CycleChange>[
      ...budgetCycles.changes.where(
        (CycleChange change) => !change.effective.isAfter(now),
      ),
      if (_day != activeDay) (effective: current.end, day: _day),
    ]);
    final BudgetPeriod next = preview.at(current.end);
    final BudgetPeriod regular =
        next.isTransition ? preview.at(next.end) : next;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        DropdownButtonFormField<int>(
          key: ValueKey<int>(_day),
          initialValue: _day,
          decoration: const InputDecoration(labelText: 'Start day'),
          items: List<DropdownMenuItem<int>>.generate(
            31,
            (int index) => DropdownMenuItem<int>(
                value: index + 1, child: Text('${index + 1}')),
          ),
          onChanged: _saving
              ? null
              : (int? value) {
                  if (value != null) {
                    setState(() => _day = value);
                  }
                },
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text('Shorter months start on their last day when needed.'),
        ),
        Card(
          child: Column(
            children: <Widget>[
              ListTile(
                  title: const Text('Current period'),
                  subtitle: Text(current.label)),
              if (next.isTransition)
                ListTile(
                    title: const Text('Transition period'),
                    subtitle: Text(next.label)),
              ListTile(
                  title: const Text('Next regular period'),
                  subtitle: Text(regular.label)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _saving || _day == (pendingDay ?? activeDay)
              ? null
              : () => _save(_day),
          child: const Text('Save budget cycle'),
        ),
        if (pendingDay != null)
          TextButton(
            onPressed: _saving ? null : () => _save(activeDay),
            child: const Text('Cancel scheduled change'),
          ),
      ],
    );
  }
}
