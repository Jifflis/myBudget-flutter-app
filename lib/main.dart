import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mybudget/routes.dart';
import 'package:oktoast/oktoast.dart';

import 'app_lock/app_lock.dart';
import 'app_lock/app_lock_gate.dart';
import 'util/app_logger.dart';
import 'util/screen_navigation_observer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppLogger.initialize();

  final previousFlutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    AppLogger.error('Unhandled Flutter error');
    previousFlutterError?.call(details);
  };
  final dispatcher = PlatformDispatcher.instance;
  final previousPlatformError = dispatcher.onError;
  dispatcher.onError = (error, stackTrace) {
    AppLogger.error('Unhandled Dart error');
    return previousPlatformError?.call(error, stackTrace) ?? false;
  };

  AppLogger.info('Application started');
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  final ScreenNavigationObserver _navigationObserver =
      ScreenNavigationObserver();

  @override
  Widget build(BuildContext context) {
    return OKToast(
      child: GetMaterialApp(
        title: 'My Budgeter',
        builder: (BuildContext context, Widget? child) => AppLock.supported
            ? AppLockGate(lock: appLock, child: child!)
            : child!,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6552AC),
            surface: const Color(0xFFFAF9FD),
          ),
          visualDensity: VisualDensity.adaptivePlatformDensity,
          inputDecorationTheme: const InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              borderSide: BorderSide(color: Color(0xFFD8D2E3)),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 48),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
          dialogTheme: const DialogThemeData(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(20)),
            ),
          ),
          navigationRailTheme: const NavigationRailThemeData(
            backgroundColor: Color(0xFFF0EDF8),
            useIndicator: true,
          ),
          navigationBarTheme: const NavigationBarThemeData(
            backgroundColor: Color(0xFFF0EDF8),
            height: 64,
          ),
        ),
        navigatorKey: Routes.rootNavigatorKey,
        navigatorObservers: <NavigatorObserver>[_navigationObserver],
        initialRoute: Routes.SCREEN_INITIAL,
        onGenerateRoute: Routes.onGenerateRoute,
      ),
    );
  }
}
