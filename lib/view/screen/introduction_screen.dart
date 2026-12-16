import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/introduction_controller.dart';
import '../../enum/status.dart';
import '../../model/currency.dart';
import '../../repository/currency_repository.dart';
import '../../repository/settings_repository.dart';
import '../../routes.dart';
import '../widget/budget_button.dart';
import 'template_screen.dart';

class IntroductionScreen extends TemplateScreen {
  @override
  Widget get title => const Text('My Budget');

  @override
  Widget buildBody(BuildContext context) {
    final IntroductionController controller = Get.put(
      IntroductionController(
        CurrencyRepository(),
        SettingsRepository(),
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 5, 24, 32),
      children: <Widget>[
        _buildWelcomeMessage(),
        _buildLabel(),
        _buildDropDown((Currency value) {
          FocusScope.of(context).requestFocus(FocusNode());
          controller.selectedCurrency = value;
        }),
        _buildButton(),
      ],
    );
  }

  ///Build ok button
  ///
  ///
  Widget _buildButton() => GetBuilder<IntroductionController>(
        builder: (IntroductionController controller) => BudgetButton(
            controller.status == Status.LOADING
                ? () {}
                : () {
                    controller.save().then((Status status) {
                      if (status == Status.COMPLETED) {
                        Routes.pushReplacementNamed(Routes.SCREEN_MAIN);
                      }
                    });
                  },
            'Ok'),
      );

  ///Build label
  ///
  ///
  Widget _buildLabel() {
    return Container(
      child: const Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Currency',
          style: TextStyle(color: Colors.grey),
        ),
      ),
    );
  }

  ///Welcome Message
  ///
  ///
  Widget _buildWelcomeMessage() {
    return Container(
      margin: const EdgeInsets.only(top: 36, bottom: 52),
      child: const Text(
        'Welcome!',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
      ),
    );
  }

  /// Build dropdown widget
  ///
  ///
  Widget _buildDropDown(Function onChanged) {
    return GetBuilder<IntroductionController>(
      builder: (IntroductionController controller) => Container(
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
              onChanged.call(val);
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
