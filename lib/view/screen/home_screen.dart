import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mybudget/util/app_logger.dart';
import 'package:oktoast/oktoast.dart';

import '../../controller/home_controller.dart';
import '../../enum/status.dart';
import '../../model/account.dart';
import '../../model/budget_cycle.dart';
import '../../model/monthly_summary.dart';
import '../../notification/budget_alert_notification_service.dart';
import '../../repository/acount_repository.dart';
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

enum _AccountTab {
  regular('Regular', AccountType.regular),
  occasional('Occasional', AccountType.occasional),
  inactive('Inactive', null);

  const _AccountTab(this.label, this.type);

  final String label;
  final AccountType? type;

  bool includes(Account account) => this == inactive
      ? account.isInactive
      : !account.isInactive && account.type == type;
}

class _PageViewerState extends State<PageViewer>
    with SingleTickerProviderStateMixin {
  int _page = 0;
  String? _query;
  late final TabController _tabs;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: _AccountTab.values.length, vsync: this)
      ..addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (_tabIndex != _tabs.index) {
      setState(() => _tabIndex = _tabs.index);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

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
        accountTabs: _tabs,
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
    required this.accountTabs,
    required this.searchQuery,
    required this.onSearchChanged,
  });

  @override
  double get maxContentWidth => 960;

  final MonthlySummary monthlyBudgetModel;
  final int index;
  final bool hasPreviousCycle;
  final PageController pageController;
  final TabController accountTabs;
  final String? searchQuery;
  final ValueChanged<String?> onSearchChanged;

  _AccountTab get _accountTab => _AccountTab.values[accountTabs.index];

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
    final List<Account> accounts =
        monthlyBudgetModel.accountList.where(_accountTab.includes).toList();
    return Column(children: <Widget>[
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TabBar(
          controller: accountTabs,
          tabs: <Widget>[
            for (final _AccountTab tab in _AccountTab.values)
              Tab(text: tab.label),
          ],
        ),
      ),
      Expanded(
        child: _buildItems(context, currency, accounts, <Widget>[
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
          if (_accountTab != _AccountTab.inactive)
            _buildHeader(context, currency, accounts)
          else if (index == 0)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextButton(
                  onPressed: () => _showInactiveAccounts(context),
                  child: const Text('Manage inactive accounts'),
                ),
              ),
            ),
        ]),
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
          onPressed: () => _openAddBudget(context),
        )
      else
        IconButton(
          tooltip: 'Current cycle',
          icon: const Icon(Icons.calendar_today_outlined),
          onPressed: () => _showCycle(0),
        ),
    ];
  }

  Future<void> _openAddBudget(BuildContext context) async {
    AppLogger.info('Open new budget form');
    final Object? type = await Routes.pushNamed(
      Routes.SCREEN_ADD_BUDGET,
      navigator: Routes.homeNavigator,
      arguments: _accountTab.type ?? AccountType.regular,
    );
    if (type is AccountType && context.mounted) {
      await Get.find<HomeController>().updateCurrentMonthlyBudgetList();
      if (context.mounted) {
        accountTabs.animateTo(_AccountTab.values
            .indexWhere((_AccountTab tab) => tab.type == type));
      }
    }
  }

  Future<void> _showInactiveAccounts(BuildContext context) async {
    final List<Account> accounts;
    try {
      accounts = await AccountRepository().getInactiveAccounts();
    } catch (_) {
      AppLogger.error('Inactive accounts could not be loaded');
      showToast('Could not load inactive accounts.');
      return;
    }
    if (!context.mounted) {
      return;
    }
    final Account? account = await showDialog<Account>(
      context: context,
      builder: (BuildContext dialogContext) => SimpleDialog(
        title: const Text('Inactive accounts'),
        children: <Widget>[
          if (accounts.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Text('No inactive accounts.'),
            ),
          for (final Account account in accounts)
            ListTile(
              title: Text(account.title),
              trailing: TextButton(
                onPressed: () => Navigator.pop(dialogContext, account),
                child: const Text('Reactivate'),
              ),
            ),
        ],
      ),
    );
    if (account != null) {
      await _toggleAccountStatus(account);
    }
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
  Widget _buildHeader(
      BuildContext context, String currency, List<Account> accounts) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final TextStyle? labelStyle =
        theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    double balance = 0;
    double budget = 0;
    double income = 0;
    double expenses = 0;
    for (final Account account in accounts) {
      balance += account.balance;
      budget += account.budget;
      income += account.income;
      expenses += account.expense;
    }
    final List<(String, double)> totals = <(String, double)>[
      ('Budget', budget),
      ('Income', income),
      ('Expenses', expenses),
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
                  '$currency ${amountFormatter(balance)}',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color:
                        balance < 0 ? colors.error : colors.onPrimaryContainer,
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

  /// Details section
  ///
  ///
  Widget _buildItems(BuildContext context, String currency,
      List<Account> allAccounts, List<Widget> header) {
    final String query = searchQuery?.trim().toLowerCase() ?? '';
    final List<Account> accounts = query.isEmpty
        ? allAccounts
        : allAccounts
            .where((Account account) =>
                account.title.toLowerCase().contains(query))
            .toList();
    return ListView.builder(
      key: PageStorageKey<(String, _AccountTab)>(
          (monthlyBudgetModel.monthlySummaryId, _accountTab)),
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
                Text(_accountTab == _AccountTab.inactive
                    ? 'No inactive accounts with transactions in this cycle.'
                    : 'No ${_accountTab.label.toLowerCase()} accounts yet.'),
                if (index == 0 &&
                    _accountTab != _AccountTab.inactive) ...<Widget>[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _openAddBudget(context),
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
          onTap: account.isInactive
              ? null
              : () {
                  if (monthlyBudgetModel.monthlySummaryId !=
                      budgetCycles.at(DateTime.now()).id) {
                    showToast(
                        'You must be in current month to do this action!');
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
    if (budget.isInactive) {
      return colors.onSurfaceVariant;
    }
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
    if (action == _BudgetAction.spendingAlert) {
      await _editSpendingAlert(context);
      return;
    }
    if (action == _BudgetAction.toggleInactive) {
      await _toggleAccountStatus(budget);
      return;
    }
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
    final FontWeight? rowFontWeight =
        budget.isInactive ? FontWeight.w300 : null;
    final TextStyle? detailStyle = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
      fontWeight: rowFontWeight,
    );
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
                  backgroundColor: budget.isInactive
                      ? colors.surfaceContainerHighest
                      : colors.secondaryContainer,
                  foregroundColor: budget.isInactive
                      ? colors.onSurfaceVariant
                      : colors.onSecondaryContainer,
                  child: const Icon(Icons.account_balance_wallet_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(budget.title,
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: rowFontWeight)),
                          if (budget.isInactive)
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: colors.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                child: Text(
                                  'Inactive',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: rowFontWeight,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      Text(
                        '$currency ${amountFormatter(budget.balance)} remaining',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: _balanceColor(colors),
                          fontWeight: rowFontWeight ?? FontWeight.w600,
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
                      BudgetAlertIndicator(
                          account: budget, fontWeight: rowFontWeight),
                    ],
                  ),
                ),
                if (showActions)
                  PopupMenuButton<_BudgetAction>(
                    tooltip: 'Budget account actions',
                    icon: const Icon(Icons.more_vert),
                    onSelected: (_BudgetAction action) =>
                        _openAction(context, action),
                    itemBuilder: (_) => <PopupMenuEntry<_BudgetAction>>[
                      const PopupMenuItem<_BudgetAction>(
                        value: _BudgetAction.update,
                        child: Text('Update'),
                      ),
                      const PopupMenuItem<_BudgetAction>(
                        value: _BudgetAction.transactions,
                        child: Text('View transactions'),
                      ),
                      const PopupMenuItem<_BudgetAction>(
                        value: _BudgetAction.spendingAlert,
                        child: Text('Spending alerts'),
                      ),
                      PopupMenuItem<_BudgetAction>(
                        value: _BudgetAction.toggleInactive,
                        child: Text(
                            budget.isInactive ? 'Reactivate' : 'Make inactive'),
                      ),
                    ],
                  )
                else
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

enum _BudgetAction { update, transactions, spendingAlert, toggleInactive }

Future<void> _toggleAccountStatus(Account account) async {
  try {
    final bool saved = await AccountRepository()
        .setInactive(account.accountId, inactive: !account.isInactive);
    if (!saved) {
      showToast('Could not update account status.');
    } else if (Get.isRegistered<HomeController>()) {
      await Get.find<HomeController>()
          .reloadMonthlySummaries(showLoading: false);
    }
  } catch (_) {
    AppLogger.error('Account status update failed');
    showToast('Could not update account status.');
  }
}
