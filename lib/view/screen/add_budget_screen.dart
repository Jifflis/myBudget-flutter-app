import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mybudget/util/app_logger.dart';
import 'package:oktoast/oktoast.dart';

import '../../controller/add_budget_controller.dart';
import '../../model/account.dart';
import '../../repository/acount_repository.dart';
import '../widget/account_type_field.dart';
import '../widget/budget_alert_fields.dart';
import '../widget/budget_button.dart';
import '../widget/budget_field_label.dart';
import '../widget/budget_text_field.dart';
import 'template_screen.dart';

class AddBudgetScreen extends TemplateScreen {
  AddBudgetScreen({this.initialAccountType = AccountType.regular});

  final AccountType initialAccountType;

  @override
  Widget getLeading(BuildContext context) => IconButton(
        tooltip: 'Back',
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () {
          final AddBudgetController controller = Get.find();
          controller.resetFields();
          Navigator.pop(context);
        },
      );

  @override
  Widget get title => const Text('Add Budget Account');

  @override
  Widget buildBody(BuildContext context) {
    final AddBudgetController controller = Get.put(
      AddBudgetController(AccountRepository(),
          initialAccountType: initialAccountType),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: SingleChildScrollView(
        child: GetBuilder<AddBudgetController>(
            init: controller,
            builder: (_) {
              return _buildForm(controller, context);
            }),
      ),
    );
  }

  /// Build form
  ///
  Form _buildForm(AddBudgetController controller, BuildContext context) {
    return Form(
      key: controller.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: 24),
          const BudgetFieldLabel(label: 'Account name'),
          const SizedBox(height: 12),
          _buildAccountField(controller),
          const SizedBox(height: 24),
          AccountTypeField(
            value: controller.accountType,
            onChanged: controller.setAccountType,
          ),
          const SizedBox(height: 24),
          const BudgetFieldLabel(label: 'Budget amount'),
          const SizedBox(height: 12),
          _buildBudgetAmountField(controller),
          const SizedBox(height: 12),
          BudgetAlertFields(
            enabled: controller.alertsEnabled,
            onChanged: controller.setAlertsEnabled,
            percentController: controller.alertPercentController,
          ),
          const SizedBox(height: 24),
          _buildButton(context, controller),
        ],
      ),
    );
  }

  BudgetTextField _buildAccountField(AddBudgetController controller) {
    return BudgetTextField(
      controller: controller.accountController,
      hintText: 'e.g. Groceries',
      validator: controller.textFieldValidator,
    );
  }

  /// Build budget amount field
  ///
  Widget _buildBudgetAmountField(AddBudgetController controller) {
    return BudgetTextField(
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputFormatterList: <FilteringTextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
      ],
      controller: controller.amountController,
      hintText: 'e.g. 1000',
      validator: controller.textFieldValidator,
    );
  }

  /// Build button
  ///
  Widget _buildButton(BuildContext context, AddBudgetController controller) {
    return BudgetButton(() async {
      FocusScope.of(context).unfocus();

      if (!controller.formKey.currentState!.validate()) {
        AppLogger.error('New budget form validation failed');
        return false;
      }

      try {
        final Account account = controller.getAccount();
        final bool saved = await controller.save(account);
        if (saved &&
            context.mounted &&
            ModalRoute.of(context)?.isCurrent == true) {
          controller.resetFields();
          Navigator.pop<AccountType>(context, account.type);
        }
      } catch (error) {
        AppLogger.error('Budget creation failed');
        showToast(error.toString());
      }
    }, 'Save');
  }
}
