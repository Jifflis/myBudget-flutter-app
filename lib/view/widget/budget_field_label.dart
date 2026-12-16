import 'package:flutter/material.dart';

class BudgetFieldLabel extends StatelessWidget {
  const BudgetFieldLabel({
    Key? key,
    required this.label,
    this.fontSize = 16,
  }) : super(key: key);

  final String label;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
            ),
      );
}
