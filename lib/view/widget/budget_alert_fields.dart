import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BudgetAlertFields extends StatelessWidget {
  const BudgetAlertFields({
    super.key,
    required this.enabled,
    required this.onChanged,
    required this.percentController,
  });

  final bool enabled;
  final ValueChanged<bool> onChanged;
  final TextEditingController percentController;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Spending alerts'),
            subtitle: const Text(
                'Show a warning as spending approaches this budget.'),
            value: enabled,
            onChanged: onChanged,
          ),
          if (enabled)
            TextFormField(
              controller: percentController,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              decoration: const InputDecoration(
                labelText: 'Warn at',
                suffixText: '% spent',
              ),
              validator: (String? value) {
                final int? percent = int.tryParse(value ?? '');
                return percent == null || percent < 1 || percent > 100
                    ? 'Enter a percentage from 1 to 100.'
                    : null;
              },
            ),
        ],
      );
}
