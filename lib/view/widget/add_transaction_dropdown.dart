import 'package:flutter/material.dart';

import '../../model/account.dart';

class AddTransactionDropdown<T> extends StatelessWidget {
  const AddTransactionDropdown({
    required this.onChange,
    required this.list,
    required this.selected,
  });

  final Function(T) onChange;
  final List<T> list;
  final T? selected;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      padding: const EdgeInsets.only(left: 15, right: 15),
      width: double.infinity,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          value: selected,
          hint: const Text('Choose a budget account'),
          onChanged: (val) {
            if (val == null) return;
            onChange.call(val);
          },
          items: list
              .map(
                (T item) => DropdownMenuItem<T>(
                  value: item,
                  child: Text(getTitle(item), overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  String getTitle(T item) {
    if (item is Account) {
      return item.title;
    }
    return '';
  }
}
