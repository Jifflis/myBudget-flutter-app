import 'package:flutter/material.dart';

class AddTransactionSuccessWidget extends StatelessWidget {
  const AddTransactionSuccessWidget({
    Key? key,
    required this.close,
    required this.addAnother,
    required this.title,
    required this.amount,
    required this.remarks,
  }) : super(key: key);
  final Function close;
  final Function addAnother;
  final String title;
  final String amount;
  final String remarks;

  @override
  Widget build(BuildContext context) => AlertDialog(
        constraints: const BoxConstraints(maxWidth: 440),
        scrollable: true,
        icon: const Icon(Icons.check_circle_outline),
        title: const Text('Transaction added'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(amount),
            if (remarks.trim().isNotEmpty) Text(remarks),
          ],
        ),
        actions: <Widget>[
          TextButton(onPressed: () => close(), child: const Text('Close')),
          FilledButton(
              onPressed: () => addAnother(), child: const Text('Add another')),
        ],
      );
}
