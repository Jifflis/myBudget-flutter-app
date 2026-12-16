import 'package:flutter/material.dart';

class BudgetTextFieldIconButton extends StatelessWidget {
  const BudgetTextFieldIconButton(
      {Key? key,
      this.hintText,
      this.controller,
      this.validator,
      this.isEnabled,
      this.onChanged,
      @required this.onPressed,
      @required this.iconData})
      : super(key: key);

  final String? hintText;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final bool? isEnabled;
  final Function? onPressed;
  final Function(String)? onChanged;
  final IconData? iconData;

  @override
  Widget build(BuildContext context) => TextFormField(
        enabled: isEnabled ?? true,
        validator: validator,
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hintText,
          suffixIcon: IconButton(
            onPressed: onPressed == null ? null : () => onPressed!.call(),
            icon: Icon(iconData),
          ),
        ),
      );
}
