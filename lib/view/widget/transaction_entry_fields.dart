import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../enum/transaction_type.dart';

class TransactionTypeSelector extends StatelessWidget {
  const TransactionTypeSelector({
    super.key,
    required this.type,
    required this.onChanged,
  });

  final TransactionType type;
  final ValueChanged<TransactionType>? onChanged;

  @override
  Widget build(BuildContext context) => SegmentedButton<TransactionType>(
        expandedInsets: EdgeInsets.zero,
        selected: <TransactionType>{type},
        showSelectedIcon: false,
        onSelectionChanged: onChanged == null
            ? null
            : (Set<TransactionType> values) => onChanged!(values.single),
        segments: const <ButtonSegment<TransactionType>>[
          ButtonSegment<TransactionType>(
            value: TransactionType.expense,
            icon: Icon(Icons.north_east),
            label: Text('Expense'),
          ),
          ButtonSegment<TransactionType>(
            value: TransactionType.income,
            icon: Icon(Icons.south_west),
            label: Text('Income'),
          ),
        ],
      );
}

class TransactionAmountCard extends StatelessWidget {
  const TransactionAmountCard(
      {super.key, required this.type, required this.child});

  final TransactionType type;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Card(
      color: type == TransactionType.income
          ? colors.secondaryContainer
          : colors.primaryContainer,
      elevation: 0,
      margin: EdgeInsets.zero,
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

class TransactionAmountField extends StatelessWidget {
  const TransactionAmountField({
    super.key,
    required this.type,
    required this.currency,
    required this.controller,
    required this.validator,
    this.enabled = true,
  });

  final TransactionType type;
  final String? currency;
  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return TransactionAmountCard(
      type: type,
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
        ],
        style: theme.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurface,
        ),
        decoration: InputDecoration(
          labelText: 'Amount',
          hintText: '0.00',
          prefixText:
              currency == null || currency!.isEmpty ? null : '$currency ',
          prefixStyle: theme.textTheme.titleMedium,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          fillColor: theme.colorScheme.surface,
          filled: true,
        ),
        validator: validator,
      ),
    );
  }
}

class TransactionAccountDateLayout extends StatelessWidget {
  const TransactionAccountDateLayout({
    super.key,
    required this.account,
    required this.date,
  });

  final Widget account;
  final Widget date;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          if (constraints.maxWidth >=
              MediaQuery.textScalerOf(context).scale(470)) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(flex: 3, child: account),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: date),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[account, const SizedBox(height: 12), date],
          );
        },
      );
}
