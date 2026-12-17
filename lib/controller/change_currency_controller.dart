import 'package:get/get.dart';
import 'package:mybudget/util/app_logger.dart';

import '../model/currency.dart';
import '../model/settings.dart';
import '../provider/settings_provider.dart';
import '../repository/currency_repository.dart';
import '../repository/settings_repository.dart';
import 'currency_controller.dart';

class ChangeCurrencyController extends CurrencyController {
  ChangeCurrencyController(CurrencyRepository repository) : super(repository);

  @override
  void onInit() {
    super.onInit();
    final String? currentId =
        Get.find<SettingsProvider>().settings.currency?.currencyID;
    for (final Currency currency in currencyList) {
      if (currency.currencyID == currentId) {
        selectedCurrency = currency;
        break;
      }
    }
  }

  Future<void> save() async {
    AppLogger.info('Save currency preference');
    final Settings settings = Get.find<SettingsProvider>().settings;
    final Currency? previousCurrency = settings.currency;
    final Currency currency = selectedCurrency;
    settings.currency = currency;
    try {
      await SettingsRepository().upsert(settings);
      if (previousCurrency?.currencyID != currency.currencyID) {
        AppLogger.info('Currency preference saved', action: 'change_currency');
      }
    } catch (_) {
      AppLogger.error('Currency preference save failed');
      settings.currency = previousCurrency;
      rethrow;
    }
    Get.find<SettingsProvider>().update();
  }
}
