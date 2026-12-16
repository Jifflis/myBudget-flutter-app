import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../controller/initial_controller.dart';

class InitialScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Get.put(InitialController());
    return Scaffold(
      body: Container(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Image.asset('images/my-budget-logo.png', width: 80, height: 80),
            const SizedBox(
              height: 8,
            ),
            const Text(
              'My Budget',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
