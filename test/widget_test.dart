import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mybudget/controller/initial_controller.dart';
import 'package:mybudget/view/screen/initial_screen.dart';

class TestInitialController extends InitialController {
  @override
  Future<void> init() async {}
}

void main() {
  testWidgets('shows the My Budget startup screen',
      (WidgetTester tester) async {
    Get.put<InitialController>(TestInitialController());
    addTearDown(Get.reset);

    await tester.pumpWidget(MaterialApp(home: InitialScreen()));
    expect(find.text('My Budget'), findsOneWidget);
  });
}
