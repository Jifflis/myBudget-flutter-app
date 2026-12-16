import 'package:flutter/material.dart';

class SuccessWidget extends StatelessWidget {
  const SuccessWidget({
    Key? key,
    required this.close,
    required this.message,
  }) : super(key: key);
  final Function close;
  final String message;

  @override
  Widget build(BuildContext context) => AlertDialog(
        constraints: const BoxConstraints(maxWidth: 440),
        scrollable: true,
        icon: const Icon(Icons.check_circle_outline),
        title: const Text('Success'),
        content: Text(message),
        actions: <Widget>[
          FilledButton(onPressed: () => close(), child: const Text('Close')),
        ],
      );
}
