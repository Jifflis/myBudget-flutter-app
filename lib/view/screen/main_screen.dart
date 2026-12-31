import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/main_controller.dart';
import '../../enum/status.dart';
import '../../repository/settings_repository.dart';
import '../../routes.dart';
import '../../util/maintenance_util.dart';

class MainScreen extends StatelessWidget {
  final List<SubNavigator> _navigationScreens = <SubNavigator>[
    SubNavigator(
        navigatorKey: Routes.homeNavigatorKey,
        initialRoute: Routes.SCREEN_HOME),
    SubNavigator(
      navigatorKey: Routes.transactionNavigatorKey,
      initialRoute: Routes.SCREEN_TRANSACTIONS,
    ),
    SubNavigator(
      navigatorKey: Routes.billsNavigatorKey,
      initialRoute: Routes.SCREEN_RECURRING_BILLS,
    ),
    SubNavigator(
        navigatorKey: Routes.settingsNavigatorKey,
        initialRoute: Routes.SCREEN_SETTINGS),
  ];

  @override
  Widget build(BuildContext context) {
    final MainController controller = Get.put(
      MainController(
        context,
        SettingsRepository(),
      ),
    );

    MaintenanceUtil.showMaintenanceDialog(context);
    return GetBuilder<MainController>(
      builder: (_) => controller.status == Status.LOADING
          ? Container()
          : Obx(
              () {
                final int index = controller.selectedBottomIndex.value;
                return LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final bool useRail = constraints.maxWidth >= 760 &&
                        constraints.maxHeight >= 300;
                    return Scaffold(
                      body: Row(
                        children: <Widget>[
                          if (useRail)
                            SafeArea(
                              right: false,
                              child: NavigationRail(
                                selectedIndex: index,
                                labelType: NavigationRailLabelType.all,
                                scrollable: true,
                                onDestinationSelected: (int index) =>
                                    _selectDestination(controller, index),
                                destinations: _destinations
                                    .map((NavigationDestination item) =>
                                        NavigationRailDestination(
                                          icon: item.icon,
                                          selectedIcon: item.selectedIcon,
                                          label: Text(item.label),
                                        ))
                                    .toList(),
                              ),
                            )
                          else
                            const SizedBox.shrink(),
                          Expanded(
                            child: KeyedSubtree(
                              key: ValueKey<int>(index),
                              child: _navigationScreens[index],
                            ),
                          ),
                        ],
                      ),
                      bottomNavigationBar:
                          useRail ? null : _buildBottomNavigation(controller),
                    );
                  },
                );
              },
            ),
    );
  }

  Widget _buildBottomNavigation(MainController controller) => NavigationBar(
        selectedIndex: controller.selectedBottomIndex.value,
        onDestinationSelected: (int index) =>
            _selectDestination(controller, index),
        destinations: _destinations,
      );

  void _selectDestination(MainController controller, int index) {
    final SubNavigator current =
        _navigationScreens[controller.selectedBottomIndex.value];
    current.navigatorKey.currentState?.popUntil((route) => route.isFirst);
    controller.selectTab(MainTab.values[index]);
  }

  static const List<NavigationDestination> _destinations =
      <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home_rounded),
      label: 'Home',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long_rounded),
      label: 'Transactions',
    ),
    NavigationDestination(
      icon: Icon(Icons.event_repeat_outlined),
      selectedIcon: Icon(Icons.event_repeat),
      label: 'Bills',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings_rounded),
      label: 'Settings',
    ),
  ];
}
