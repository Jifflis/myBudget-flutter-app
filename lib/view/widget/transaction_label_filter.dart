import 'package:flutter/material.dart';

import '../../model/transaction_labels.dart';

class TransactionLabelFilter extends StatelessWidget {
  const TransactionLabelFilter({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.outlined = false,
  });

  static const TransactionLabel _all = (name: null, tag: true);
  final Map<TransactionLabel, String> options;
  final TransactionLabel? selected;
  final ValueChanged<TransactionLabel?> onChanged;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final TransactionLabel? filter = selected;
    final String title = filter == null
        ? 'Category or tag'
        : _label(filter, options[filter] ?? filter.name ?? 'Uncategorized');
    return PopupMenuButton<TransactionLabel>(
      tooltip: 'Filter by category or tag',
      initialValue: selected ?? _all,
      onSelected: (TransactionLabel value) =>
          onChanged(value == _all ? null : value),
      itemBuilder: (_) => <PopupMenuEntry<TransactionLabel>>[
        const PopupMenuItem<TransactionLabel>(
          value: _all,
          child: Text('All transactions'),
        ),
        for (final MapEntry<TransactionLabel, String> option in options.entries)
          PopupMenuItem<TransactionLabel>(
            value: option.key,
            child: Text(_label(option.key, option.value)),
          ),
      ],
      child: outlined
          ? InputDecorator(
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.label_outline),
                suffixIcon: Icon(Icons.arrow_drop_down),
              ),
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            )
          : Chip(
              avatar: const Icon(Icons.filter_list, size: 18),
              label: Text(title),
            ),
    );
  }

  String _label(TransactionLabel filter, String name) =>
      filter.tag ? 'Tag · $name' : 'Category · $name';
}
