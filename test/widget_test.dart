import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mybudget/controller/initial_controller.dart';
import 'package:mybudget/view/screen/initial_screen.dart';

class TestInitialController extends InitialController {
  bool started = false;

  @override
  Future<void> init() async {
    started = true;
  }
}

void main() {
  testWidgets('starts initialization without a second splash screen',
      (WidgetTester tester) async {
    final TestInitialController controller = TestInitialController();
    Get.lazyPut<InitialController>(() => controller);
    addTearDown(Get.reset);

    await tester.pumpWidget(MaterialApp(home: InitialScreen()));
    expect(controller.started, isTrue);
    expect(find.text('My Budgeter'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}
