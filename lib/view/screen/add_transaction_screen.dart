import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:oktoast/oktoast.dart';

import '../../constant/general.dart';
import '../../controller/add_transaction_controller.dart';
import '../../enum/status.dart';
import '../../enum/transaction_type.dart';
import '../../model/account.dart';
import '../../model/transaction.dart';
import '../../repository/acount_repository.dart';
import '../../repository/transaction_repository.dart';
import '../../routes.dart';
import '../dialog/add_transaction_success_dialog.dart';
import '../widget/add_transaction_dropdown.dart';
import '../widget/budget_button.dart';
import '../widget/budget_date_selector_button.dart';
import '../widget/budget_field_label.dart';
import '../widget/budget_text_field.dart';
import '../widget/radio_label.dart';
import 'template_screen.dart';

class AddTransactionScreen extends TemplateScreen {
  AddTransactionScreen({this.preferredBudget, this.duplicate});

  final Account? preferredBudget;
  final Transaction? duplicate;

  late final AddTransactionController _controller = AddTransactionController(
    transactionRepository: TransactionRepository(),
    accountRepository: AccountRepository(),
    preferredBudget: preferredBudget,
    duplicate: duplicate,
  );

  @override
  Widget getLeading(BuildContext context) => IconButton(
        tooltip: 'Back',
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.pop(context),
      );

  @override
  Widget get title =>
      Text(duplicate == null ? 'Add Transaction' : 'Duplicate Transaction');

  @override
  Widget buildBody(BuildContext context) {
    return GetBuilder<AddTransactionController>(
      global: false,
      autoRemove: false,
      init: _controller,
      dispose: (_) => _controller.onDelete(),
      builder: (AddTransactionController controller) {
        if (controller.status == Status.LOADING) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.status == Status.ERROR) {
          return Center(
            child: TextButton(
              onPressed: () =>
                  controller.getParams(preferredBudget ?? duplicate?.account),
              child: const Text('Could not load budget accounts. Try again'),
            ),
          );
        }
        if (controller.accountList.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(24),
            children: <Widget>[
              const Text(
                  'Add a budget account before recording a transaction.'),
              const SizedBox(height: 16),
              BudgetButton(() async {
                await Navigator.of(context).pushNamed(Routes.SCREEN_ADD_BUDGET);
                if (context.mounted) {
                  await controller
                      .getParams(preferredBudget ?? duplicate?.account);
                }
              }, 'Add budget account'),
            ],
          );
        }
        return _buildContent(controller, context);
      },
    );
  }

  /// Build Content
  ///
  Padding _buildContent(
      AddTransactionController controller, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: SingleChildScrollView(
        child: Form(
          key: controller.formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SizedBox(height: 32),
              _buildDatefield(controller),
              const SizedBox(height: 24),
              const BudgetFieldLabel(label: 'Transaction Type', fontSize: 18),
              _buildSwitcherMenu(controller),
              const SizedBox(height: 12),
              const BudgetFieldLabel(label: 'Budget Account'),
              const SizedBox(height: 12),
              _buildDropdown(controller),
              const SizedBox(height: 12),
              const BudgetFieldLabel(label: 'Amount'),
              const SizedBox(height: 12),
              _buildAmountField(controller),
              const SizedBox(height: 24),
              const BudgetFieldLabel(label: 'Add Remarks'),
              const SizedBox(height: 12),
              _buildRemarksField(controller),
              const SizedBox(height: 24),
              const SizedBox(height: 24),
              _buildButton(controller, context),
            ],
          ),
        ),
      ),
    );
  }

  /// Build remarks field
  ///
  BudgetTextField _buildRemarksField(AddTransactionController controller) {
    return BudgetTextField(
        controller: controller.remarksController,
        hintText: 'e.g. Electric bill payment');
  }

  /// Build transaction type section
  ///
  Widget _buildSwitcherMenu(AddTransactionController controller) => Wrap(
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

  /// Build Button
  ///
  BudgetButton _buildButton(
      AddTransactionController controller, BuildContext context) {
    if (controller.saving || controller.selectedAccount == null) {
      return const BudgetButton(null, 'Save');
    }
    return BudgetButton(() async {
      if (!(controller.formKey.currentState?.validate() ?? false)) {
        return;
      }
      if (controller.remarksController.text == SYSTEM_GEN) {
        showToast('Invalid remarks!');
        return;
      }
      final bool saved;
      try {
        saved = await controller.save();
      } catch (error) {
        if (context.mounted) {
          showToast(error is MissingCycleBudget
              ? error.toString()
              : 'Could not save the transaction. Try again.');
        }
        return;
      }
      if (!saved || !context.mounted) {
        return;
      }
      showAddTransactionSuccessDialog(
        context: context,
        close: () {
          Navigator.of(context, rootNavigator: true).pop();
          Navigator.pop(context);
        },
        addAnother: () => Navigator.of(context, rootNavigator: true).pop(),
        title: controller.selectedAccount!.title,
        amount: controller.amountController.text,
        remarks: controller.remarksController.text,
      );
      controller.resetFields();
    }, 'Save');
  }

  /// Build amount field
  ///
  BudgetTextField _buildAmountField(AddTransactionController controller) {
    return BudgetTextField(
      controller: controller.amountController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputFormatterList: <FilteringTextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
      ],
      hintText: 'e.g. 500',
      validator: controller.textFieldValidator,
    );
  }

  /// Build dropdown
  ///
  AddTransactionDropdown<Account> _buildDropdown(
      AddTransactionController controller) {
    return AddTransactionDropdown<Account>(
      list: controller.accountList,
      selected: controller.selectedAccount,
      onChange: (Account value) {
        controller.selectedAccount = value;
      },
    );
  }

  /// Build date field
  ///
  Row _buildDatefield(AddTransactionController controller) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        BudgetDateSelectorButton(
          enabled: true,
          firstDate: DateTime(DateTime.now().year, DateTime.now().month, 1),
          text:
              '${controller.selectedDate.month.toString().padLeft(2, "0")}/${controller.selectedDate.day.toString().padLeft(2, "0")}/${controller.selectedDate.year}',
          selectedDate: controller.selectedDate,
          dateCallBack: (DateTime dateTime) {
            controller.selectedDate = dateTime;
          },
          fontSize: 18,
        ),
      ],
    );
  }
}
