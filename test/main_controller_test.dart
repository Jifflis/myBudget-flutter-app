import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/controller/main_controller.dart';
import 'package:mybudget/repository/settings_repository.dart';

class UnusedSettingsRepository extends Fake implements SettingsRepository {}

void main() {
  testWidgets('set/get bottom index', (WidgetTester tester) async {
    final MainController controller = MainController(
      tester.element(find.byType(View)),
      UnusedSettingsRepository(),
      useForTest: true,
    );
    const int testValue = 1;
    controller.selectedBottomIndex.value = testValue;
    expect(controller.selectedBottomIndex.value, testValue);
    await controller.onTabPageChange.close();
  });
}
