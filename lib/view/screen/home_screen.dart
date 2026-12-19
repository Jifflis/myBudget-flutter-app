import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mybudget/util/app_logger.dart';
import 'package:oktoast/oktoast.dart';

import '../../app_lock/app_lock.dart';
import '../../controller/home_controller.dart';
import '../../controller/main_controller.dart';
import '../../enum/status.dart';
import '../../model/account.dart';
import '../../model/bill_installment.dart';
import '../../model/budget_cycle.dart';
import '../../model/monthly_summary.dart';
import '../../repository/acount_repository.dart';
import '../../repository/home_totals_visibility_preferences.dart';
import '../../repository/recurring_bill_repository.dart';
import '../../repository/upcoming_bill_preferences.dart';
import '../../routes.dart';
import '../../util/number_util.dart';
import '../../view/screen/template_screen.dart';
import '../widget/app_bar_search_field.dart';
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
      ? account.isInactive && !account.hasTransactionsInCycle
      : account.type == type &&
          (!account.isInactive || account.hasTransactionsInCycle);
}

class _PageViewerState extends State<PageViewer>
    with SingleTickerProviderStateMixin {
  int _page = 0;
  String? _query;
  late final TabController _tabs;
  int _tabIndex = 0;
  bool _totalsVisible = true;
  bool _requirePasscode = false;
  bool _unlockingTotals = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: _AccountTab.values.length, vsync: this)
      ..addListener(_onTabChanged);
    HomeTotalsVisibilityPreferences().readVisible().then((bool visible) {
      if (mounted) {
        setState(() => _totalsVisible = visible);
      }
    });
    HomeTotalsVisibilityPreferences()
        .readRequirePasscode()
        .then((bool required) {
      if (mounted) {
        setState(() => _requirePasscode = required);
      }
    });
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
        totalsVisible: _totalsVisible,
        onToggleTotals: () async {
          if (_unlockingTotals) {
            return;
          }
          if (!_totalsVisible && _requirePasscode) {
            try {
              final LockOptions? options = await AppLock().options();
              if (!mounted) {
                return;
              }
              if (options == null) {
                if (mounted) {
                  showToast('Set up App Lock in Settings to reveal amounts.');
                }
                return;
              }
              if (options != null) {
                final String? passcode = await _requestTotalsPasscode();
                if (passcode == null || !mounted) {
                  return;
                }
                setState(() => _unlockingTotals = true);
                try {
                  await AppLock().verifyPasscode(passcode);
                } on LockAttemptException catch (error) {
                  if (mounted) {
                    showToast(error.message);
                  }
                  return;
                } catch (_) {
                  if (mounted) {
                    showToast('Could not verify the passcode.');
                  }
                  return;
                } finally {
                  if (mounted) {
                    setState(() => _unlockingTotals = false);
                  }
                }
              }
            } catch (_) {
              AppLogger.error('App lock status could not be read');
              if (mounted) {
                showToast('Could not verify the passcode.');
              }
              return;
            }
          }
          final bool visible = !_totalsVisible;
          try {
            await HomeTotalsVisibilityPreferences().writeVisible(visible);
            if (mounted) {
              setState(() => _totalsVisible = visible);
            }
          } catch (_) {
            AppLogger.error('Home totals visibility could not be saved');
          }
        },
        onSearchChanged: (String? query) => setState(() {
          _page = index;
          _query = query;
        }),
      ),
    );
  }

  Future<String?> _requestTotalsPasscode() {
    final TextEditingController code = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Show account amounts'),
        content: TextField(
          controller: code,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: const InputDecoration(labelText: 'Six-digit passcode'),
          onSubmitted: (String value) => Navigator.pop(dialogContext, value),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, code.text),
            child: const Text('Show amounts'),
          ),
        ],
      ),
    ).whenComplete(code.dispose);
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
    required this.totalsVisible,
    required this.onToggleTotals,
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
  final bool totalsVisible;
  final VoidCallback onToggleTotals;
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
            _buildHeader(context, currency, accounts,
                totalsVisible: totalsVisible, onToggleTotals: onToggleTotals),
          if (index == 0 && _accountTab == _AccountTab.regular)
            _buildBillShortcut(),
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
      return 'My Budgeter';
    }
    final BudgetPeriod period = budgetCycles.fromId(model.monthlySummaryId);
    return period.isTransition ? 'Transition period' : period.label;
  }

  ///  divider with drop down shadow
  ///
  ///
  Widget _buildHeader(
    BuildContext context,
    String currency,
    List<Account> accounts, {
    required bool totalsVisible,
    required VoidCallback onToggleTotals,
  }) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final TextStyle? labelStyle =
        theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    double balance = 0;
    double budget = 0;
    double income = 0;
    double expenses = 0;
    for (final Account account
        in accounts.where((Account account) => !account.isInactive)) {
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
                Row(
                  children: <Widget>[
                    Expanded(child: Text('Balance', style: labelStyle)),
                    IconButton(
                      tooltip: totalsVisible ? 'Hide amounts' : 'Show amounts',
                      visualDensity: VisualDensity.compact,
                      onPressed: onToggleTotals,
                      icon: Icon(totalsVisible
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  totalsVisible
                      ? '$currency ${amountFormatter(balance)}'
                      : '$currency ••••••',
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
            child: SummaryTotals(
              currency: currency,
              totals: totals,
              valuesVisible: totalsVisible,
            ),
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
        final DateTime end = UpcomingBillPreferences.endDate(today, data.days);
        final int overdue = data.bills
            .where((BillInstallment item) =>
                item.isOpen && item.dueDate.isBefore(today))
            .length;
        final int dueSoon = data.bills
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
                    ? 'No inactive accounts to show in this cycle.'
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

  Future<void> _openAction(BuildContext context, _BudgetAction action) async {
    AppLogger.info('Choose budget menu option ${action.name}');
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
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: budget.isInactive
                                    ? colors.onSurfaceVariant
                                    : null,
                                fontWeight: rowFontWeight,
                              )),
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
                      if (!budget.isInactive)
                        BudgetAlertIndicator(account: budget),
                    ],
                  ),
                ),
                if (showActions)
                  PopupMenuButton<_BudgetAction>(
                    tooltip: 'Budget account actions',
                    icon: Icon(Icons.more_vert,
                        color:
                            budget.isInactive ? colors.onSurfaceVariant : null),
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
                    icon: Icon(Icons.chevron_right,
                        color:
                            budget.isInactive ? colors.onSurfaceVariant : null),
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

enum _BudgetAction { update, transactions, toggleInactive }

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
