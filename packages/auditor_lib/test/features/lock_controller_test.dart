import 'dart:convert';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/crypto/vault_cipher.dart';
import 'package:auditor_lib/src/core/platform/document_store.dart';
import 'package:auditor_lib/src/core/platform/fakes/fake_services.dart';
import 'package:auditor_lib/src/core/platform/fakes/memory_capture_vault.dart';
import 'package:auditor_lib/src/core/platform/fakes/memory_document_store.dart';
import 'package:auditor_lib/src/core/platform/platform_capabilities.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/platform/screen_capture_service.dart';
import 'package:auditor_lib/src/core/platform/system_services.dart';
import 'package:auditor_lib/src/features/lock/application/lock_controller.dart';
import 'package:auditor_lib/src/features/lock/data/lock_repository.dart';
import 'package:auditor_lib/src/features/lock/domain/passcode_book.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/unit_harness.dart';

/// One device: what is on its disk and its services. A "start" builds a new
/// provider container from what is on the disk, as the app does at launch.
class _Device {
  final MemoryDocumentStore store = MemoryDocumentStore();
  final MemoryCaptureVault vault = MemoryCaptureVault();
  final FakeScreenCaptureService capture = FakeScreenCaptureService();
  final FakeBiometricGate biometric = FakeBiometricGate();
  final MutableClock clock = MutableClock();
  PlatformCapabilities capabilities = PlatformCapabilities.desktop;
  AuditSettings settings = const AuditSettings();

  /// The key holder of the latest start: a new process starts with no key.
  late VaultKeyHolder keys;

  Future<ProviderContainer> start() async {
    keys = VaultKeyHolder();
    final loaded = await loadLock(LockRepository(store), vault);
    return makeContainer([
      passcodeCryptoProvider.overrideWithValue(FakePasscodeCrypto()),
      documentStoreProvider.overrideWithValue(store),
      captureVaultProvider.overrideWithValue(vault),
      screenCaptureServiceProvider.overrideWithValue(capture),
      biometricGateProvider.overrideWithValue(biometric),
      platformCapabilitiesProvider.overrideWithValue(capabilities),
      clockProvider.overrideWithValue(clock.clock),
      vaultKeyHolderProvider.overrideWithValue(keys),
      initialLockProvider.overrideWithValue(loaded),
      initialSettingsProvider.overrideWithValue(settings),
    ]);
  }

  Map<String, Object?>? storedLockout() {
    final text = store.documents[DocumentNames.remembered];
    if (text == null) return null;
    return ((jsonDecode(text) as Map)['lockout'] as Map).cast();
  }

  PasscodeBook? storedBook() {
    final text = store.documents[DocumentNames.passcodes];
    return text == null ? null : PasscodeBook.fromJson(jsonDecode(text));
  }
}

extension on ProviderContainer {
  LockController get lock => read(lockControllerProvider.notifier);
  LockState get lockState => read(lockControllerProvider);
}

const String _pin = '1234';
const List<int> _dots = [0, 4, 8, 5];

void main() {
  late _Device device;

  setUp(() => device = _Device());

  /// A device that was set up with [_pin] and then restarted: locked.
  Future<ProviderContainer> setUpAndRestart() async {
    final first = await device.start();
    await first.lock.createPin(_pin);
    return await device.start();
  }

  test('a new install needs set-up and has no key', () async {
    final c = await device.start();
    expect(c.lockState.phase, LockPhase.setupNeeded);
    expect(c.lockState.kinds, isEmpty);
    expect(device.keys.hasKey, isFalse);
  });

  test(
    'createPin opens the app, holds the key and writes the passcodes',
    () async {
      final c = await device.start();
      await c.lock.createPin(_pin);
      expect(c.lockState.phase, LockPhase.unlocked);
      expect(c.lockState.kinds, {PasscodeKind.pin});
      expect(device.keys.hasKey, isTrue);
      expect(device.store.writeLog, contains(DocumentNames.passcodes));
      expect(device.storedBook()!.kinds, {PasscodeKind.pin});
    },
  );

  test('captures without a passcode file stop at the problem state, and '
      'createPin neither opens nor deletes them', () async {
    device.vault
      ..seed(takenAt: t0)
      ..seed(takenAt: t0.add(const Duration(minutes: 1)));
    final c = await device.start();
    expect(c.lockState.phase, LockPhase.unavailable);
    await c.lock.createPin(_pin);
    expect(c.lockState.phase, LockPhase.unavailable);
    expect(device.vault.length, 2);
    expect(device.storedBook(), isNull);
    expect(device.keys.hasKey, isFalse);
  });

  test('createPin refuses when captures appear after start-up', () async {
    final c = await device.start();
    expect(c.lockState.phase, LockPhase.setupNeeded);
    device.vault.seed(takenAt: t0);
    await c.lock.createPin(_pin);
    expect(c.lockState.phase, LockPhase.unavailable);
    expect(device.vault.length, 1);
    expect(device.storedBook(), isNull);
    expect(device.keys.hasKey, isFalse);
  });

  test('a passcode file that cannot be read is a problem, not a first run; '
      'reading again recovers', () async {
    await setUpAndRestart();
    final before = device.store.documents[DocumentNames.passcodes];
    device.store.failingReads.add(DocumentNames.passcodes);
    final c = await device.start();
    expect(c.lockState.phase, LockPhase.unavailable);

    await c.lock.createPin('9999');
    expect(device.store.documents[DocumentNames.passcodes], before);

    expect(await c.lock.retryLoad(), isFalse);
    expect(c.lockState.phase, LockPhase.unavailable);

    device.store.failingReads.clear();
    expect(await c.lock.retryLoad(), isTrue);
    expect(c.lockState.phase, LockPhase.locked);
    expect(await c.lock.unlock(PasscodeKind.pin, _pin), UnlockOutcome.unlocked);
  });

  test('from the problem state, deleting everything leads to set-up', () async {
    device.vault.seed(takenAt: t0);
    final c = await device.start();
    expect(c.lockState.phase, LockPhase.unavailable);
    await c.lock.resetEverything();
    expect(c.lockState.phase, LockPhase.setupNeeded);
    expect(device.vault.length, 0);
    await c.lock.createPin(_pin);
    expect(c.lockState.phase, LockPhase.unlocked);
  });

  test('createPin does nothing once a PIN exists', () async {
    final c = await setUpAndRestart();
    final before = device.store.documents[DocumentNames.passcodes];
    await c.lock.createPin('9999');
    expect(c.lockState.phase, LockPhase.locked);
    expect(device.store.documents[DocumentNames.passcodes], before);
  });

  test(
    'a restart from the same disk starts locked, and the PIN opens it',
    () async {
      final first = await device.start();
      await first.lock.createPin(_pin);
      final keyBytes = await device.keys.key!.extractBytes();

      final c = await device.start();
      expect(c.lockState.phase, LockPhase.locked);
      expect(c.lockState.kinds, {PasscodeKind.pin});
      expect(device.keys.hasKey, isFalse);

      expect(
        await c.lock.unlock(PasscodeKind.pin, _pin),
        UnlockOutcome.unlocked,
      );
      expect(c.lockState.phase, LockPhase.unlocked);
      expect(await device.keys.key!.extractBytes(), keyBytes);
    },
  );

  test('a wrong PIN is counted, and the count is saved', () async {
    final c = await setUpAndRestart();
    expect(await c.lock.unlock(PasscodeKind.pin, '0000'), UnlockOutcome.wrong);
    expect(c.lockState.phase, LockPhase.locked);
    expect(c.lockState.lockout.failedAttempts, 1);
    expect(device.keys.hasKey, isFalse);
    expect(device.storedLockout(), {
      'failedAttempts': 1,
      'lastFailureAtMs': t0.millisecondsSinceEpoch,
    });

    // A restart does not hand out a fresh set of tries.
    final again = await device.start();
    expect(again.lockState.lockout.failedAttempts, 1);
  });

  test('after the free attempts even the right PIN waits until the delay has passed', () async {
    final c = await setUpAndRestart();
    // The free attempts, and the one after them, are all answered.
    for (var i = 1; i <= LockoutPolicy.freeAttempts + 1; i++) {
      expect(
        await c.lock.unlock(PasscodeKind.pin, '0000'),
        UnlockOutcome.wrong,
        reason: 'attempt $i',
      );
    }
    const failures = LockoutPolicy.freeAttempts + 1;
    final delay = LockoutPolicy.delayAfter(failures);
    expect(delay, greaterThan(Duration.zero));
    expect(c.lock.waitRemaining(), delay);

    expect(await c.lock.unlock(PasscodeKind.pin, _pin), UnlockOutcome.mustWait);
    expect(c.lockState.phase, LockPhase.locked);
    // A refused attempt is not another failure.
    expect(c.lockState.lockout.failedAttempts, failures);

    device.clock.advance(delay - const Duration(seconds: 1));
    expect(await c.lock.unlock(PasscodeKind.pin, _pin), UnlockOutcome.mustWait);

    // The wait holds across a restart too.
    final restarted = await device.start();
    expect(
      await restarted.lock.unlock(PasscodeKind.pin, _pin),
      UnlockOutcome.mustWait,
    );

    device.clock.advance(const Duration(seconds: 1));
    expect(await c.lock.unlock(PasscodeKind.pin, _pin), UnlockOutcome.unlocked);
    expect(c.lockState.lockout, LockoutState.clear);
    expect(device.storedLockout(), {'failedAttempts': 0});
  });

  test('changePin: a wrong current PIN changes nothing', () async {
    final c = await device.start();
    await c.lock.createPin(_pin);
    final before = device.store.documents[DocumentNames.passcodes];
    expect(await c.lock.changePin(currentPin: '9999', newPin: '5678'), isFalse);
    expect(device.store.documents[DocumentNames.passcodes], before);
  });

  test(
    'changePin: the old PIN stops working, the new one opens the same key',
    () async {
      final first = await device.start();
      await first.lock.createPin(_pin);
      final keyBytes = await device.keys.key!.extractBytes();
      expect(
        await first.lock.changePin(currentPin: _pin, newPin: '5678'),
        isTrue,
      );

      final c = await device.start();
      expect(await c.lock.unlock(PasscodeKind.pin, _pin), UnlockOutcome.wrong);
      expect(
        await c.lock.unlock(PasscodeKind.pin, '5678'),
        UnlockOutcome.unlocked,
      );
      expect(await device.keys.key!.extractBytes(), keyBytes);
    },
  );

  test(
    'setPattern adds a pattern that opens the app with the same key',
    () async {
      final first = await device.start();
      await first.lock.createPin(_pin);
      final keyBytes = await device.keys.key!.extractBytes();
      expect(
        await first.lock.setPattern(currentPin: '0000', dots: _dots),
        isFalse,
      );
      expect(first.lockState.kinds, {PasscodeKind.pin});
      expect(
        await first.lock.setPattern(currentPin: _pin, dots: _dots),
        isTrue,
      );
      expect(first.lockState.kinds, {PasscodeKind.pin, PasscodeKind.pattern});

      final c = await device.start();
      expect(c.lockState.kinds, {PasscodeKind.pin, PasscodeKind.pattern});
      // The kind is part of the secret: the same text as a PIN does not open.
      expect(
        await c.lock.unlock(PasscodeKind.pin, PatternRules.encode(_dots)),
        UnlockOutcome.wrong,
      );
      expect(
        await c.lock.unlock(PasscodeKind.pattern, PatternRules.encode(_dots)),
        UnlockOutcome.unlocked,
      );
      expect(await device.keys.key!.extractBytes(), keyBytes);
    },
  );

  test('removePattern takes the pattern away and keeps the PIN', () async {
    final first = await device.start();
    await first.lock.createPin(_pin);
    await first.lock.setPattern(currentPin: _pin, dots: _dots);
    await first.lock.removePattern();
    expect(first.lockState.kinds, {PasscodeKind.pin});
    expect(device.storedBook()!.kinds, {PasscodeKind.pin});

    final c = await device.start();
    expect(
      await c.lock.unlock(PasscodeKind.pattern, PatternRules.encode(_dots)),
      UnlockOutcome.wrong,
    );
    expect(await c.lock.unlock(PasscodeKind.pin, _pin), UnlockOutcome.unlocked);
  });

  test('removePattern does nothing while locked', () async {
    final first = await device.start();
    await first.lock.createPin(_pin);
    await first.lock.setPattern(currentPin: _pin, dots: _dots);
    final c = await device.start();
    await c.lock.removePattern();
    expect(c.lockState.kinds, {PasscodeKind.pin, PasscodeKind.pattern});
    expect(device.storedBook()!.kinds, {
      PasscodeKind.pin,
      PasscodeKind.pattern,
    });
  });

  test('verifyPin checks without counting or changing anything', () async {
    final c = await setUpAndRestart();
    final writes = device.store.writeLog.length;
    expect(await c.lock.verifyPin(_pin), isTrue);
    expect(await c.lock.verifyPin('0000'), isFalse);
    expect(c.lockState.phase, LockPhase.locked);
    expect(c.lockState.lockout, LockoutState.clear);
    expect(device.store.writeLog, hasLength(writes));
    expect(device.keys.hasKey, isFalse);
  });

  test('lock keeps the key while a capture session runs', () async {
    final c = await device.start();
    await c.lock.createPin(_pin);
    await device.capture.start(const CaptureConfig());
    c.lock.lock();
    expect(c.lockState.phase, LockPhase.locked);
    expect(device.keys.hasKey, isTrue);
  });

  test('lock forgets the key when no session runs', () async {
    final c = await device.start();
    await c.lock.createPin(_pin);
    c.lock.lock();
    expect(c.lockState.phase, LockPhase.locked);
    expect(device.keys.hasKey, isFalse);
    expect(await c.lock.unlock(PasscodeKind.pin, _pin), UnlockOutcome.unlocked);
    expect(device.keys.hasKey, isTrue);
  });

  test(
    'a wait after a clock set back counts down from then, and is saved',
    () async {
      final c = await setUpAndRestart();
      for (var i = 0; i <= LockoutPolicy.freeAttempts; i++) {
        await c.lock.unlock(PasscodeKind.pin, '0000');
      }
      expect(c.lock.waitRemaining(), const Duration(seconds: 30));

      device.clock.now = t0.subtract(const Duration(hours: 2));
      expect(c.lock.waitRemaining(), const Duration(seconds: 30));
      await Future<void>.delayed(Duration.zero);
      expect(c.lockState.lockout.lastFailureAt, device.clock.now);
      expect(
        device.storedLockout()!['lastFailureAtMs'],
        device.clock.now.millisecondsSinceEpoch,
      );

      device.clock.advance(const Duration(seconds: 31));
      expect(c.lock.waitRemaining(), Duration.zero);
      expect(
        await c.lock.unlock(PasscodeKind.pin, _pin),
        UnlockOutcome.unlocked,
      );
    },
  );

  group('unlockWithBiometric', () {
    Future<ProviderContainer> locked({
      required bool capability,
      required bool setting,
      required bool gate,
    }) {
      device
        ..capabilities = capability
            ? PlatformCapabilities.android
            : PlatformCapabilities.desktop
        ..settings = AuditSettings(biometricUnlock: setting);
      device.biometric.available = gate;
      return setUpAndRestart();
    }

    test(
      'opens the app when platform, setting and sensor allow, without a key',
      () async {
        final c = await locked(capability: true, setting: true, gate: true);
        expect(c.lock.biometricOffered, isTrue);
        expect(
          await c.lock.unlockWithBiometric('open'),
          UnlockOutcome.unlocked,
        );
        expect(c.lockState.phase, LockPhase.unlocked);
        expect(device.biometric.prompts, 1);
        expect(device.keys.hasKey, isFalse);
      },
    );

    for (final (capability, setting, gate) in [
      (false, true, true),
      (true, false, true),
      (true, true, false),
    ]) {
      test(
        'is unavailable with capability $capability, setting $setting, sensor $gate',
        () async {
          final c = await locked(
            capability: capability,
            setting: setting,
            gate: gate,
          );
          expect(
            await c.lock.unlockWithBiometric('open'),
            UnlockOutcome.unavailable,
          );
          expect(c.lockState.phase, LockPhase.locked);
          if (!capability || !setting) expect(device.biometric.prompts, 0);
        },
      );
    }

    test('a failed check keeps the app locked', () async {
      final c = await locked(capability: true, setting: true, gate: true);
      device.biometric.outcome = BiometricOutcome.failed;
      expect(
        await c.lock.unlockWithBiometric('open'),
        UnlockOutcome.unavailable,
      );
      expect(c.lockState.phase, LockPhase.locked);
    });
  });

  test('resetEverything stops capture, empties the vault and forgets the passcodes', () async {
    final first = await device.start();
    await first.lock.createPin(_pin);
    await device.capture.start(const CaptureConfig());
    device.vault
      ..seed(takenAt: t0)
      ..seed(takenAt: t0.add(const Duration(seconds: 30)));
    first.lock.lock();
    expect(
      await first.lock.unlock(PasscodeKind.pin, '0000'),
      UnlockOutcome.wrong,
    );
    expect(first.lockState.lockout.failedAttempts, 1);

    await first.lock.resetEverything();
    expect(device.capture.status.isRunning, isFalse);
    expect(device.capture.status.lastStop?.reason, CaptureStopReason.user);
    expect(device.vault.length, 0);
    expect(
      device.store.documents.containsKey(DocumentNames.passcodes),
      isFalse,
    );
    expect(device.storedLockout(), {'failedAttempts': 0});
    expect(device.keys.hasKey, isFalse);
    expect(first.lockState.phase, LockPhase.setupNeeded);
    expect(first.lockState.kinds, isEmpty);
    expect(first.lockState.lockout, LockoutState.clear);

    final c = await device.start();
    expect(c.lockState.phase, LockPhase.setupNeeded);
  });

  test(
    'a passcode write that fails during createPin throws and changes nothing',
    () async {
      final c = await device.start();
      device.store.failNextWriteWith = StateError('disk full');
      await expectLater(c.lock.createPin(_pin), throwsStateError);
      expect(c.lockState.phase, LockPhase.setupNeeded);
      expect(device.keys.hasKey, isFalse);
      expect(
        device.store.documents.containsKey(DocumentNames.passcodes),
        isFalse,
      );

      // Trying again works.
      await c.lock.createPin(_pin);
      expect(c.lockState.phase, LockPhase.unlocked);
    },
  );
}
