import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:mybudget/util/app_logger.dart';
import 'package:oktoast/oktoast.dart';

import '../../constant/general.dart';
import '../../controller/add_transaction_controller.dart';
import '../../enum/status.dart';
import '../../enum/transaction_type.dart';
import '../../model/account.dart';
import '../../model/budget_cycle.dart';
import '../../model/transaction.dart';
import '../../repository/acount_repository.dart';
import '../../repository/transaction_repository.dart';
import '../../routes.dart';
import '../widget/transaction_entry_fields.dart';
import '../widget/transaction_label_fields.dart';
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
              const Icon(Icons.account_balance_wallet_outlined, size: 36),
              const SizedBox(height: 16),
              const Text(
                'Add or reactivate a budget account before recording a transaction.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Center(
                child: FilledButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Add budget account'),
                  onPressed: () async {
                    await Navigator.of(context)
                        .pushNamed(Routes.SCREEN_ADD_BUDGET);
                    if (context.mounted) {
                      await controller
                          .getParams(preferredBudget ?? duplicate?.account);
                    }
                  },
                ),
              ),
            ],
          );
        }
        return _buildContent(controller, context);
      },
    );
  }

  Widget _buildContent(
    AddTransactionController controller,
    BuildContext context,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool pinSave = constraints.maxHeight >= 300;
        final double inset = constraints.maxWidth >= 480 ? 24 : 16;
        final Widget save = _buildSaveButton(controller, context);
        return Form(
          key: controller.formKey,
          child: Column(
            children: <Widget>[
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(inset, 20, inset, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      TransactionTypeSelector(
                        type: controller.transactionType,
                        onChanged: controller.saving
                            ? null
                            : (TransactionType type) =>
                                controller.transactionType = type,
                      ),
                      const SizedBox(height: 32),
                      TransactionAmountField(
                        currency:
                            controller.settingsProvider.settings.currency?.name,
                        controller: controller.amountController,
                        enabled: !controller.saving,
                        validator: controller.textFieldValidator,
                      ),
                      const SizedBox(height: 24),
                      _buildDetails(controller, context),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: controller.remarksController,
                        enabled: !controller.saving,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Remarks (optional)',
                          prefixIcon: Icon(Icons.notes_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ExpansionTile(
                        title: const Text('Category and tags'),
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: const EdgeInsets.only(bottom: 12),
                        initiallyExpanded: duplicate != null,
                        enabled: !controller.saving,
                        children: <Widget>[
                          TransactionLabelFields(
                            category: controller.categoryController,
                            tags: controller.tagsController,
                            enabled: !controller.saving,
                          ),
                        ],
                      ),
                      if (!pinSave) ...<Widget>[
                        const SizedBox(height: 24),
                        save,
                      ],
                    ],
                  ),
                ),
              ),
              if (pinSave) ...<Widget>[
                Divider(height: 1, color: colors.outlineVariant),
                Padding(
                  padding: EdgeInsets.fromLTRB(inset, 12, inset, 12),
                  child: save,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildSaveButton(
    AddTransactionController controller,
    BuildContext context,
  ) =>
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: controller.saving || controller.selectedAccount == null
              ? null
              : () => _save(controller, context),
          child: Text(controller.saving ? 'Saving…' : 'Save'),
        ),
      );

  Future<void> _save(
    AddTransactionController controller,
    BuildContext context,
  ) async {
    if (!(controller.formKey.currentState?.validate() ?? false)) {
      AppLogger.error('New transaction form validation failed');
      return;
    }
    if (controller.remarksController.text == SYSTEM_GEN) {
      AppLogger.error('Transaction remarks validation failed');
      showToast('Invalid remarks!');
      return;
    }
    FocusScope.of(context).unfocus();
    final bool saved;
    try {
      saved = await controller.save();
    } catch (error) {
      AppLogger.error('Transaction creation failed');
      if (context.mounted) {
        showToast(error is MissingCycleBudget || error is InactiveAccount
            ? error.toString()
            : 'Could not save the transaction. Try again.');
      }
      return;
    }
    if (saved && context.mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    }
  }

  Widget _buildDetails(
      AddTransactionController controller, BuildContext context) {
    final Widget budget = DropdownButtonFormField<Account>(
      key: ValueKey<String?>(controller.selectedAccount?.accountId),
      initialValue: controller.selectedAccount,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Budget account',
        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
      ),
      hint: const Text('Choose a budget account',
          overflow: TextOverflow.ellipsis),
      items: <DropdownMenuItem<Account>>[
        for (final Account account in controller.accountList)
          DropdownMenuItem<Account>(
            value: account,
            child: Text(account.title, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: controller.saving
          ? null
          : (Account? account) => controller.selectedAccount = account,
    );
    final Widget date = Tooltip(
      message: 'Choose transaction date',
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          minimumSize: const Size.fromHeight(56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: const Icon(Icons.calendar_today_outlined, size: 20),
        label: Text(DateFormat.yMMMd().format(controller.selectedDate)),
        onPressed:
            controller.saving ? null : () => _pickDate(context, controller),
      ),
    );
    return TransactionAccountDateLayout(account: budget, date: date);
  }

  Future<void> _pickDate(
      BuildContext context, AddTransactionController controller) async {
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final DateTime calendarStart = DateTime(today.year, today.month);
    final DateTime cycleStart = budgetCycles.at(today).start;
    final DateTime start =
        cycleStart.isBefore(calendarStart) ? cycleStart : calendarStart;
    final DateTime? selected = await showDatePicker(
      context: context,
      helpText: 'Transaction date',
      initialDate: controller.selectedDate,
      firstDate: start,
      lastDate: today,
    );
    if (context.mounted && selected != null) {
      controller.selectedDate = selected;
    }
  }
}
