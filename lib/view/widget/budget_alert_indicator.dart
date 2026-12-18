import 'package:flutter/material.dart';

import '../../model/account.dart';

class BudgetAlertIndicator extends StatelessWidget {
  const BudgetAlertIndicator(
      {super.key, required this.account, this.fontWeight});

  final Account account;
  final FontWeight? fontWeight;

  @override
  Widget build(BuildContext context) {
    final BudgetAlertStatus? status = account.budgetAlertStatus;
    if (status == null) {
      return const SizedBox.shrink();
    }
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool overBudget = status == BudgetAlertStatus.overBudget;
    final Color foreground =
        overBudget ? colors.onErrorContainer : colors.onTertiaryContainer;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: overBudget ? colors.errorContainer : colors.tertiaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                  overBudget
                      ? Icons.error_outline
                      : Icons.warning_amber_rounded,
                  size: 16,
                  color: foreground),
              const SizedBox(width: 6),
              Flexible(
                child: Text(overBudget ? 'Over budget' : 'Approaching limit',
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: foreground, fontWeight: fontWeight)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
