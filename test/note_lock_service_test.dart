import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/services/note_lock_service.dart';

class _FakeBiometrics implements BiometricAuthenticator {
  bool available = true;
  bool shouldSucceed = true;
  int calls = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason}) async {
    calls++;
    return available && shouldSucceed;
  }
}

void main() {
  late InMemoryNoteLockStore store;
  late _FakeBiometrics biometrics;
  late DateTime now;

  setUp(() {
    store = InMemoryNoteLockStore();
    biometrics = _FakeBiometrics();
    now = DateTime.utc(2026, 12, 29, 9, 0, 0);
    NoteLockService.configureForTesting(
      store: store,
      biometrics: biometrics,
      nowFn: () => now,
      skipLegacyMigration: true,
    );
  });

  tearDown(NoteLockService.resetForTesting);

  test('setPin rejects PIN shorter than 4 digits or non-numeric', () async {
    await expectLater(() => NoteLockService.setPin('123'), throwsArgumentError);
    await expectLater(
      () => NoteLockService.setPin('abcd'),
      throwsArgumentError,
    );
  });

  test('stores salted PBKDF2 hash instead of plaintext and verifies PIN',
      () async {
    expect(await NoteLockService.isEnabled(), isFalse);

    await NoteLockService.setPin('4829');
    expect(await NoteLockService.isEnabled(), isTrue);

    final rawRecord = await store.read('notes_lock_record_v2');
    expect(rawRecord, isNotNull);
    expect(rawRecord, isNot(contains('4829')));
    expect(rawRecord, contains('"v":2'));

    expect(await NoteLockService.verifyPin('4829'), isTrue);
    expect(await NoteLockService.verifyPin('1111'), isFalse);

    await NoteLockService.disable();
    expect(await NoteLockService.isEnabled(), isFalse);
  });

  test('enforces progressive lockout after repeated wrong attempts', () async {
    await NoteLockService.setPin('1234');

    for (var i = 0; i < NoteLockService.maxFailedAttempts - 1; i++) {
      final res = await NoteLockService.verifyPinDetailed('9999');
      expect(res.status, PinVerifyStatus.wrongPin);
      expect(
        res.remainingAttempts,
        NoteLockService.maxFailedAttempts - (i + 1),
      );
    }

    // 5th wrong attempt triggers 30-second lockout.
    final locked = await NoteLockService.verifyPinDetailed('9999');
    expect(locked.status, PinVerifyStatus.lockedOut);
    expect(locked.lockedFor, const Duration(seconds: 30));

    // Even the correct PIN is rejected while locked out.
    final blocked = await NoteLockService.verifyPinDetailed('1234');
    expect(blocked.status, PinVerifyStatus.lockedOut);

    // After 31 seconds the correct PIN succeeds and resets attempts.
    now = now.add(const Duration(seconds: 31));
    final unlocked = await NoteLockService.verifyPinDetailed('1234');
    expect(unlocked.isSuccess, isTrue);
  });

  test('tracks in-memory session unlock state and notifies listeners', () async {
    var notifications = 0;
    void listener() => notifications++;
    NoteLockService.stateVersion.addListener(listener);
    addTearDown(() => NoteLockService.stateVersion.removeListener(listener));

    expect(NoteLockService.isSessionUnlocked, isFalse);

    await NoteLockService.setPin('5678');
    expect(NoteLockService.isSessionUnlocked, isTrue);
    expect(notifications, greaterThan(0));

    NoteLockService.lockSession();
    expect(NoteLockService.isSessionUnlocked, isFalse);

    final ok = await NoteLockService.verifyPin('5678');
    expect(ok, isTrue);
    expect(NoteLockService.isSessionUnlocked, isTrue);

    await NoteLockService.disable();
    expect(NoteLockService.isSessionUnlocked, isFalse);
  });

  test('supports biometric enable/disable, unlock, and reset on disable',
      () async {
    await NoteLockService.setPin('4321');
    NoteLockService.lockSession();
    expect(await NoteLockService.isBiometricEnabled(), isFalse);

    // Disabled by default -> does not invoke hardware prompt.
    expect(await NoteLockService.authenticateWithBiometrics(), isFalse);
    expect(biometrics.calls, 0);

    // Enable and verify success unlocks session.
    await NoteLockService.setBiometricEnabled(true);
    expect(await NoteLockService.isBiometricEnabled(), isTrue);
    expect(await NoteLockService.authenticateWithBiometrics(), isTrue);
    expect(biometrics.calls, 1);
    expect(NoteLockService.isSessionUnlocked, isTrue);

    // Failure leaves session locked so PIN fallback can run.
    NoteLockService.lockSession();
    biometrics.shouldSucceed = false;
    expect(await NoteLockService.authenticateWithBiometrics(), isFalse);
    expect(NoteLockService.isSessionUnlocked, isFalse);

    // Disabling PIN lock also clears biometric preference.
    await NoteLockService.disable();
    expect(await NoteLockService.isBiometricEnabled(), isFalse);
  });
}
