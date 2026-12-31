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
import '../../model/account.dart';
import '../../model/budget_cycle.dart';
import '../../model/transaction.dart';
import '../../model/transaction_labels.dart';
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
      PopupMenuButton<_TransactionAction>(
        tooltip: 'More transaction actions',
        onSelected: (_TransactionAction action) {
          switch (action) {
            case _TransactionAction.reports:
              _openReports(context);
            case _TransactionAction.export:
              _exportCsv(context, controller);
          }
        },
        itemBuilder: (_) => const <PopupMenuEntry<_TransactionAction>>[
          PopupMenuItem<_TransactionAction>(
            value: _TransactionAction.reports,
            child: Text('Reports'),
          ),
          PopupMenuItem<_TransactionAction>(
            value: _TransactionAction.export,
            child: Text('Export CSV'),
          ),
        ],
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

  Future<void> _openReports(BuildContext context) async {
    await Navigator.of(context)
        .pushNamed(Routes.SCREEN_MONTHLY_SPENDING_REPORT);
    if (Get.isRegistered<TransactionsController>()) {
      await Get.find<TransactionsController>().getTransactionList();
    }
    if (Get.isRegistered<HomeController>()) {
      await Get.find<HomeController>().updateCurrentMonthlyBudgetList();
    }
  }

  Future<void> _exportCsv(
      BuildContext context, TransactionsController controller) async {
    AppLogger.info('Open transaction CSV export');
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
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconButton(
                tooltip: 'Previous period',
                onPressed: controller.previous,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: TextButton(
                  onPressed: () async {
                    final DateTime? date =
                        await _pickDate(context, controller.selectedDate);
                    if (date != null) controller.selectedDate = date;
                  },
                  child:
                      Text(controller.getTitle(), textAlign: TextAlign.center),
                ),
              ),
              IconButton(
                tooltip: 'Next period',
                onPressed: controller.isCurrentDate ? null : controller.next,
                icon: const Icon(Icons.chevron_right),
              ),
              IconButton(
                tooltip: 'Filters',
                onPressed: () => _showFilters(context),
                icon: Badge(
                  isLabelVisible: controller.hasSheetFilters,
                  child: const Icon(Icons.tune),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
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
        ],
      ),
    );
  }

  Future<DateTime?> _pickDate(BuildContext context, DateTime selectedDate) =>
      showDatePicker(
        context: context,
        initialDate: selectedDate,
        firstDate: DateTime(1900),
        lastDate: DateTime.now(),
      );

  Future<void> _showFilters(BuildContext context) async {
    final TransactionsController controller = Get.find();
    TransactionViewType viewType = controller.transactionViewType;
    DateTime date = controller.selectedDate;
    TransactionLabel? label = controller.labelFilter;
    AccountType? accountType = controller.accountTypeFilter;
    final bool? apply = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (BuildContext sheetContext) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          final TextTheme textTheme = Theme.of(context).textTheme;
          final double sideInset =
              MediaQuery.sizeOf(context).width < 400 ? 16 : 24;
          final bool daily = viewType == TransactionViewType.day;
          final String periodLabel = daily
              ? DateFormat.yMMMd().format(date)
              : budgetCycles.at(date).label;
          return SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.fromLTRB(sideInset, 0, sideInset, 8),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Transaction filters',
                          style: textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        tooltip: 'Close filters',
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(sideInset, 8, sideInset, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text('Period', style: textTheme.titleSmall),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            for (final (type, title)
                                in const <(TransactionViewType, String)>[
                              (TransactionViewType.day, 'Day'),
                              (TransactionViewType.month, 'Budget cycle'),
                            ])
                              ChoiceChip(
                                label: Text(title),
                                selected: viewType == type,
                                onSelected: (bool selected) {
                                  if (selected) setState(() => viewType = type);
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            OutlinedButton.icon(
                              icon: const Icon(Icons.calendar_today_outlined,
                                  size: 16),
                              label: Text(periodLabel),
                              onPressed: () async {
                                final DateTime? selected =
                                    await _pickDate(context, date);
                                if (selected != null && context.mounted) {
                                  setState(() => date = selected);
                                }
                              },
                            ),
                            if (!daily ||
                                !DateUtils.isSameDay(date, DateTime.now()))
                              TextButton(
                                onPressed: () => setState(() {
                                  date = DateTime.now();
                                  viewType = TransactionViewType.day;
                                }),
                                child: const Text('Today'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Text('Account type', style: textTheme.titleSmall),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            for (final AccountType? type in <AccountType?>[
                              null,
                              ...AccountType.values,
                            ])
                              ChoiceChip(
                                label: Text(type?.label ?? 'All accounts'),
                                selected: accountType == type,
                                onSelected: (bool selected) {
                                  if (selected) {
                                    setState(() => accountType = type);
                                  }
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        TransactionLabelFilter(
                          options: controller.labelOptions,
                          selected: label,
                          outlined: true,
                          onChanged: (TransactionLabel? value) =>
                              setState(() => label = value),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: EdgeInsets.fromLTRB(sideInset, 16, sideInset, 16),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() {
                            viewType = TransactionsController.defaultViewType;
                            date = DateTime.now();
                            label = null;
                            accountType = null;
                          }),
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: () => Navigator.pop(sheetContext, true),
                          child: const Text('Apply filters'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (apply == true && !controller.isClosed) {
      controller.applyFilters(
        viewType: viewType,
        date: date,
        label: label,
        accountType: accountType,
      );
    }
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

enum _TransactionAction { reports, export }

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
