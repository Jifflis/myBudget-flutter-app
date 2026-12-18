import 'package:flutter/material.dart';

import '../../model/account.dart';

class AccountTypeField extends StatelessWidget {
  const AccountTypeField({super.key, required this.value, this.onChanged});

  final AccountType value;
  final ValueChanged<AccountType>? onChanged;

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Account type',
          border: OutlineInputBorder(),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<AccountType>(
            value: value,
            isDense: true,
            isExpanded: true,
            onChanged: onChanged == null
                ? null
                : (AccountType? type) {
                    if (type != null) {
                      onChanged!(type);
                    }
                  },
            items: <DropdownMenuItem<AccountType>>[
              for (final AccountType type in AccountType.values)
                DropdownMenuItem<AccountType>(
                  value: type,
                  child: Text(type.label),
                ),
            ],
          ),
        ),
      );
}
