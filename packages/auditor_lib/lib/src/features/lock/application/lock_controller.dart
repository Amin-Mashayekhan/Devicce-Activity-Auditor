import 'dart:async';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/logging/app_log.dart';
import 'package:auditor_lib/src/core/platform/capture_vault.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/platform/system_services.dart';
import 'package:auditor_lib/src/features/lock/data/lock_repository.dart';
import 'package:auditor_lib/src/features/lock/domain/passcode_book.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum LockPhase {
  /// No PIN exists yet: the app has not been set up.
  setupNeeded,
  locked,
  unlocked,

  /// The passcode file cannot be read, or it is missing while captures are
  /// stored. Nothing opens. The user may try again, or delete everything
  /// and start over; nothing is deleted without that choice.
  unavailable,
}

@immutable
class LockState {
  const LockState({
    required this.phase,
    this.kinds = const {},
    this.lockout = LockoutState.clear,
  });

  final LockPhase phase;

  /// The passcode kinds the user has set.
  final Set<PasscodeKind> kinds;

  final LockoutState lockout;

  bool get isUnlocked => phase == LockPhase.unlocked;

  LockState copyWith({
    LockPhase? phase,
    Set<PasscodeKind>? kinds,
    LockoutState? lockout,
  }) => LockState(
    phase: phase ?? this.phase,
    kinds: kinds ?? this.kinds,
    lockout: lockout ?? this.lockout,
  );

  @override
  bool operator ==(Object other) =>
      other is LockState &&
      other.phase == phase &&
      setEquals(other.kinds, kinds) &&
      other.lockout == lockout;

  @override
  int get hashCode =>
      Object.hash(phase, Object.hashAllUnordered(kinds), lockout);
}

enum UnlockOutcome {
  unlocked,
  wrong,

  /// Too many wrong attempts: the user must wait before the next one.
  mustWait,

  /// The fingerprint check is not available or was cancelled.
  unavailable,
}

/// Reads the lock, at start-up and when the user asks to try again.
///
/// When there is no passcode file the vault is asked whether it holds
/// captures. It can only hold some if the passcode file was lost, and then a
/// new PIN must not simply be set: on Android the captures would open with
/// it. The listing happens only when there is no passcode file, which on a
/// normal start means a first run with an empty vault.
Future<LoadedLock> loadLock(
  LockRepository repository,
  CaptureVault vault, {
  AppLog? log,
}) async {
  final loaded = await repository.load();
  if (loaded.unreadable || !loaded.book.isEmpty) return loaded;
  try {
    final records = await vault.list();
    return records.isEmpty ? loaded : loaded.withCapturesWithoutPasscode();
  } on Object catch (e) {
    // createPin asks the vault again and refuses while it holds captures.
    log?.warning('lock', 'could not list the vault: $e');
    return loaded;
  }
}

/// The lock read at start-up. Overridden by `bootstrap`.
final initialLockProvider = Provider<LoadedLock>(
  (ref) =>
      const LoadedLock(book: PasscodeBook.empty, lockout: LockoutState.clear),
);

final lockRepositoryProvider = Provider<LockRepository>(
  (ref) => LockRepository(ref.watch(documentStoreProvider)),
);

/// Owns the lock: whether the app is open, which passcodes exist, and how
/// many wrong attempts were made. The only writer of the passcode document.
///
/// Unlocking with a passcode produces the vault key and puts it in the
/// key holder. Locking closes the screens and forgets the key, unless a
/// capture session is running: that session must go on storing frames, and
/// the key is forgotten when it ends (see `AppCoordinator`).
class LockController extends Notifier<LockState> {
  late PasscodeBook _book;

  @override
  LockState build() {
    final loaded = ref.watch(initialLockProvider);
    _book = loaded.book;
    return LockState(
      phase: phaseFor(loaded),
      kinds: _book.kinds,
      lockout: loaded.lockout,
    );
  }

  /// Where the app starts with what was read from disk.
  static LockPhase phaseFor(LoadedLock loaded) {
    if (loaded.unreadable || loaded.capturesWithoutPasscode) {
      return LockPhase.unavailable;
    }
    return loaded.book.isEmpty ? LockPhase.setupNeeded : LockPhase.locked;
  }

  DateTime get _now => ref.read(clockProvider).now();

  /// How long the user must still wait before another passcode attempt.
  ///
  /// If the clock was set back since the last wrong attempt, the wait starts
  /// again from now and is remembered that way, so that it counts down
  /// instead of lasting until the clock catches up.
  Duration waitRemaining() {
    final now = _now;
    final lockout = LockoutPolicy.reanchored(state.lockout, now);
    if (lockout != state.lockout) {
      // This may run while a widget is built, when the state must not
      // change; so a moment later, from the state as it is then.
      scheduleMicrotask(() {
        final again = LockoutPolicy.reanchored(state.lockout, _now);
        if (again != state.lockout) unawaited(_setLockout(again));
      });
    }
    return LockoutPolicy.remaining(lockout, now);
  }

  /// First set-up: creates the vault key and the PIN slot, then opens the app.
  ///
  /// The slot is on disk before the app opens. If it cannot be written this
  /// throws, and nothing has changed.
  Future<void> createPin(String pin) async {
    assert(PinRules.validate(pin) == null, 'validate the PIN before this');
    if (state.phase != LockPhase.setupNeeded) return;
    // A new PIN starts with an empty vault. Captures can only be here if the
    // passcode file was lost. A new PIN must not open them (on Android it
    // would), and they must not vanish without the user's say: the problem
    // screen takes over, where the user chooses.
    final leftovers = await ref.read(captureVaultProvider).list();
    if (leftovers.isNotEmpty) {
      state = const LockState(phase: LockPhase.unavailable);
      return;
    }
    final crypto = ref.read(passcodeCryptoProvider);
    final vaultKey = crypto.newVaultKey();
    final slot = await crypto.seal(
      secret: passcodeSecret(PasscodeKind.pin, pin),
      vaultKey: vaultKey,
    );
    final book = PasscodeBook({PasscodeKind.pin: slot});
    await ref.read(lockRepositoryProvider).saveBook(book);
    _book = book;
    ref.read(vaultKeyHolderProvider).set(vaultKey);
    state = LockState(phase: LockPhase.unlocked, kinds: book.kinds);
  }

  Future<UnlockOutcome> unlock(PasscodeKind kind, String value) async {
    if (state.phase != LockPhase.locked) return UnlockOutcome.unlocked;
    if (waitRemaining() > Duration.zero) return UnlockOutcome.mustWait;
    final vaultKey = await _open(kind, value);
    if (vaultKey == null) {
      await _setLockout(LockoutPolicy.onFailure(state.lockout, _now));
      return UnlockOutcome.wrong;
    }
    ref.read(vaultKeyHolderProvider).set(vaultKey);
    state = state.copyWith(phase: LockPhase.unlocked);
    await _setLockout(LockoutState.clear);
    return UnlockOutcome.unlocked;
  }

  /// Opens the app with the fingerprint, where the platform and the user's
  /// setting allow it. It does not produce the vault key; on the platforms
  /// that offer it the captures are protected by the system's keystore.
  Future<UnlockOutcome> unlockWithBiometric(String reason) async {
    if (state.phase != LockPhase.locked) return UnlockOutcome.unlocked;
    if (!biometricOffered) return UnlockOutcome.unavailable;
    if (waitRemaining() > Duration.zero) return UnlockOutcome.mustWait;
    final outcome = await ref.read(biometricGateProvider).authenticate(reason);
    if (outcome != BiometricOutcome.success) return UnlockOutcome.unavailable;
    if (state.phase != LockPhase.locked) return UnlockOutcome.unlocked;
    state = state.copyWith(phase: LockPhase.unlocked);
    await _setLockout(LockoutState.clear);
    return UnlockOutcome.unlocked;
  }

  /// Whether the lock screen shows the fingerprint button.
  bool get biometricOffered =>
      ref.read(platformCapabilitiesProvider).biometric &&
      ref.read(settingsControllerProvider).biometricUnlock;

  /// Closes the app. The vault key stays in memory only while a capture
  /// session runs; otherwise it is forgotten, and the next unlock with a
  /// passcode derives it again.
  void lock() {
    if (state.phase != LockPhase.unlocked) return;
    state = state.copyWith(phase: LockPhase.locked);
    if (!ref.read(screenCaptureServiceProvider).status.isRunning) {
      ref.read(vaultKeyHolderProvider).clear();
    }
  }

  /// Reads the passcode file again, for the problem screen's "try again".
  /// True when the problem is gone.
  Future<bool> retryLoad() async {
    if (state.phase != LockPhase.unavailable) return true;
    final loaded = await loadLock(
      ref.read(lockRepositoryProvider),
      ref.read(captureVaultProvider),
      log: ref.read(appLogProvider),
    );
    _book = loaded.book;
    state = LockState(
      phase: phaseFor(loaded),
      kinds: _book.kinds,
      lockout: loaded.lockout,
    );
    return state.phase != LockPhase.unavailable;
  }

  /// Replaces the PIN. False when [currentPin] is wrong.
  Future<bool> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    assert(PinRules.validate(newPin) == null, 'validate the PIN before this');
    final vaultKey = await _open(PasscodeKind.pin, currentPin);
    if (vaultKey == null) return false;
    await _storeSlot(PasscodeKind.pin, newPin, vaultKey);
    return true;
  }

  /// Adds or replaces the pattern. False when [currentPin] is wrong.
  Future<bool> setPattern({
    required String currentPin,
    required List<int> dots,
  }) async {
    assert(PatternRules.validate(dots) == null, 'validate the pattern first');
    final vaultKey = await _open(PasscodeKind.pin, currentPin);
    if (vaultKey == null) return false;
    await _storeSlot(PasscodeKind.pattern, PatternRules.encode(dots), vaultKey);
    return true;
  }

  Future<void> removePattern() async {
    if (!state.isUnlocked || !_book.has(PasscodeKind.pattern)) return;
    final book = _book.without(PasscodeKind.pattern);
    await ref.read(lockRepositoryProvider).saveBook(book);
    _book = book;
    state = state.copyWith(kinds: book.kinds);
  }

  /// Checks a PIN without changing anything. Used to confirm the user before
  /// a change to the lock itself.
  Future<bool> verifyPin(String pin) async =>
      await _open(PasscodeKind.pin, pin) != null;

  /// The way out of a forgotten PIN: every capture is deleted, then the
  /// passcodes. There is no other way, because the key that opens the
  /// captures exists only wrapped by the passcodes.
  ///
  /// Captures go first. If the app is closed in the middle, the passcodes are
  /// still there and the app stays locked, instead of opening on old captures
  /// with a new PIN.
  Future<void> resetEverything() async {
    await ref.read(screenCaptureServiceProvider).stop();
    final vault = ref.read(captureVaultProvider);
    final records = await vault.list();
    await vault.delete(records.map((r) => r.id));
    final repository = ref.read(lockRepositoryProvider);
    await repository.deleteBook();
    await repository.saveLockout(LockoutState.clear);
    ref.read(vaultKeyHolderProvider).clear();
    _book = PasscodeBook.empty;
    state = const LockState(phase: LockPhase.setupNeeded);
  }

  Future<Uint8List?> _open(PasscodeKind kind, String value) async {
    final slot = _book.slots[kind];
    if (slot == null) return null;
    return await ref
        .read(passcodeCryptoProvider)
        .open(slot, passcodeSecret(kind, value));
  }

  Future<void> _storeSlot(
    PasscodeKind kind,
    String value,
    Uint8List vaultKey,
  ) async {
    final slot = await ref
        .read(passcodeCryptoProvider)
        .seal(secret: passcodeSecret(kind, value), vaultKey: vaultKey);
    final book = _book.withSlot(kind, slot);
    await ref.read(lockRepositoryProvider).saveBook(book);
    _book = book;
    state = state.copyWith(kinds: book.kinds);
  }

  Future<void> _setLockout(LockoutState lockout) async {
    if (lockout == state.lockout) return;
    state = state.copyWith(lockout: lockout);
    try {
      await ref.read(lockRepositoryProvider).saveLockout(lockout);
    } on Object catch (e) {
      // The count still applies for this run.
      ref.read(appLogProvider).warning('lock', 'attempt count not saved: $e');
    }
  }
}

final lockControllerProvider = NotifierProvider<LockController, LockState>(
  LockController.new,
);
