import 'package:flutter/material.dart';
import 'package:get/get_state_manager/get_state_manager.dart';
import 'package:get/instance_manager.dart';
import 'package:intl/intl.dart';
import 'package:mybudget/enum/transaction_type.dart';
import 'package:mybudget/util/app_logger.dart';

import '../../controller/home_controller.dart';
import '../../controller/transactions_controller.dart';
import '../../enum/status.dart';
import '../../enum/transaction_view_type.dart';
import '../../model/budget_cycle.dart';
import '../../model/transaction.dart';
import '../../repository/transaction_repository.dart';
import '../../routes.dart';
import '../../util/number_util.dart';
import '../dialog/transaction_csv_dialog.dart';
import '../widget/app_bar_search_field.dart';
import '../widget/summary_totals.dart';
import '../widget/transaction_label_filter.dart';
import 'template_screen.dart';

class TransactionsScreen extends TemplateScreen {
  @override
  double get maxContentWidth => 960;

  @override
  Widget build(BuildContext context) {
    Get.lazyPut(() => TransactionsController(
          transactionRepository: TransactionRepository(),
        ));
    return GetBuilder<TransactionsController>(
      builder: (_) => super.build(context),
    );
  }

  @override
  Widget get title {
    final TransactionsController controller = Get.find();
    return controller.isSearching
        ? AppBarSearchField(
            label: 'Search transactions',
            onChanged: controller.search,
          )
        : const Text('Transactions');
  }

  @override
  Widget? get leading =>
      Get.find<TransactionsController>().isSearching ? null : super.leading;

  @override
  List<Widget> getAppBarActions(BuildContext context) {
    final TransactionsController controller = Get.find();
    if (controller.isSearching) {
      return <Widget>[
        IconButton(
          tooltip: 'Close transaction search',
          onPressed: controller.closeSearch,
          icon: const Icon(Icons.close),
        ),
      ];
    }
    return <Widget>[
      IconButton(
        tooltip: 'Search transactions',
        onPressed: controller.openSearch,
        icon: const Icon(Icons.search),
      ),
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
      IconButton(
        tooltip: 'Export CSV',
        icon: const Icon(Icons.download_outlined),
        onPressed: () => _exportCsv(context, controller),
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
  }

  @override
  Widget buildBody(BuildContext context) {
    final TransactionsController controller = Get.find();
    return _buildItems(controller, _buildHeader(context, controller));
  }

  Future<void> _exportCsv(
      BuildContext context, TransactionsController controller) async {
    final (:start, :endExclusive) = controller.selectedPeriod;
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final DateTime periodEnd = dayBefore(endExclusive);
    final DateTime end = periodEnd.isAfter(today) ? today : periodEnd;
    final DateTime earliest = DateTime(1900);
    final DateTime rangeStart = start.isBefore(earliest) ? earliest : start;
    final bool? saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TransactionCsvDialog(
        repository: controller.transactionRepository,
        initialRange: DateTimeRange<DateTime>(start: rangeStart, end: end),
        currency:
            controller.settingsProvider.settings.currency?.currencyID ?? '',
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('CSV saved.')),
      );
    }
  }

  Widget _buildHeader(
    BuildContext context,
    TransactionsController controller,
  ) {
    AppLogger.info('Open transaction CSV export');
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (controller.status == Status.COMPLETED)
            Card(
              elevation: 0,
              color: colors.surfaceContainerLow,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: SummaryTotals(
                  currency: controller.getCurrency(),
                  totals: <(String, double)>[
                    (
                      controller.hasFilter ? 'Matching income' : 'Income',
                      controller.totalIncome,
                    ),
                    (
                      controller.hasFilter ? 'Matching expenses' : 'Expenses',
                      controller.totalExpense,
                    ),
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
              TransactionLabelFilter(
                options: controller.labelOptions,
                selected: controller.labelFilter,
                onChanged: controller.setLabelFilter,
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
        ],
      ),
    );
  }

  Widget _buildItems(TransactionsController controller, Widget header) {
    final List<Transaction> transactions = controller.filteredTransaction;
    final Status status = controller.status;
    final bool showTransactions =
        status == Status.COMPLETED && transactions.isNotEmpty;
    return ListView.builder(
      itemCount: showTransactions ? transactions.length + 1 : 2,
      itemBuilder: (BuildContext context, int position) {
        if (position == 0) {
          return header;
        }
        if (showTransactions) {
          return TransactionItem(
            transaction: transactions[position - 1],
            currency: controller.getCurrency(),
          );
        }
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: switch (status) {
              Status.LOADING => const CircularProgressIndicator(),
              Status.ERROR => TextButton(
                  onPressed: controller.getTransactionList,
                  child: const Text('Could not load transactions. Retry'),
                ),
              Status.COMPLETED => Text(
                  controller.hasFilter
                      ? 'No matching transactions.'
                      : 'No transactions in this period.',
                ),
            },
          ),
        );
      },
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
                    controller.getTransactionList();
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
