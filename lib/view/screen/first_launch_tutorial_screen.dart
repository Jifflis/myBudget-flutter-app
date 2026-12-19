import 'package:flutter/material.dart';

import '../../routes.dart';

class FirstLaunchTutorialScreen extends StatefulWidget {
  const FirstLaunchTutorialScreen({super.key});

  @override
  State<FirstLaunchTutorialScreen> createState() =>
      _FirstLaunchTutorialScreenState();
}

typedef _TutorialStep = ({IconData icon, String title, String instructions});

class _FirstLaunchTutorialScreenState extends State<FirstLaunchTutorialScreen> {
  static const List<_TutorialStep> _steps = <_TutorialStep>[
    (
      icon: Icons.account_balance_wallet_outlined,
      title: 'Create your first budget',
      instructions: 'On Home, tap Add budget. Give it a name like Groceries '
          'and enter how much you want to spend this cycle.',
    ),
    (
      icon: Icons.receipt_long_outlined,
      title: 'Record income and expenses',
      instructions: 'Tap your budget on Home, or open Transactions and tap '
          'Add transaction. Choose Income or Expense, enter the amount, '
          'and tap Save.',
    ),
    (
      icon: Icons.event_repeat_outlined,
      title: 'Keep track of regular bills',
      instructions: 'Open Bills and tap Add bill to track a regular payment. '
          'For more help, open Settings and choose My Budgeter guide.',
    ),
  ];

  int _index = 0;

  void _openHome() {
    Routes.pushReplacementNamed(Routes.SCREEN_MAIN);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final _TutorialStep step = _steps[_index];
    final bool isLast = _index == _steps.length - 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Getting started')),
      body: SafeArea(
        child: SingleChildScrollView(
          key: ValueKey<int>(_index),
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  LinearProgressIndicator(
                    value: (_index + 1) / _steps.length,
                    semanticsLabel:
                        'Tutorial step ${_index + 1} of ${_steps.length}',
                  ),
                  const SizedBox(height: 28),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: CircleAvatar(
                      radius: 32,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      foregroundColor: theme.colorScheme.onPrimaryContainer,
                      child: Icon(step.icon, size: 32),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child:
                        Text(step.title, style: theme.textTheme.headlineSmall),
                  ),
                  const SizedBox(height: 12),
                  Text(step.instructions, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed:
                        isLast ? _openHome : () => setState(() => _index++),
                    child: Text(isLast ? 'Start budgeting' : 'Next'),
                  ),
                  if (_index > 0)
                    TextButton(
                      onPressed: () => setState(() => _index--),
                      child: const Text('Previous step'),
                    ),
                  TextButton(
                    onPressed: _openHome,
                    child: const Text('Skip tutorial'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
