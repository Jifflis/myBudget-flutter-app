import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mybudget/constant/general.dart';
import 'package:oktoast/oktoast.dart';

import '../../controller/home_controller.dart';
import '../../controller/transactions_controller.dart';
import '../../controller/view_transaction_controller.dart';
import '../../enum/transaction_type.dart';
import '../../model/transaction.dart';
import '../../repository/acount_repository.dart';
import '../../repository/transaction_repository.dart';
import '../../routes.dart';
import '../dialog/confirmation_dialog.dart';
import '../dialog/success_dialog.dart';
import '../widget/budget_button.dart';
import '../widget/budget_date_selector_button.dart';
import '../widget/budget_field_label.dart';
import '../widget/budget_text_button.dart';
import '../widget/budget_text_field.dart';
import '../widget/radio_label.dart';
import 'template_screen.dart';

class ViewTransactionScreen extends TemplateScreen {
  ViewTransactionScreen({required this.transaction});

  final Transaction transaction;

  late final ViewTransactionController _controller = ViewTransactionController(
    transactionRepository: TransactionRepository(),
    accountRepository: AccountRepository(),
  )..getParams(transaction);

  @override
  Widget getLeading(BuildContext context) => const BackButton();

  @override
  Widget get title => const Text('View Transaction');

  @override
  Widget buildBody(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: SingleChildScrollView(
        child: GetBuilder<ViewTransactionController>(
          global: false,
          autoRemove: false,
          init: _controller,
          dispose: (_) => _controller.onDelete(),
          builder: (ViewTransactionController controller) =>
              _buildForm(controller, context),
        ),
      ),
    );
  }

  /// Build form
  ///
  Widget _buildForm(
      ViewTransactionController controller, BuildContext context) {
    return Form(
      key: controller.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: 28),
          _buildMenuButton(controller, context),
          if (controller.transaction.isBillPayment)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                  'To correct this payment, delete it and record it again in Bills.'),
            ),
          const SizedBox(height: 24),
          const BudgetFieldLabel(label: 'Transaction Type', fontSize: 18),
          _buildSwitcherMenu(controller),
          const SizedBox(height: 12),
          const BudgetFieldLabel(label: 'Account name'),
          const SizedBox(height: 12),
          _buildAccountNameField(controller),
          const SizedBox(height: 24),
          const BudgetFieldLabel(label: 'Transaction Date'),
          const SizedBox(height: 12),
          _buildDateField(controller),
          const SizedBox(height: 12),
          const BudgetFieldLabel(label: 'Transaction amount'),
          const SizedBox(height: 12),
          _buildAmountField(controller),
          const SizedBox(height: 12),
          const BudgetFieldLabel(label: 'Remarks'),
          const SizedBox(height: 12),
          _buildRemarkField(controller),
          const SizedBox(height: 24),
          _buildButton(controller, context),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  /// Build transaction type section
  ///
  Widget _buildSwitcherMenu(ViewTransactionController controller) => Wrap(
        spacing: 12,
        children: <Widget>[
          for (final TransactionType type in TransactionType.values)
            RadioLabel<TransactionType>(
              label: type == TransactionType.expense ? 'Expense' : 'Income',
              alignTop: 2,
              value: type,
              groupValue: controller.transactionType,
              onChange: (TransactionType value) =>
                  controller.transactionType = value,
            ),
        ],
      );

  /// Build button
  ///
  Widget _buildButton(
      ViewTransactionController controller, BuildContext context) {
    return BudgetButton(
        controller.isEnabled
            ? () async {
                if (!controller.formKey.currentState!.validate()) {
                  return false;
                }

                if (controller.remarksController.text == SYSTEM_GEN) {
                  showToast('Invalid remarks!');
                  return false;
                }

                final bool updated;
                try {
                  updated = await controller.updateTransaction();
                } on MissingCycleBudget catch (error) {
                  showToast(error.toString());
                  return false;
                } catch (_) {
                  showToast('Could not update the transaction. Try again.');
                  return false;
                }
                if (updated && context.mounted) {
                  const String message = 'Transaction has been updated!';
                  showSuccessDialog(
                      context: context,
                      close: () {
                        Navigator.pop(context);
                        if (context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                      message: message);
                  controller.resetFields();
                }
              }
            : () {},
        'Update');
  }

  /// Build remark field
  BudgetTextField _buildRemarkField(ViewTransactionController controller) {
    return BudgetTextField(
      isEnabled: controller.isEnabled,
      hintText: 'e.g. Electric bill payment',
      controller: controller.remarksController,
      validator: controller.textFieldValidator,
    );
  }

  /// Build amount field
  ///
  BudgetTextField _buildAmountField(ViewTransactionController controller) {
    return BudgetTextField(
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputFormatterList: <FilteringTextInputFormatter>[
        if (controller.isEnabled)
          FilteringTextInputFormatter.allow(
            RegExp(r'^\d+\.?\d{0,2}'),
          ),
      ],
      isEnabled: controller.isEnabled,
      hintText: 'e.g. 500',
      controller: controller.formattedAmount(),
      validator: controller.textFieldValidator,
    );
  }

  /// Build account field
  ///
  BudgetTextField _buildAccountNameField(ViewTransactionController controller) {
    return BudgetTextField(
        isEnabled: false,
        hintText: 'Enter account name',
        controller: controller.titleController);
  }

  /// Build menu button
  ///
  Widget _buildMenuButton(
      ViewTransactionController controller, BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        children: <Widget>[
          if (!controller.transaction.isBillPayment)
            BudgetTextButton(
                label: controller.isEnabled ? 'Cancel' : 'Edit',
                onPressed: () => controller.isEnabled = !controller.isEnabled),
          if (!controller.isEnabled)
            BudgetTextButton(
              label: 'Duplicate',
              onPressed: () async {
                await Navigator.of(context).pushNamed(
                  Routes.SCREEN_ADD_TRANSACTION,
                  arguments: controller.transaction,
                );
                if (!context.mounted) return;
                final Transaction? original = await TransactionRepository()
                    .getTransaction(controller.transaction.transactionID);
                if (!context.mounted) return;
                if (original != null) {
                  controller.getParams(original);
                  controller.update();
                }
                if (Get.isRegistered<TransactionsController>()) {
                  await Get.find<TransactionsController>().getTransactionList();
                }
                if (Get.isRegistered<HomeController>()) {
                  await Get.find<HomeController>()
                      .updateCurrentMonthlyBudgetList();
                }
              },
            ),
          BudgetTextButton(
              label: 'Delete',
              onPressed: () {
                final String message = controller.transaction.isBillPayment
                    ? 'Delete this payment? The bill installment will be reopened.'
                    : 'Are you sure you want to delete?';
                showConfirmationDialog(
                    context: context,
                    message: message,
                    yes: () async {
                      await controller.deleteTransaction();
                      if (!context.mounted) return;
                      controller.resetFields();
                      Navigator.pop(context);
                      Navigator.pop(context);
                    },
                    cancel: () => Navigator.pop(context));
              }),
        ],
      ),
    );
  }

  /// Build date field
  ///
  Container _buildDateField(ViewTransactionController controller) {
    return Container(
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(left: 10, right: 10),
      height: 50,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.all(Radius.circular(15)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Colors.grey,
            blurRadius: 3,
            offset: Offset(0, 3),
          )
        ],
        border: Border.all(
            color: controller.isEnabled ?? true ? Colors.purple : Colors.grey),
      ),
      child: BudgetDateSelectorButton(
          firstDate: DateTime(DateTime.now().year, DateTime.now().month, 1),
          text:
              '${controller.selectedDate.month.toString().padLeft(2, "0")}/${controller.selectedDate.day.toString().padLeft(2, "0")}/${controller.selectedDate.year}',
          enabled: controller.isEnabled,
          selectedDate: controller.selectedDate,
          dateCallBack: (DateTime dateTime) {
            controller.selectedDate = dateTime;
          }),
    );
  }
}
