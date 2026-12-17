import 'package:flutter/material.dart';

class TransactionLabelFields extends StatelessWidget {
  const TransactionLabelFields({
    super.key,
    required this.category,
    required this.tags,
    this.enabled = true,
  });

  final TextEditingController category;
  final TextEditingController tags;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        TextFormField(
          controller: category,
          enabled: enabled,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Category (optional)'),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: tags,
          enabled: enabled,
          decoration: const InputDecoration(
            labelText: 'Tags (optional)',
            hintText: 'Separate tags with commas',
          ),
        ),
      ],
    );
  }
}
