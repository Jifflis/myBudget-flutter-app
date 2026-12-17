import 'package:mybudget/util/app_logger.dart';

import 'dart:collection';

import '../model/currency.dart';
import '../repository/currency_repository.dart';
import 'base_controller.dart';

class CurrencyController extends BaseController {
  CurrencyController(this._currencyRepository) : super(provideSettings: false);
  final CurrencyRepository _currencyRepository;

  List<Currency> _currencyList = <Currency>[];

  late Currency _selectedCurrency;

  @override
  void onInit() {
    _initCurrencies();
    super.onInit();
  }

  /// Get unmodifiable [_currencyList]
  ///
  UnmodifiableListView<Currency> get currencyList =>
      UnmodifiableListView<Currency>(_currencyList);

  /// Get selected currency
  ///
  Currency get selectedCurrency => _selectedCurrency;

  /// Set selected currency
  ///
  set selectedCurrency(Currency currency) {
    AppLogger.info('Choose currency');
    _selectedCurrency = currency;
    update();
  }

  /// Initialize [_currencyList] data
  ///
  void _initCurrencies() {
    _currencyList = _currencyRepository.currencyList;
    _selectedCurrency = _currencyList[0];
  }
}
