import 'package:flutter/material.dart';
import 'package:get/get_state_manager/get_state_manager.dart';
import 'package:get/instance_manager.dart';

import '../../controller/change_currency_controller.dart';
import '../../model/currency.dart';
import '../../repository/currency_repository.dart';
import '../../view/screen/template_screen.dart';
import '../../view/widget/budget_button.dart';
import '../../view/widget/budget_field_label.dart';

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
    final ChangeCurrencyController _controller = Get.put(
      ChangeCurrencyController(
        CurrencyRepository(),
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      children: <Widget>[
        const BudgetFieldLabel(label: 'Currency'),
        _buildDropDown((Currency value) {
          FocusScope.of(context).unfocus();
          _controller.selectedCurrency = value;
        }),
        BudgetButton(() async {
          await _controller.save();
          if (context.mounted) Navigator.pop(context);
        }, 'Save currency'),
      ],
    );
  }

  /// Build dropdown widget
  ///
  ///
  Widget _buildDropDown(Function onChanged) {
    return GetBuilder<ChangeCurrencyController>(
      builder: (ChangeCurrencyController controller) => Container(
        margin: const EdgeInsets.only(bottom: 24, top: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFD8D2E3)),
        ),
        padding: const EdgeInsets.only(left: 15, right: 15),
        width: double.infinity,
        child: DropdownButtonHideUnderline(
          child: DropdownButton<Currency>(
            isExpanded: true,
            value: controller.selectedCurrency,
            onChanged: (val) {
              if (val != null) onChanged.call(val);
            },
            items: controller.currencyList
                .map(
                  (Currency currency) => DropdownMenuItem<Currency>(
                    value: currency,
                    child: Text(currency.name),
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}
