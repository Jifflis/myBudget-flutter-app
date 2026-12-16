import 'package:flutter/material.dart';

class BudgetDateSelectorButton extends StatelessWidget {
  const BudgetDateSelectorButton(
      {Key? key,
      required this.selectedDate,
      required this.dateCallBack,
      required this.text,
      this.enabled = false,
      this.fontSize = 16,
      this.firstDate})
      : super(key: key);
  final DateTime selectedDate;
  final DateTime? firstDate;
  final Function(DateTime) dateCallBack;
  final bool enabled;
  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      child: Container(
        child: Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
          ),
        ),
      ),
      onTap: enabled ?? true
          ? () async {
              final DateTime? dateTime = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: firstDate ?? DateTime(1900),
                lastDate: DateTime.now(),
                builder: (BuildContext context, Widget? child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: Theme.of(context).colorScheme.copyWith(
                            primary: Colors.purple.shade800,
                            secondary: Colors.purple.shade800,
                            onPrimary: Colors.white,
                          ),
                    ),
                    child: child!,
                  );
                },
              );
              if (dateTime != null) {
                dateCallBack(dateTime);
              }
            }
          : () {},
    );
  }
}
