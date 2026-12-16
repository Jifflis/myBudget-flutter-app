import 'package:flutter/material.dart';

class BudgetButton extends StatelessWidget {
  const BudgetButton(
    this.onPressed,
    this.text,
  );

  final Function? onPressed;
  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: onPressed == null ? null : () => onPressed!.call(),
          child: Text(text),
        ),
      );
}
