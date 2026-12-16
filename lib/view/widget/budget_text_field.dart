import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BudgetTextField extends StatelessWidget {
  const BudgetTextField({
    Key? key,
    this.hintText,
    this.controller,
    this.validator,
    this.isEnabled,
    this.textInputFormatterList,
    this.keyboardType,
  }) : super(key: key);

  final String? hintText;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final bool? isEnabled;
  final List<TextInputFormatter>? textInputFormatterList;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) => TextFormField(
        keyboardType: keyboardType,
        inputFormatters: textInputFormatterList,
        enabled: isEnabled ?? true,
        validator: validator,
        controller: controller,
        decoration: InputDecoration(hintText: hintText),
      );
}
