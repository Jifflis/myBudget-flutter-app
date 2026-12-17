import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mybudget/util/app_logger.dart';
import 'package:oktoast/oktoast.dart';

import '../../model/budget_cycle.dart';
import '../../controller/home_controller.dart';
import '../../controller/main_controller.dart';
import '../../enum/status.dart';
import '../../model/account.dart';
import '../../model/monthly_summary.dart';
import '../../model/bill_installment.dart';
import '../../notification/budget_alert_notification_service.dart';
import '../../repository/acount_repository.dart';
import '../../repository/recurring_bill_repository.dart';
import '../../repository/upcoming_bill_preferences.dart';
import '../../routes.dart';
import '../../util/number_util.dart';
import '../../view/screen/template_screen.dart';
import '../widget/app_bar_search_field.dart';
import '../widget/budget_alert_fields.dart';
import '../widget/budget_alert_indicator.dart';
import '../widget/summary_totals.dart';
import 'budget_transactions_screen.dart';

class HomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final HomeController controller = Get.put(HomeController());

    return Scaffold(
      body: GetBuilder<HomeController>(
        init: controller,
        builder: (_) {
          return controller.status == Status.LOADING
              ? Container()
              : PageViewer(controller: controller);
        },
      ),
    );
  }
}

/// PageViewer
///
///
class PageViewer extends StatefulWidget {
  const PageViewer({Key? key, required this.controller}) : super(key: key);

  final HomeController controller;

  @override
  State<PageViewer> createState() => _PageViewerState();
}

class _PageViewerState extends State<PageViewer> {
  int _page = 0;
  String? _query;

  @override
  Widget build(BuildContext context) {
    final HomeController controller = widget.controller;
    final List<MonthlySummary> cycles = controller.monthlyBudgetList;
    return PageView.builder(
      controller: controller.pageController,
      onPageChanged: (int page) => setState(() {
        _page = page;
        _query = null;
      }),
      reverse: true,
      itemCount: cycles.length,
      itemBuilder: (BuildContext context, int index) => HomePageTemplate(
        monthlyBudgetModel: cycles[index],
        index: index,
        hasPreviousCycle: index + 1 < cycles.length,
        pageController: controller.pageController,
        searchQuery: index == _page ? _query : null,
        onSearchChanged: (String? query) => setState(() {
          _page = index;
          _query = query;
        }),
      ),
    );
  }
}

/// Homepage Template
///
///
class HomePageTemplate extends TemplateScreen {
  HomePageTemplate({
    required this.monthlyBudgetModel,
    required this.index,
    required this.hasPreviousCycle,
    required this.pageController,
    required this.searchQuery,
    required this.onSearchChanged,
  });

  @override
  double get maxContentWidth => 960;

  final MonthlySummary monthlyBudgetModel;
  final int index;
  final bool hasPreviousCycle;
  final PageController pageController;
  final String? searchQuery;
  final ValueChanged<String?> onSearchChanged;

  @override
  Widget get title {
    if (searchQuery != null) {
      return AppBarSearchField(
        label: 'Search accounts',
        onChanged: onSearchChanged,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(_buildTitle(index, monthlyBudgetModel),
            maxLines: 1, overflow: TextOverflow.ellipsis),
        if (index == 0 ||
            budgetCycles
                .fromId(monthlyBudgetModel.monthlySummaryId)
                .isTransition)
          Text(budgetCycles.fromId(monthlyBudgetModel.monthlySummaryId).label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  @override
  Widget? get leading =>
      searchQuery == null && index == 0 ? super.leading : null;

  @override
  Widget buildBody(BuildContext context) {
    final HomeController controller = Get.find();
    final String currency = controller.getCurrency();
    return _buildItems(currency, <Widget>[
      if (hasPreviousCycle || index > 0)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: <Widget>[
              Expanded(
                child: TextButton.icon(
                  icon: const Icon(Icons.chevron_left),
                  label: const Text('Previous cycle'),
                  onPressed:
                      hasPreviousCycle ? () => _showCycle(index + 1) : null,
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.chevron_right),
                  label: const Text('Next cycle'),
                  onPressed: index > 0 ? () => _showCycle(index - 1) : null,
                ),
              ),
            ],
          ),
        ),
      _buildHeader(context, currency),
      if (index == 0) _buildBillShortcut(),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Text('Budget accounts',
            style: Theme.of(context).textTheme.titleMedium),
      ),
    ]);
  }

  @override
  List<Widget> getAppBarActions(BuildContext context) {
    if (searchQuery != null) {
      return <Widget>[
        IconButton(
          tooltip: 'Close account search',
          icon: const Icon(Icons.close),
          onPressed: () {
            AppLogger.info('Close budget search');
            onSearchChanged(null);
          },
        ),
      ];
    }
    return <Widget>[
      IconButton(
        tooltip: 'Search accounts',
        icon: const Icon(Icons.search),
        onPressed: () {
          AppLogger.info('Open budget search');
          onSearchChanged('');
        },
      ),
      if (index == 0)
        buildAddAction(
          context,
          label: 'Add budget',
          onPressed: _openAddBudget,
        )
      else
        IconButton(
          tooltip: 'Current cycle',
          icon: const Icon(Icons.calendar_today_outlined),
          onPressed: () => _showCycle(0),
        ),
    ];
  }

  void _openAddBudget() {
    AppLogger.info('Open new budget form');
    Routes.pushNamed(Routes.SCREEN_ADD_BUDGET, navigator: Routes.homeNavigator)
        ?.then((_) {
      final HomeController controller = Get.find();
      controller.updateCurrentMonthlyBudgetList();
    });
  }

  void _showCycle(int page) {
    AppLogger.info('Change displayed budget cycle');
    pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  /// get appbar title
  ///
  ///
  String _buildTitle(int index, MonthlySummary model) {
    if (index == 0) {
      return 'My Budget';
    }
    final BudgetPeriod period = budgetCycles.fromId(model.monthlySummaryId);
    return period.isTransition ? 'Transition period' : period.label;
  }

  ///  divider with drop down shadow
  ///
  ///
  Widget _buildHeader(BuildContext context, String currency) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final TextStyle? labelStyle =
        theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    final List<(String, double)> totals = <(String, double)>[
      ('Budget', monthlyBudgetModel.budget),
      ('Income', monthlyBudgetModel.income),
      ('Expenses', monthlyBudgetModel.expense),
    ];

    return Card(
      elevation: 0,
      color: colors.surfaceContainerLow,
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(19)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Balance', style: labelStyle),
                const SizedBox(height: 4),
                Text(
                  '$currency ${amountFormatter(monthlyBudgetModel.balance)}',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: monthlyBudgetModel.balance < 0
                        ? colors.error
                        : colors.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: SummaryTotals(currency: currency, totals: totals),
          ),
        ],
      ),
    );
  }

  Widget _buildBillShortcut() {
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    return FutureBuilder<({int days, List<BillInstallment> bills})>(
      future: AppLogger.load(
        'Upcoming bills could not be loaded',
        () async {
          final int days = await UpcomingBillPreferences().readDays();
          return (
            days: days,
            bills: await localRecurringBills().installments(
              through: today,
              upcomingThrough: UpcomingBillPreferences.endDate(today, days),
            ),
          );
        },
      ),
      builder: (BuildContext context,
          AsyncSnapshot<({int days, List<BillInstallment> bills})> snapshot) {
        final ({int days, List<BillInstallment> bills})? data = snapshot.data;
        if (data == null) {
          return const SizedBox.shrink();
        }
        final List<BillInstallment> bills = data.bills;
        final DateTime end = UpcomingBillPreferences.endDate(today, data.days);
        final int overdue = bills
            .where((BillInstallment item) =>
                item.isOpen && item.dueDate.isBefore(today))
            .length;
        final int dueSoon = bills
            .where((BillInstallment item) =>
                item.isOpen &&
                !item.dueDate.isBefore(today) &&
                !item.dueDate.isAfter(end))
            .length;
        if (overdue + dueSoon == 0) {
          return const SizedBox.shrink();
        }
        final String when = switch (data.days) {
          0 => 'today',
          1 => 'through tomorrow',
          _ => 'within ${data.days} days',
        };
        final String label = switch ((overdue, dueSoon)) {
          (0, 1) => '1 bill due $when',
          (0, _) => '$dueSoon bills due $when',
          (1, 0) => '1 overdue bill',
          (_, 0) => '$overdue overdue bills',
          _ => '${overdue + dueSoon} bills need attention',
        };
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            child: ListTile(
              leading: const Icon(Icons.event_repeat_outlined),
              title: Text(label),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Get.find<MainController>().selectTab(MainTab.bills),
            ),
          ),
        );
      },
    );
  }

  /// Details section
  ///
  ///
  Widget _buildItems(String currency, List<Widget> header) {
    final String query = searchQuery?.trim().toLowerCase() ?? '';
    final List<Account> allAccounts = monthlyBudgetModel.accountList;
    final List<Account> accounts = query.isEmpty
        ? allAccounts
        : allAccounts
            .where((Account account) =>
                account.title.toLowerCase().contains(query))
            .toList();
    return ListView.builder(
      itemBuilder: (BuildContext context, int position) {
        if (position < header.length) {
          return header[position];
        }
        if (accounts.isEmpty && allAccounts.isNotEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('No matching accounts.')),
          );
        }
        if (allAccounts.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: <Widget>[
                const Text('No budget accounts yet.'),
                if (index == 0) ...<Widget>[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _openAddBudget,
                    icon: const Icon(Icons.add),
                    label: const Text('Create account'),
                  ),
                ],
              ],
            ),
          );
        }
        final Account account = accounts[position - header.length];
        return InkWell(
          onTap: () {
            if (monthlyBudgetModel.monthlySummaryId !=
                budgetCycles.at(DateTime.now()).id) {
              showToast('You must be in current month to do this action!');
              return;
            }

            Routes.pushNamed(Routes.SCREEN_ADD_TRANSACTION,
                    navigator: Routes.homeNavigator, arguments: account)
                ?.then((_) {
              final HomeController controller = Get.find();
              controller.updateCurrentMonthlyBudgetList();
            });
          },
          child: BudgetItem(
            budget: account,
            currency: currency,
            showActions: monthlyBudgetModel.monthlySummaryId ==
                budgetCycles.at(DateTime.now()).id,
          ),
        );
      },
      itemCount: header.length + (accounts.isEmpty ? 1 : accounts.length),
    );
  }
}

/// Budget Item
///
///
class BudgetItem extends StatelessWidget {
  const BudgetItem({
    super.key,
    required this.budget,
    required this.currency,
    this.showActions = false,
  });

  final Account budget;
  final String currency;
  final bool showActions;

  Color _balanceColor(ColorScheme colors) {
    final double remaining = (budget.balance * 100).roundToDouble();
    final double limit = (budget.budget * 100).roundToDouble();
    if (remaining <= 0) {
      return colors.error;
    }
    if (limit > 0 && remaining * 5 <= limit) {
      return colors.brightness == Brightness.dark
          ? Colors.orange.shade300
          : Colors.orange.shade900;
    }
    return colors.primary;
  }

  Future<void> _editSpendingAlert(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => BudgetAlertDialog(
        account: budget,
        save: (int? percent) async {
          final bool saved = await AccountRepository()
              .updateSpendingAlert(budget.accountId, percent);
          if (saved) {
            budget.budgetAlertPercent = percent;
            AppLogger.info('Account spending alert updated');
            unawaited(budgetAlertNotifications.refresh());
            if (Get.isRegistered<HomeController>()) {
              Get.find<HomeController>().update();
            }
          }
          return saved;
        },
      ),
    );
  }

  Future<void> _openAction(BuildContext context, _BudgetAction action) async {
    AppLogger.info('Choose budget menu option ${action.name}');
    final NavigatorState navigator = Navigator.of(context);
    if (action == _BudgetAction.update) {
      await navigator
          .pushNamed(Routes.SCREEN_VIEW_BUDGET, arguments: (budget, true));
    } else {
      await navigator.push<void>(MaterialPageRoute<void>(
        settings: const RouteSettings(name: Routes.SCREEN_BUDGET_TRANSACTIONS),
        builder: (_) =>
            BudgetTransactionsScreen(budget: budget, currency: currency),
      ));
    }
    if (context.mounted && Get.isRegistered<HomeController>()) {
      await Get.find<HomeController>().updateCurrentMonthlyBudgetList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final TextStyle? detailStyle =
        theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant);
    final int? alertPercent = budget.budgetAlertPercent;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                CircleAvatar(
                  backgroundColor: colors.secondaryContainer,
                  foregroundColor: colors.onSecondaryContainer,
                  child: const Icon(Icons.account_balance_wallet_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(budget.title, style: theme.textTheme.titleMedium),
                      Text(
                        '$currency ${amountFormatter(budget.balance)} remaining',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: _balanceColor(colors),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: <Widget>[
                          Text('Budget ${amountFormatter(budget.budget)}',
                              style: detailStyle),
                          Text('Income ${amountFormatter(budget.income)}',
                              style: detailStyle),
                          Text('Spent ${amountFormatter(budget.expense)}',
                              style: detailStyle),
                        ],
                      ),
                      BudgetAlertIndicator(account: budget),
                    ],
                  ),
                ),
                if (showActions) ...<Widget>[
                  IconButton(
                    tooltip: alertPercent == null
                        ? 'Set spending alert'
                        : 'Edit spending alert at $alertPercent% spent',
                    onPressed: () => _editSpendingAlert(context),
                    icon: Icon(alertPercent == null
                        ? Icons.notifications_none_outlined
                        : Icons.notifications_active_outlined),
                  ),
                  PopupMenuButton<_BudgetAction>(
                    tooltip: 'Budget account actions',
                    icon: const Icon(Icons.more_vert),
                    onSelected: (_BudgetAction action) =>
                        _openAction(context, action),
                    itemBuilder: (_) => const <PopupMenuEntry<_BudgetAction>>[
                      PopupMenuItem<_BudgetAction>(
                        value: _BudgetAction.update,
                        child: Text('Update'),
                      ),
                      PopupMenuItem<_BudgetAction>(
                        value: _BudgetAction.transactions,
                        child: Text('View transactions'),
                      ),
                    ],
                  ),
                ] else
                  IconButton(
                    tooltip: 'View budget',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => Navigator.of(context).pushNamed(
                      Routes.SCREEN_VIEW_BUDGET,
                      arguments: budget,
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
        ],
      ),
    );
  }
}

enum _BudgetAction { update, transactions }
