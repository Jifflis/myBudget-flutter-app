import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mybudget/app_lock/app_lock.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('stores and removes app lock state in OS secure storage',
      (WidgetTester tester) async {
    const FlutterSecureStorage storage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
      iOptions:
          IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device),
      mOptions: MacOsOptions(useDataProtectionKeyChain: false),
    );
    final String key =
        'my_budget_app_lock_test_${DateTime.now().microsecondsSinceEpoch}';
    addTearDown(() => storage.delete(key: key));
    AppLock instance() => AppLock(
          read: () => storage.read(key: key),
          write: (String? value) => storage.write(key: key, value: value),
        );
    const LockOptions options = (secondsAway: 60, biometrics: false);
    final AppLock lock = instance();
    expect(await lock.options(), isNull);
    await lock.enable('714382', AppLock.newRecoveryCode(), options);
    expect(await instance().options(), options);
    await instance().unlock('714382');
    await instance().remove('714382');
    expect(await lock.options(), isNull);
  });
}
