import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../enum/status.dart';
import '../environment.dart';
import '../model/monthly_summary.dart';
import '../model/settings.dart';
import '../model/user.dart';
import '../notification/bill_reminder_service.dart';
import '../notification/budget_alert_notification_service.dart';
import '../provider/settings_provider.dart';
import '../provider/user_provider.dart';
import '../repository/recurring_bill_repository.dart';
import '../repository/acount_repository.dart';
import '../repository/monthly_repository.dart';
import '../repository/settings_repository.dart';
import '../repository/transaction_repository.dart';
import '../repository/user_repository.dart';
import '../resources/local_db.dart';
import '../routes.dart';
import '../util/date_util.dart';
import '../util/id_util.dart';
import '../view/screen/introduction_screen.dart';
import '../view/screen/main_screen.dart';
import 'base_controller.dart';
import 'home_controller.dart';

class InitialController extends BaseController {
  InitialController()
      : super(
          initializeUser: false,
          provideSettings: false,
        );

  late SettingsRepository _settingsRepository;
  late UserRepository _userRepository;
  late MonthlySummaryRepository _monthlyRepository;
  late AccountRepository _accountRepository;
  late TransactionRepository _transactionRepository;

  Settings? _settings;

  late bool _isFirstLaunch;

  Settings? get settings => _settings;

  late User user;

  @override
  void onInit() {
    init();
    super.onInit();
  }

  ///Initialize
  ///
  ///
  Future<void> init() async {
    //set loading status
    status = Status.LOADING;

    //initialize environment
    await Env.initEnv();

    //initialize local db
    _isFirstLaunch = await LocalDB().initialize();

    //initialize repositories
    initRepositories();

    //initialize settings
    _settings = await _settingsRepository.getSettings();

    //initialize user
    await _initUser();

    //initialize monthly summary
    await _initMonthlySummary();

    //initialize account refresher
    await initAccountRefresher(DateTime.now(), _settings);
    await localRecurringBills().generateInstallments();
    unawaited(billReminders.refresh());
    unawaited(budgetAlertNotifications.refresh());

    //set complete status
    status = Status.COMPLETED;

    //navigate screen destination
    _navigateDestination();
  }

  Future<void> reloadAfterRestore() async {
    initRepositories();
    _isFirstLaunch = false;
    _settings = await _settingsRepository.getSettings();
    await _initUser();
    await _initMonthlySummary();
    await initAccountRefresher(DateTime.now(), _settings);
    if (Get.isRegistered<SettingsProvider>()) {
      Get.find<SettingsProvider>().settings = _settings ?? Settings();
    }
    if (Get.isRegistered<HomeController>()) {
      await Get.find<HomeController>().reloadMonthlySummaries();
    }
    await localRecurringBills().generateInstallments();
    unawaited(billReminders.refresh());
    unawaited(budgetAlertNotifications.refresh());
  }

  /// Navigate to screen destination
  /// either [IntroductionScreen] or [MainScreen]
  ///
  void _navigateDestination() {
    if (_settings == null || (_settings?.firstInstall ?? true)) {
      Routes.rootNavigator?.pushReplacement(
        MaterialPageRoute<Widget>(
          builder: (_) => IntroductionScreen(),
        ),
      );
    } else {
      Routes.rootNavigator?.pushReplacement(
        MaterialPageRoute<Widget>(
          builder: (_) => MainScreen(),
        ),
      );
    }
  }

  /// Initialize repositories
  ///
  ///
  void initRepositories({
    SettingsRepository? settingsRepository,
    UserRepository? userRepository,
    MonthlySummaryRepository? monthlySummaryRepository,
    AccountRepository? accountRepository,
    TransactionRepository? transactionRepository,
  }) {
    _settingsRepository = settingsRepository ?? SettingsRepository();
    _userRepository = userRepository ?? UserRepository();
    _monthlyRepository = monthlySummaryRepository ?? MonthlySummaryRepository();
    _accountRepository = accountRepository ?? AccountRepository();
    _transactionRepository = transactionRepository ?? TransactionRepository();
  }

  /// Initialize user
  ///
  Future<void> _initUser() async {
    if (_isFirstLaunch) {
      user = User.factory();
      await _userRepository.upsert(user);
    } else {
      user = (await _userRepository.getUser())!;
    }
    if (Get.isRegistered<UserProvider>()) {
      Get.find<UserProvider>().user = user;
    } else {
      Get.put(UserProvider(user), permanent: true);
    }
  }

  /// Initialize monthly summary
  ///
  Future<void> _initMonthlySummary() async {
    final MonthlySummary? summary =
        await _monthlyRepository.currentMonthlySummary();

    if (summary == null) {
      await _monthlyRepository.upsert(
        MonthlySummary(
          monthlySummaryId: monthlySummaryID(),
          month: DateTime.now().month,
          year: DateTime.now().year,
          userId: user.userId,
        ),
      );
    }
  }

  Future<void> initAccountRefresher(
      DateTime currentDate, Settings? settings) async {
    if (settings == null) {
      return;
    }

    DateTime date = settings.refreshDate ?? DateTime.now();

    while (resetTime(currentDate).isAfter(date)) {
      final DateTime newRefreshDate = getNextMonthLastDate(date);

      //update account table
      await _accountRepository.monthlyRefresh(
        monthlySummaryID(date: settings.refreshDate),
        monthlySummaryID(date: newRefreshDate),
        user,
        _transactionRepository,
      );

      //update monthly summary table
      await _monthlyRepository.upsert(
        MonthlySummary(
          monthlySummaryId: monthlySummaryID(date: newRefreshDate),
          month: newRefreshDate.month,
          year: newRefreshDate.year,
          userId: user.userId,
        ),
      );
      await _monthlyRepository
          .updateMonthlySummary(monthlySummaryID(date: newRefreshDate));

      //update settings refresh date
      settings.refreshDate = newRefreshDate;
      await _settingsRepository.upsert(settings);
      date = newRefreshDate;
    }
  }
}
