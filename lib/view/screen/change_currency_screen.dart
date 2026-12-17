import 'package:flutter/material.dart';
import 'package:get/get_state_manager/get_state_manager.dart';
import 'package:get/instance_manager.dart';

import '../../controller/change_currency_controller.dart';
import '../../model/currency.dart';
import '../../repository/currency_repository.dart';
import '../../view/screen/template_screen.dart';
import '../../view/widget/budget_button.dart';
import '../widget/currency_picker.dart';

class ChangeCurrencyScreen extends TemplateScreen {
  @override
  Widget get title => const Text('Change Currency');

  @override
  Widget getLeading(BuildContext context) => IconButton(
        tooltip: 'Back',
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.pop(context),
      );

  @override
  Widget buildBody(BuildContext context) {
    final ChangeCurrencyController controller = Get.put(
      ChangeCurrencyController(
        CurrencyRepository(),
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      children: <Widget>[
        GetBuilder<ChangeCurrencyController>(
          builder: (ChangeCurrencyController controller) => CurrencyPicker(
            currencies: controller.currencyList,
            selected: controller.selectedCurrency,
            onChanged: (Currency currency) =>
                controller.selectedCurrency = currency,
          ),
        ),
        const SizedBox(height: 24),
        BudgetButton(() async {
          await controller.save();
          if (context.mounted) {
            Navigator.pop(context);
          }
        }, 'Save currency'),
      ],
    );
  }
}
