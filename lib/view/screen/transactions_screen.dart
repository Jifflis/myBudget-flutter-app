import 'package:flutter/material.dart';
import 'package:get/get_state_manager/get_state_manager.dart';
import 'package:get/instance_manager.dart';
import 'package:intl/intl.dart';
import 'package:mybudget/enum/transaction_type.dart';

import '../../controller/home_controller.dart';
import '../../controller/transactions_controller.dart';
import '../../enum/status.dart';
import '../../enum/transaction_view_type.dart';
import '../../model/transaction.dart';
import '../../repository/transaction_repository.dart';
import '../../routes.dart';
import '../../util/number_util.dart';
import '../widget/summary_totals.dart';
import 'template_screen.dart';

class TransactionsScreen extends TemplateScreen {
  @override
  double get maxContentWidth => 960;

  @override
  Widget get title => const Text('Transactions');

  @override
  List<Widget> getAppBarActions(BuildContext context) => <Widget>[
        IconButton(
          tooltip: 'Reports',
          icon: const Icon(Icons.bar_chart),
          onPressed: () async {
            await Navigator.of(context).pushNamed(
              Routes.SCREEN_MONTHLY_SPENDING_REPORT,
            );
            if (Get.isRegistered<TransactionsController>()) {
              await Get.find<TransactionsController>().getTransactionList();
            }
            if (Get.isRegistered<HomeController>()) {
              await Get.find<HomeController>().updateCurrentMonthlyBudgetList();
            }
          },
        ),
        buildAddAction(
          context,
          label: 'Add transaction',
          onPressed: () {
            Routes.pushNamed(Routes.SCREEN_ADD_TRANSACTION,
                    navigator: Routes.transactionNavigator)
                ?.then((_) {
              final TransactionsController controller = Get.find();
              controller.getTransactionList();

              if (Get.isRegistered<HomeController>()) {
                final HomeController homeController = Get.find();
                homeController.updateCurrentMonthlyBudgetList();
              }
            });
          },
        ),
      ];

  /// Build body
  ///
  @override
  Widget buildBody(BuildContext context) {
    final TransactionsController controller = Get.put(
      TransactionsController(
        transactionRepository: TransactionRepository(),
      ),
    );
    controller.getTransactionList();

    return GetBuilder<TransactionsController>(
      builder: (_) => _buildItems(controller, <Widget>[
        _buildHeader(context, controller),
      ]),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    TransactionsController controller,
  ) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Card(
            elevation: 0,
            color: colors.surfaceContainerLow,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colors.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: SummaryTotals(
                currency: controller.getCurrency(),
                totals: <(String, double)>[
                  ('Income', controller.totalIncome),
                  ('Expenses', controller.totalExpense),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ChoiceChip(
                label: const Text('Day'),
                selected:
                    controller.transactionViewType == TransactionViewType.day,
                onSelected: (_) =>
                    controller.transactionViewType = TransactionViewType.day,
              ),
              ChoiceChip(
                label: const Text('Budget cycle'),
                selected:
                    controller.transactionViewType == TransactionViewType.month,
                onSelected: (_) =>
                    controller.transactionViewType = TransactionViewType.month,
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text(controller.getTitle()),
                onPressed: () async {
                  final DateTime? date = await showDatePicker(
                    context: context,
                    initialDate: controller.selectedDate,
                    firstDate: DateTime(1900),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) controller.selectedDate = date;
                },
              ),
              if (!controller.isCurrentDay)
                TextButton(
                  onPressed: controller.viewTodayTransaction,
                  child: const Text('Today'),
                ),
              IconButton(
                tooltip: 'Previous period',
                onPressed: controller.previous,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Next period',
                onPressed: controller.isCurrentDate ? null : controller.next,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            onChanged: controller.search,
            decoration: const InputDecoration(
              hintText: 'Search transactions',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ],
      ),
    );
  }

  /// Details section
  ///
  ///
  Widget _buildItems(
    TransactionsController controller,
    List<Widget> header,
  ) {
    final bool isEmpty = controller.filteredTransaction.isEmpty;
    return Stack(
      children: <Widget>[
        ListView.builder(
          itemCount: header.length +
              (isEmpty ? 1 : controller.filteredTransaction.length),
          itemBuilder: (BuildContext context, int position) {
            if (position < header.length) {
              return header[position];
            }
            if (isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('No data...')),
              );
            }
            final int index = position - header.length;
            return TransactionItem(
              transaction: controller.filteredTransaction[index],
              currency: controller.getCurrency(),
            );
          },
        ),
        if (controller.status == Status.LOADING)
          const Center(child: CircularProgressIndicator()),
      ],
    );
  }
}

/// Transaction Item
///
///
class TransactionItem extends StatelessWidget {
  const TransactionItem({
    super.key,
    required this.transaction,
    required this.currency,
    this.onTap,
  });

  final Transaction transaction;
  final String currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool expense =
        transaction.transactionType == TransactionType.expense.valueString;
    final DateTime? date = transaction.date;
    final String? remarks = transaction.remarks?.trim();
    final String label = expense ? 'Expense' : 'Income';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: <Widget>[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor:
                  expense ? colors.errorContainer : colors.secondaryContainer,
              foregroundColor: expense
                  ? colors.onErrorContainer
                  : colors.onSecondaryContainer,
              child: Icon(expense ? Icons.north_east : Icons.south_west),
            ),
            title: Text(transaction.account?.title ?? label),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (remarks != null && remarks.isNotEmpty) Text(remarks),
                if (date != null) Text(DateFormat('MMM d, HH:mm').format(date)),
                Text(
                  '${expense ? '−' : '+'}$currency ${amountFormatter(transaction.amount.abs())}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: expense ? colors.error : colors.primary,
                  ),
                ),
              ],
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: onTap ??
                () {
                  Routes.pushNamed(
                    Routes.SCREEN_VIEW_TRANSACTION,
                    navigator: Routes.transactionNavigator,
                    arguments: transaction,
                  )?.then((_) {
                    final TransactionsController controller = Get.find();
                    controller.updateItem(transaction);
                    if (Get.isRegistered<HomeController>()) {
                      final HomeController homeController = Get.find();
                      homeController.updateCurrentMonthlyBudgetList();
                    }
                  });
                },
          ),
          const Divider(height: 1),
        ],
      ),
    );
  }
}
