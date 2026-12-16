import 'package:flutter/material.dart';

class BudgetDialog extends StatelessWidget {
  const BudgetDialog({
    required this.description,
    this.title = '',
    this.button1Title = 'Ok',
    this.button2Title = 'Close',
    this.showButton1 = true,
    this.showButton2 = true,
    this.onButton1Press,
    this.onButton2Press,
  });

  final String title;
  final String description;
  final String button1Title;
  final String button2Title;
  final bool showButton1;
  final bool showButton2;
  final Function? onButton1Press;
  final Function? onButton2Press;

  @override
  Widget build(BuildContext context) => AlertDialog(
        constraints: const BoxConstraints(maxWidth: 480),
        scrollable: true,
        title: title.isEmpty ? null : Text(title),
        content: description.isEmpty ? null : Text(description),
        actions: <Widget>[
          if (showButton2)
            TextButton(
              onPressed: () => onButton2Press?.call(),
              child: Text(button2Title),
            ),
          if (showButton1)
            FilledButton(
              onPressed: () => onButton1Press?.call(),
              child: Text(button1Title),
            ),
        ],
      );
}
