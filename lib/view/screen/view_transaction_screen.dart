import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:mybudget/constant/general.dart';
import 'package:mybudget/util/app_logger.dart';
import 'package:oktoast/oktoast.dart';

import '../../controller/home_controller.dart';
import '../../controller/transactions_controller.dart';
import '../../controller/view_transaction_controller.dart';
import '../../enum/transaction_type.dart';
import '../../model/budget_cycle.dart';
import '../../model/transaction.dart';
import '../../provider/settings_provider.dart';
import '../../repository/acount_repository.dart';
import '../../repository/transaction_repository.dart';
import '../../routes.dart';
import '../../util/number_util.dart';
import '../dialog/confirmation_dialog.dart';
import '../dialog/success_dialog.dart';
import '../widget/transaction_csv_button.dart';
import '../widget/transaction_entry_fields.dart';
import '../widget/transaction_label_fields.dart';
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
  List<Widget> getAppBarActions(BuildContext context) => <Widget>[
        TransactionCsvButton(
          loadEntries: () => <Transaction>[_controller.transaction],
          currency:
              Get.find<SettingsProvider>().settings.currency?.currencyID ?? '',
          fileName: 'my-budget-transaction-'
              '${budgetDateKey(transaction.date ?? transaction.updatedAT!)}.csv',
        ),
      ];

  @override
  Widget buildBody(BuildContext context) {
    return GetBuilder<ViewTransactionController>(
      global: false,
      autoRemove: false,
      init: _controller,
      dispose: (_) => _controller.onDelete(),
      builder: (ViewTransactionController controller) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool editing = controller.isEnabled;
            final bool pinUpdate = editing && constraints.maxHeight >= 300;
            final double inset = constraints.maxWidth >= 480 ? 24 : 16;
            final String? currency =
                controller.settingsProvider.settings.currency?.name;
            final Widget updateButton = SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _save(context, controller),
                child: const Text('Update'),
              ),
            );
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
                          if (editing) ...<Widget>[
                            TransactionTypeSelector(
                              type: controller.transactionType,
                              onChanged: (TransactionType type) =>
                                  controller.transactionType = type,
                            ),
                            const SizedBox(height: 16),
                            TransactionAmountField(
                              type: controller.transactionType,
                              currency: currency,
                              controller: controller.amountController,
                              validator: _validateAmount,
                            ),
                          ] else
                            _buildSummary(context, controller, currency),
                          const SizedBox(height: 16),
                          _buildDetails(context, controller),
                          const SizedBox(height: 16),
                          if (editing)
                            TextFormField(
                              controller: controller.remarksController,
                              decoration: const InputDecoration(
                                labelText: 'Remarks (optional)',
                                prefixIcon: Icon(Icons.notes_outlined),
                              ),
                            )
                          else
                            _detail(
                              context,
                              label: 'Remarks',
                              value: controller.remarksController.text
                                      .trim()
                                      .isEmpty
                                  ? 'No remarks'
                                  : controller.remarksController.text,
                              icon: Icons.notes_outlined,
                            ),
                          if (editing) ...<Widget>[
                            const SizedBox(height: 16),
                            TransactionLabelFields(
                              category: controller.categoryController,
                              tags: controller.tagsController,
                            ),
                          ] else ...<Widget>[
                            const SizedBox(height: 16),
                            _detail(
                              context,
                              label: 'Category',
                              value: controller.transaction.category ??
                                  'Uncategorized',
                              icon: Icons.category_outlined,
                            ),
                            if (controller
                                .transaction.tags.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 16),
                              _detail(
                                context,
                                label: 'Tags',
                                value: controller.transaction.tags.join(', '),
                                icon: Icons.label_outline,
                              ),
                            ],
                          ],
                          if (controller.transaction.isBillPayment)
                            const Padding(
                              padding: EdgeInsets.only(top: 16),
                              child: Text(
                                'To correct this payment, delete it and record it again in Bills.',
                              ),
                            ),
                          const SizedBox(height: 20),
                          _buildActions(context, controller),
                          if (editing && !pinUpdate) ...<Widget>[
                            const SizedBox(height: 12),
                            updateButton,
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (pinUpdate) ...<Widget>[
                    Divider(
                        height: 1,
                        color: Theme.of(context).colorScheme.outlineVariant),
                    Padding(
                      padding: EdgeInsets.fromLTRB(inset, 12, inset, 12),
                      child: updateButton,
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSummary(
    BuildContext context,
    ViewTransactionController controller,
    String? currency,
  ) {
    final bool income = controller.transactionType == TransactionType.income;
    final String amount = amountFormatter(controller.transaction.amount);
    final String money =
        currency == null || currency.isEmpty ? amount : '$currency $amount';
    return TransactionAmountCard(
      type: controller.transactionType,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(income ? Icons.south_west : Icons.north_east, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(income ? 'Income' : 'Expense')),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${income ? '+' : '−'}$money',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _buildDetails(
      BuildContext context, ViewTransactionController controller) {
    final String date = DateFormat.yMMMd().format(controller.selectedDate);
    return TransactionAccountDateLayout(
      account: _detail(
        context,
        label: 'Budget account',
        value: controller.transaction.account?.title ?? 'Unavailable budget',
        icon: Icons.account_balance_wallet_outlined,
      ),
      date: controller.isEnabled
          ? Tooltip(
              message: 'Choose transaction date',
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  minimumSize: const Size.fromHeight(60),
                ),
                icon: const Icon(Icons.calendar_today_outlined, size: 20),
                label: Text(date),
                onPressed: () => _pickDate(context, controller),
              ),
            )
          : _detail(context,
              label: 'Date', value: date, icon: Icons.calendar_today_outlined),
    );
  }

  Widget _detail(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
  }) {
    final ThemeData theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(label, style: theme.textTheme.labelMedium),
                  const SizedBox(height: 4),
                  Text(value, style: theme.textTheme.bodyLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(
      BuildContext context, ViewTransactionController controller) {
    if (controller.isEnabled) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () {
            FocusScope.of(context).unfocus();
            controller.getParams(controller.transaction);
            controller.isEnabled = false;
          },
          child: const Text('Cancel'),
        ),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        if (!controller.transaction.isBillPayment)
          FilledButton.tonalIcon(
            onPressed: () => controller.isEnabled = true,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit'),
          ),
        FilledButton.tonalIcon(
          onPressed: () =>
              _openDraft(context, controller, controller.transaction.account),
          icon: const Icon(Icons.add),
          label: const Text('Add transaction'),
        ),
        OutlinedButton.icon(
          onPressed: () =>
              _openDraft(context, controller, controller.transaction),
          icon: const Icon(Icons.copy_outlined),
          label: const Text('Duplicate'),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error),
          onPressed: () => _confirmDelete(context, controller),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Delete'),
        ),
      ],
    );
  }

  Future<void> _pickDate(
      BuildContext context, ViewTransactionController controller) async {
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final DateTime cycleStart = budgetCycles.at(today).start;
    final DateTime calendarStart = DateTime(today.year, today.month);
    final DateTime activeStart =
        cycleStart.isBefore(calendarStart) ? cycleStart : calendarStart;
    final DateTime recorded =
        DateUtils.dateOnly(controller.transaction.date ?? today);
    final DateTime first =
        recorded.isBefore(activeStart) ? recorded : activeStart;
    final DateTime initial = DateUtils.dateOnly(controller.selectedDate);
    final DateTime? selected = await showDatePicker(
      context: context,
      helpText: 'Transaction date',
      initialDate: initial,
      firstDate: first,
      lastDate: recorded.isAfter(today) ? recorded : today,
    );
    if (context.mounted && selected != null) {
      controller.selectedDate = selected;
    }
  }

  String? _validateAmount(String? value) {
    final double? amount = double.tryParse(value ?? '');
    return amount == null || !amount.isFinite || amount <= 0
        ? 'Enter an amount greater than zero.'
        : null;
  }

  Future<void> _save(
      BuildContext context, ViewTransactionController controller) async {
    if (!(controller.formKey.currentState?.validate() ?? false)) {
      AppLogger.error('Transaction edit form validation failed');
      return;
    }
    if (controller.remarksController.text == SYSTEM_GEN) {
      showToast('Invalid remarks!');
      return;
    }
    FocusScope.of(context).unfocus();
    final bool updated;
    try {
      updated = await controller.updateTransaction();
    } on MissingCycleBudget catch (error) {
      AppLogger.error('Transaction update requires a cycle budget');
      showToast(error.toString());
      return;
    } catch (_) {
      AppLogger.error('Transaction update failed');
      showToast('Could not update the transaction. Try again.');
      return;
    }
    if (updated && context.mounted) {
      showSuccessDialog(
        context: context,
        close: () {
          final NavigatorState navigator = Navigator.of(context);
          navigator.pop();
          navigator.pop();
        },
        message: 'Transaction has been updated!',
      );
      controller.resetFields();
    }
  }

  Future<void> _openDraft(
    BuildContext context,
    ViewTransactionController controller,
    Object? draft,
  ) async {
    AppLogger.info('Open transaction draft');
    await Navigator.of(context).pushNamed(
      Routes.SCREEN_ADD_TRANSACTION,
      arguments: draft,
    );
    if (!context.mounted) {
      return;
    }
    final Transaction? original = await TransactionRepository()
        .getTransaction(controller.transaction.transactionID);
    if (!context.mounted) {
      return;
    }
    if (original != null) {
      controller.getParams(original);
      controller.update();
    }
    if (Get.isRegistered<TransactionsController>()) {
      await Get.find<TransactionsController>().getTransactionList();
    }
    if (Get.isRegistered<HomeController>()) {
      await Get.find<HomeController>().updateCurrentMonthlyBudgetList();
    }
  }

  void _confirmDelete(
      BuildContext context, ViewTransactionController controller) {
    final String message = controller.transaction.isBillPayment
        ? 'Delete this payment? The bill installment will be reopened.'
        : 'Are you sure you want to delete?';
    showConfirmationDialog(
      context: context,
      message: message,
      yes: () async {
        await controller.deleteTransaction();
        if (!context.mounted) {
          return;
        }
        final NavigatorState navigator = Navigator.of(context);
        navigator.pop();
        navigator.pop();
      },
      cancel: () => Navigator.pop(context),
    );
  }
}
