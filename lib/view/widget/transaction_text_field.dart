import 'package:flutter/material.dart';

class TransactionTextField extends StatelessWidget {
  const TransactionTextField({
    Key? key,
    this.hintText,
    this.controller,
    this.validator,
    this.isEnabled,
  }) : super(key: key);

  final String? hintText;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final bool? isEnabled;

  @override
  Widget build(BuildContext context) => TextFormField(
        enabled: isEnabled ?? true,
        validator: validator,
        controller: controller,
        decoration: InputDecoration(hintText: hintText),
      );
}
