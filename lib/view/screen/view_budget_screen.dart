import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get_state_manager/get_state_manager.dart';
import 'package:get/instance_manager.dart';
import 'package:mybudget/util/app_logger.dart';
import 'package:mybudget/view/dialog/budget_dialog.dart';
import 'package:mybudget/view/dialog/confirmation_dialog.dart';
import 'package:mybudget/view/dialog/success_dialog.dart';

import '../../controller/view_budget_controller.dart';
import '../../model/account.dart';
import '../../model/budget_cycle.dart';
import '../../repository/recurring_bill_repository.dart';
import '../../routes.dart';
import '../widget/account_type_field.dart';
import '../widget/budget_alert_fields.dart';
import '../widget/budget_alert_indicator.dart';
import '../widget/budget_button.dart';
import '../widget/budget_field_label.dart';
import '../widget/budget_text_button.dart';
import '../widget/budget_text_field.dart';
import 'template_screen.dart';

class ViewBudgetScreen extends TemplateScreen {
  ViewBudgetScreen(
    this.controller, {
    this.returnToListOnCancel = false,
  });

  final ViewBudgetController controller;
  final bool returnToListOnCancel;

  @override
  Widget getLeading(BuildContext context) => IconButton(
      tooltip: 'Back',
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () {
        final ViewBudgetController controller = Get.find();
        controller.resetPage();
        Navigator.pop(context);
      });

  @override
  Widget get title => const Text('Budget Account');

  /// Build body
  ///
  @override
  Widget buildBody(BuildContext context) {
    return _buildContent(controller, context);
  }

  /// Build content
  ///
  Widget _buildContent(ViewBudgetController controller, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: SingleChildScrollView(
        child: GetBuilder<ViewBudgetController>(
          init: controller,
          builder: (_) {
            return _buildForm(controller, context);
          },
        ),
      ),
    );
  }

  /// Build form
  ///
  Widget _buildForm(ViewBudgetController controller, BuildContext context) {
    return Form(
      key: controller.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: 28),
          _buildMenuButton(controller, context),
          const SizedBox(height: 24),
          const BudgetFieldLabel(label: 'Account name'),
          const SizedBox(height: 12),
          _buildAccountField(controller),
          const SizedBox(height: 24),
          AccountTypeField(
            value: controller.accountType,
            onChanged: controller.isEnabled ? controller.setAccountType : null,
          ),
          const SizedBox(height: 24),
          const BudgetFieldLabel(label: 'Budget amount'),
          const SizedBox(height: 12),
          _buildAmountField(controller),
          BudgetAlertIndicator(account: controller.account),
          const SizedBox(height: 12),
          if (controller.isEnabled)
            BudgetAlertFields(
              enabled: controller.alertsEnabled,
              onChanged: controller.setAlertsEnabled,
              percentController: controller.alertPercentController,
            )
          else if (controller.account.budgetAlertPercent != null)
            Text(
                'Spending alerts at ${controller.account.budgetAlertPercent}%'),
          const SizedBox(height: 24),
          if (controller.account.autoDeduct &&
              controller.accountType == AccountType.regular) ...<Widget>[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto-deduction'),
              subtitle: const Text(
                'Turn off future automatic expenses. Recorded expenses stay in your history.',
              ),
              value: controller.isAutoDeduct,
              onChanged: controller.isEnabled
                  ? (bool value) => controller.isAutoDeduct = value
                  : null,
            ),
            const SizedBox(height: 24),
          ],
          _buildButton(controller, context),
        ],
      ),
    );
  }

  /// Build button
  ///
  Widget _buildButton(ViewBudgetController controller, BuildContext context) {
    return BudgetButton(
        controller.isEnabled
            ? () async {
                if (controller.isAutoDeduct) {
                  showBudgetDialog(
                      context: context,
                      title: 'Confirmation Dialog',
                      description:
                          'Are you sure you want to update with auto-deduction? This will update the automatic expense and keep your existing transactions.',
                      showButton1: true,
                      showButton2: true,
                      button1Title: 'Cancel',
                      button2Title: 'Yes',
                      onButton1Press: () => Navigator.pop(context),
                      onButton2Press: () async {
                        Navigator.pop(context);
                        await update(context, controller);
                      });
                } else {
                  await update(context, controller);
                }
              }
            : null,
        'Update');
  }

  /// Build amount field
  ///
  BudgetTextField _buildAmountField(ViewBudgetController controller) {
    return BudgetTextField(
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputFormatterList: <FilteringTextInputFormatter>[
          if (controller.isEnabled)
            FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
        ],
        isEnabled: controller.isEnabled,
        hintText: 'e.g. 1000',
        validator: controller.textFieldValidator,
        controller: controller.formattedBudgetAmount());
  }

  /// Build account field
  ///
  BudgetTextField _buildAccountField(ViewBudgetController controller) {
    return BudgetTextField(
        isEnabled: controller.isEnabled,
        hintText: 'e.g Electric bill',
        validator: controller.textFieldValidator,
        controller: controller.accountNameController);
  }

  /// Build menu button
  ///
  Widget _buildMenuButton(
      ViewBudgetController controller, BuildContext context) {
    return controller.account.summaryId != budgetCycles.at(DateTime.now()).id
        ? Container()
        : Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              BudgetTextButton(
                  label: controller.isEnabled ? 'Cancel' : 'Edit',
                  onPressed: () {
                    FocusScope.of(context).unfocus();
                    if (returnToListOnCancel && controller.isEnabled) {
                      Navigator.of(context).pop();
                      return;
                    }
                    controller.edit();
                  }),
              const SizedBox(width: 20),
              BudgetTextButton(
                  label: 'Delete',
                  onPressed: () {
                    const String message = 'Are you sure you want to delete?';
                    showConfirmationDialog(
                      context: context,
                      message: message,
                      yes: () {
                        controller.deleteAccount();
                        controller.resetPage();
                        Navigator.pop(context);
                        Navigator.pop(context);
                      },
                      cancel: () => Navigator.pop(context),
                    );
                  }),
            ],
          );
  }

  /// A function for updating record
  ///
  Future<void> update(
      BuildContext context, ViewBudgetController controller) async {
    final bool updated;
    try {
      updated = await controller.updateAccount();
    } on RecurringBillException catch (error) {
      AppLogger.error('Budget update rejected');
      if (context.mounted) {
        showBudgetDialog(
          context: context,
          title: 'Auto-deduction unavailable',
          description: error.message,
          button1Title: 'OK',
          showButton2: false,
          onButton1Press: () => Navigator.pop(context),
        );
      }
      return;
    }
    if (updated && context.mounted) {
      const String message = 'Account has been updated!';
      showSuccessDialog(
          context: context,
          close: () {
            Navigator.pop(context);
            Routes.pop(navigator: Routes.homeNavigator);
          },
          message: message);
    }
  }
}
