import 'package:flutter/material.dart';

class AddAccountSuccessWidget extends StatelessWidget {
  const AddAccountSuccessWidget({
    Key? key,
    required this.close,
    required this.addAnother,
    required this.message,
  }) : super(key: key);
  final Function close;
  final Function addAnother;
  final String message;

  @override
  Widget build(BuildContext context) => AlertDialog(
        constraints: const BoxConstraints(maxWidth: 440),
        scrollable: true,
        icon: const Icon(Icons.check_circle_outline),
        title: const Text('Budget added'),
        content: Text(message),
        actions: <Widget>[
          TextButton(onPressed: () => close(), child: const Text('Close')),
          FilledButton(
              onPressed: () => addAnother(), child: const Text('Add another')),
        ],
      );
}
