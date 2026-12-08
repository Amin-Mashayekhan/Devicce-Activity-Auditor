import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/fakes.dart';
import 'package:auditor_lib/l10n/gen/app_localizations.dart';
import 'package:auditor_lib/src/app/auditor_app.dart';
import 'package:auditor_lib/src/core/crypto/passcode_crypto.dart';
import 'package:auditor_lib/src/core/crypto/vault_cipher.dart';
import 'package:auditor_lib/src/core/logging/app_log.dart';
import 'package:auditor_lib/src/core/platform/platform_capabilities.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/platform/system_services.dart';
import 'package:auditor_lib/src/features/lock/application/lock_controller.dart';
import 'package:auditor_lib/src/features/lock/data/lock_repository.dart';
import 'package:auditor_lib/src/features/lock/domain/passcode_book.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

/// A one-pixel PNG, so that widgets which show a capture have real picture
/// bytes to decode.
final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

const String testPin = '2468';

/// What start-up finds when the passcode file cannot be read.
const LoadedLock unreadableLock = LoadedLock(
  book: PasscodeBook.empty,
  lockout: LockoutState.clear,
  unreadable: true,
);

/// What start-up finds when the file is missing but pictures are stored.
const LoadedLock lostPasscodeLock = LoadedLock(
  book: PasscodeBook.empty,
  lockout: LockoutState.clear,
  capturesWithoutPasscode: true,
);

/// The app with every outside service replaced by a fake the test can drive.
class TestApp {
  TestApp({
    PlatformCapabilities capabilities = PlatformCapabilities.android,
    AuditSettings? settings,
    DateTime? now,
    bool withPin = true,
    bool unlocked = true,
    this.language = AppLanguage.english,
    LoadedLock? startupLock,
  }) : now = now ?? DateTime.utc(2027, 1, 15, 8) {
    capture = FakeScreenCaptureService(now: () => this.now);
    final base = settings ?? const AuditSettings();
    final initial = base.copyWith(
      language: language,
      disclosureAcceptedAt: withPin
          ? (base.disclosureAcceptedAt ?? DateTime.utc(2027))
          : base.disclosureAcceptedAt,
    );
    container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(Clock(() => this.now)),
        appLogProvider.overrideWithValue(log),
        platformCapabilitiesProvider.overrideWithValue(capabilities),
        documentStoreProvider.overrideWithValue(documents),
        captureVaultProvider.overrideWithValue(vault),
        screenCaptureServiceProvider.overrideWithValue(capture),
        usageSourceProvider.overrideWithValue(usage),
        biometricGateProvider.overrideWithValue(biometric),
        captureIndicatorProvider.overrideWithValue(indicator),
        vaultKeyHolderProvider.overrideWithValue(keyHolder),
        passcodeCryptoProvider.overrideWithValue(crypto),
        initialSettingsProvider.overrideWithValue(initial),
        if (startupLock != null)
          initialLockProvider.overrideWithValue(startupLock)
        else if (withPin)
          initialLockProvider.overrideWithValue(
            LoadedLock(book: _bookFor(testPin), lockout: LockoutState.clear),
          ),
      ],
    );
    if (withPin && unlocked) {
      // The fake crypto answers at once, so this completes in a microtask;
      // tests that need it done pump once.
      unawaited(
        container
            .read(lockControllerProvider.notifier)
            .unlock(PasscodeKind.pin, testPin),
      );
    }
  }

  DateTime now;
  final AppLanguage language;
  final AppLog log = AppLog();
  final MemoryDocumentStore documents = MemoryDocumentStore();
  final MemoryCaptureVault vault = MemoryCaptureVault();
  late final FakeScreenCaptureService capture;
  final FakeUsageSource usage = FakeUsageSource(
    currentAccess: UsageAccess.denied,
  );
  final FakeBiometricGate biometric = FakeBiometricGate();
  final FakeCaptureIndicator indicator = FakeCaptureIndicator();
  final VaultKeyHolder keyHolder = VaultKeyHolder();
  final FakePasscodeCrypto crypto = FakePasscodeCrypto();
  late final ProviderContainer container;

  static PasscodeBook _bookFor(String pin) => PasscodeBook({
    PasscodeKind.pin: PasscodeSlot(
      salt: Uint8List.fromList(passcodeSecret(PasscodeKind.pin, pin).codeUnits),
      iterations: 1,
      wrappedKey: Uint8List.fromList(List.filled(32, 7)),
    ),
  });

  /// Adds [count] captures, one a minute, the newest [newestAgo] before now.
  void seedCaptures(int count, {Duration newestAgo = Duration.zero}) {
    for (var i = 0; i < count; i++) {
      vault.seed(
        takenAt: now.subtract(newestAgo + Duration(minutes: i)),
        byteSize: 40000 + i,
        width: 648,
        height: 1440,
        bytes: tinyPng,
      );
    }
  }

  /// Puts the file of a set-up app (PIN [testPin]) in the document store.
  Future<void> storePasscodeFile() =>
      LockRepository(documents).saveBook(_bookFor(testPin));

  LockController get lock => container.read(lockControllerProvider.notifier);

  SettingsController get settings =>
      container.read(settingsControllerProvider.notifier);

  /// Shows the whole app in a window of [size] logical pixels.
  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    _live.add(container);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const AuditorApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }
}

final List<ProviderContainer> _live = [];

/// A widget test of the whole app. When the body is done the app is taken
/// down and its containers are disposed, so that the timers of the
/// background wiring are gone before the framework checks for leftovers.
void testApp(
  String description,
  Future<void> Function(WidgetTester tester) body,
) => testWidgets(description, (tester) async {
  try {
    await body(tester);
  } finally {
    await tester.pumpWidget(const SizedBox.shrink());
    for (final container in _live) {
      container.dispose();
    }
    _live.clear();
  }
});

/// The app's texts in the language a test runs in.
AppLocalizations l10nFor(AppLanguage language) =>
    lookupAppLocalizations(Locale(language.code ?? 'en'));

/// Scrolls so that [finder] is in the middle of its list, where a tap is
/// sure to land on it, then lets the frame settle.
Future<void> bringIntoView(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pump();
}

/// Types [pin] on the on-screen pad and confirms it.
Future<void> enterPin(
  WidgetTester tester,
  String pin, {
  AppLanguage language = AppLanguage.english,
}) async {
  final l10n = l10nFor(language);
  for (final unit in pin.codeUnits) {
    final digit = unit - 0x30;
    // The pad shows the language's own digits, as the app formats them.
    final label = NumberFormat('0', l10n.localeName).format(digit);
    final key = find.widgetWithText(FilledButton, label);
    await bringIntoView(tester, key);
    await tester.tap(key);
    await tester.pump();
  }
  final submit = find.bySemanticsLabel(l10n.pinSubmit);
  await bringIntoView(tester, submit);
  await tester.tap(submit);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}
