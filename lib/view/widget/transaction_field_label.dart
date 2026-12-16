import 'package:flutter/material.dart';

import 'budget_field_label.dart';

class TransactionFieldLabel extends StatelessWidget {
  const TransactionFieldLabel({Key? key, required this.label})
      : super(key: key);

  final String label;

  @override
  Widget build(BuildContext context) => BudgetFieldLabel(label: label);
}
