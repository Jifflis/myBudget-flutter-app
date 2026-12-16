import 'package:get/get.dart';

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
    final Settings settings = Get.find<SettingsProvider>().settings;
    final Currency? previousCurrency = settings.currency;
    settings.currency = selectedCurrency;
    try {
      await SettingsRepository().upsert(settings);
    } catch (_) {
      settings.currency = previousCurrency;
      rethrow;
    }
    Get.find<SettingsProvider>().update();
  }
}
