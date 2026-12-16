import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/app_lock/app_lock.dart';

void main() {
  test('passcode lifecycle, restart throttle, and recovery', () async {
    String? stored;
    DateTime now = DateTime(2026, 12, 16);
    AppLock createLock() => AppLock(
          read: () async => stored,
          write: (String? value) async {
            stored = value;
          },
          now: () => now,
        );

    final AppLock lock = createLock();
    const LockOptions options = (secondsAway: 60, biometrics: false);
    expect(await lock.options(), isNull);
    final String recovery = AppLock.newRecoveryCode();
    await lock.enable('482095', recovery, options);
    expect(stored, isNot(contains('482095')));
    expect(stored, isNot(contains(recovery.replaceAll('-', ''))));
    expect(await createLock().options(), options);

    for (int attempt = 0; attempt < 5; attempt++) {
      await expectLater(
          lock.unlock('123456'), throwsA(isA<LockAttemptException>()));
    }
    await expectLater(
        createLock().unlock('482095'),
        throwsA(
          isA<LockAttemptException>().having(
            (LockAttemptException error) => error.message,
            'message',
            contains('30 seconds'),
          ),
        ));

    now = now.add(const Duration(seconds: 30));
    await createLock().recover(recovery.toLowerCase(), '782143');
    await expectLater(
        lock.unlock('482095'), throwsA(isA<LockAttemptException>()));
    await lock.update('782143', (secondsAway: 300, biometrics: false),
        newPasscode: '981243');
    expect((await createLock().options())?.secondsAway, 300);
    await lock.remove('981243');
    expect(await createLock().options(), isNull);
  });
}
