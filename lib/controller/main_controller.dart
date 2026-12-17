import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:mybudget/util/app_logger.dart';

import '../channel/SettingsChannel.dart';
import '../enum/status.dart';
import '../model/settings.dart';
import '../notification/bill_reminder_service.dart';
import '../notification/budget_alert_notification_service.dart';
import '../notification/local_notifications.dart';
import '../provider/settings_provider.dart';
import '../repository/recurring_bill_repository.dart';
import '../repository/settings_repository.dart';
import '../routes.dart';
import '../util/maintenance_util.dart';
import '../view/dialog/budget_dialog.dart';
import 'base_controller.dart';
import 'error_date_dialog_controller.dart';
import 'home_controller.dart';
import 'initial_controller.dart';
import 'transactions_controller.dart';

enum MainTab { home, transactions, bills, settings }

class MainController extends BaseController with WidgetsBindingObserver {
  MainController(this.context, this.settingsRepository,
      {bool useForTest = false})
      : _observeLifecycle = !useForTest,
        super(provideSettings: false) {
    if (!useForTest) WidgetsBinding.instance.addObserver(this);
  }

  BuildContext context;

  final RxInt _selectedBottomIndex = 0.obs;

  StreamController<int> onTabPageChange = StreamController<int>.broadcast();
  SettingsRepository settingsRepository;

  bool _refreshing = false;
  bool _refreshPending = false;
  bool _periodsPending = false;
  bool _ready = false;
  final bool _observeLifecycle;
  Timer? _midnightRefresh;
  final StreamController<void> _autopayChanges =
      StreamController<void>.broadcast();

  Stream<void> get autopayChanges => _autopayChanges.stream;

  @override
  Future<void> didChangeAppLifecycleState(final AppLifecycleState state) async {
    checkTime();

    if (state == AppLifecycleState.resumed && _ready) {
      _scheduleMidnightRefresh();
      await _refreshBudgetData();
    } else {
      _midnightRefresh?.cancel();
    }

    if (state == AppLifecycleState.resumed &&
        MaintenanceUtil.isAbleToRequest(DateTime.now())) {
      MaintenanceUtil.showMaintenanceDialog(context);
    }
  }

  void _scheduleMidnightRefresh() {
    if (!_observeLifecycle || isClosed) {
      return;
    }
    _midnightRefresh?.cancel();
    final DateTime now = DateTime.now();
    final DateTime tomorrow = DateTime(now.year, now.month, now.day + 1);
    _midnightRefresh = Timer(tomorrow.difference(now), () {
      _scheduleMidnightRefresh();
      unawaited(_refreshBudgetData());
    });
  }

  void requestAutopay() {
    if (_ready) {
      unawaited(_refreshBudgetData(refreshPeriods: false));
    }
  }

  Future<void> _refreshBudgetData({bool refreshPeriods = true}) async {
    if (isClosed) {
      return;
    }
    if (_refreshing) {
      _refreshPending = true;
      _periodsPending |= refreshPeriods;
      return;
    }
    _refreshing = true;
    try {
      final bool rolledOver =
          refreshPeriods && await InitialController().refreshOnResume();
      final int recorded = await localRecurringBills().recordDueAutopay();
      if (recorded > 0 && !_autopayChanges.isClosed) {
        _autopayChanges.add(null);
        if (Get.isRegistered<TransactionsController>()) {
          unawaited(Get.find<TransactionsController>()
              .getTransactionList(showLoading: false));
        }
      }
      unawaited(billReminders.refresh());
      unawaited(budgetAlertNotifications.refresh());
      if (Get.isRegistered<HomeController>()) {
        final HomeController home = Get.find<HomeController>();
        if (rolledOver || recorded > 0) {
          await home.reloadMonthlySummaries(showLoading: false);
        } else if (refreshPeriods) {
          await home.updateCurrentMonthlyBudgetList();
        }
      }
    } catch (_) {
      AppLogger.error('Budget data refresh failed');
      debugPrint('Could not refresh budget periods.');
    } finally {
      _refreshing = false;
      if (_refreshPending && !isClosed) {
        final bool refreshPeriods = _periodsPending;
        _refreshPending = false;
        _periodsPending = false;
        unawaited(_refreshBudgetData(refreshPeriods: refreshPeriods));
      }
    }
  }

  @override
  Future<void> onInit() async {
    status = Status.LOADING;
    //Get.put(SettingsProvider(await settingsRepository.getSettings()),permanent: true);
    var settings = await settingsRepository.getSettings() ?? Settings();
    Get.put(SettingsProvider(settings), permanent: true);
    // settingsProvider.settings = settings;

    status = Status.COMPLETED;
    checkTime();
    super.onInit();
  }

  @override
  void onReady() {
    super.onReady();
    _ready = _observeLifecycle;
    _scheduleMidnightRefresh();
    if (_ready) {
      unawaited(_startBudgetServices());
    }
  }

  Future<void> _startBudgetServices() async {
    await _refreshBudgetData(refreshPeriods: false);
    if (!isClosed) {
      await _startNotifications();
    }
  }

  Future<void> _startNotifications() async {
    try {
      if (!await billReminders.isEnabled() &&
          !await budgetAlertNotifications.isEnabled()) {
        return;
      }
      await localNotifications.requestStartupPermission();
      await Future.wait(<Future<void>>[
        billReminders.refresh(),
        budgetAlertNotifications.refresh(),
      ]);
    } catch (_) {
      AppLogger.error('Notification startup failed');
      debugPrint('Could not start notifications.');
    }
  }

  set selectedBottomIndex(RxInt index) {
    _selectedBottomIndex.value = index.value;
    onTabPageChange.add(index.value);
  }

  RxInt get selectedBottomIndex => _selectedBottomIndex;

  void selectTab(MainTab tab) {
    AppLogger.info('Select ${tab.name} tab');
    selectedBottomIndex = tab.index.obs;
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnightRefresh?.cancel();
    unawaited(_autopayChanges.close());
    super.onClose();
  }

  /// Check if time is network provided.
  /// Then show a dialog if not network provided
  ///
  /// This will work only for android
  ///
  Future<void> checkTime() async {
    if (!Platform.isAndroid) {
      return;
    }

    final int result = await SettingsChannel().isNetworkProvidedTime();
    final ErrorDateDialogController dateDialogController =
        Get.put(ErrorDateDialogController());
    if (dateDialogController.dialogVisible) {
      Routes.pop();
      dateDialogController.toggleDialog();
    }
    if (result == 0) {
      showBudgetDialog(
        barrierDismissible: false,
        context: context,
        title: 'Date Error!',
        description: 'Please use network provided time in settings.',
        button1Title: 'Goto Settings',
        showButton2: false,
        showButton1: true,
        onButton1Press: () {
          SettingsChannel().gotoToDateSettings();
        },
      );
      dateDialogController.toggleDialog();
    }
  }
}
