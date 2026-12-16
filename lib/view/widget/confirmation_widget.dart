import 'package:flutter/material.dart';

class ConfirmationWidget extends StatelessWidget {
  const ConfirmationWidget({
    Key? key,
    required this.yes,
    required this.cancel,
    required this.message,
  }) : super(key: key);
  final Function yes;
  final Function cancel;
  final String message;

  @override
  Widget build(BuildContext context) => AlertDialog(
        constraints: const BoxConstraints(maxWidth: 440),
        scrollable: true,
        icon: const Icon(Icons.help_outline),
        content: Text(message),
        actions: <Widget>[
          TextButton(onPressed: () => cancel(), child: const Text('Cancel')),
          FilledButton(onPressed: () => yes(), child: const Text('Yes')),
        ],
      );
}
