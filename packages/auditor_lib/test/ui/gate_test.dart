import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/app/app_gate.dart';
import 'package:auditor_lib/src/core/platform/document_store.dart';
import 'package:auditor_lib/src/core/platform/platform_capabilities.dart';
import 'package:auditor_lib/src/core/platform/screen_capture_service.dart';
import 'package:auditor_lib/src/features/capture/application/capture_controller.dart';
import 'package:auditor_lib/src/features/lock/application/lock_controller.dart';
import 'package:auditor_lib/src/features/lock/presentation/pattern_pad.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  final l10n = l10nFor(AppLanguage.english);
  // The start of the "wait" message, whatever the time left.
  final waitText = l10n.lockWait('@').split('@').first;

  Future<void> leaveAndReturn(WidgetTester tester, TestApp app, Duration away) {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    app.now = app.now.add(away);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    return tester.pump();
  }

  group('first run', () {
    testApp('nothing opens before the disclosure is accepted and a PIN '
        'exists', (tester) async {
      final app = TestApp(withPin: false);
      await app.pump(tester);

      expect(find.text(l10n.onboardingTitle), findsOneWidget);
      expect(find.text(l10n.homeStart), findsNothing);

      // The button to go on is dead until the consent line is ticked.
      final button = find.widgetWithText(FilledButton, l10n.actionContinue);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);

      // The app cannot be made to capture from underneath either.
      final outcome = await app.container
          .read(captureControllerProvider.notifier)
          .start();
      expect(outcome, CaptureStartOutcome.locked);
      expect(app.capture.status.isRunning, isFalse);

      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
      expect(find.text(l10n.pinCreateTitle), findsOneWidget);
    });

    testApp('a PIN typed twice opens the app and is stored', (tester) async {
      final app = TestApp(withPin: false);
      await app.pump(tester);
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, l10n.actionContinue));
      await tester.pump();

      await enterPin(tester, '1357');
      expect(find.text(l10n.pinConfirmTitle), findsOneWidget);
      await enterPin(tester, '1358');
      expect(find.text(l10n.pinMismatch), findsOneWidget);
      expect(find.text(l10n.pinCreateTitle), findsOneWidget);
      expect(app.documents.documents, isNot(contains(DocumentNames.passcodes)));

      await enterPin(tester, '1357');
      await enterPin(tester, '1357');
      await tester.pump();

      expect(find.text(l10n.homeCaptureOff), findsOneWidget);
      expect(app.documents.documents, contains(DocumentNames.passcodes));
      expect(
        app.container.read(settingsControllerProvider).disclosureAcceptedAt,
        isNotNull,
      );
      expect(app.keyHolder.hasKey, isTrue);
    });

    testApp('a short PIN cannot be submitted', (tester) async {
      final app = TestApp(withPin: false);
      await app.pump(tester);
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, l10n.actionContinue));
      await tester.pump();

      await enterPin(tester, '123');
      expect(find.text(l10n.pinCreateTitle), findsOneWidget);
      expect(find.text(l10n.pinConfirmTitle), findsNothing);
    });
  });

  group('lock screen', () {
    testApp('covers the app until the right PIN is typed', (tester) async {
      final app = TestApp(unlocked: false);
      await app.pump(tester);

      expect(find.text(l10n.lockTitlePin), findsOneWidget);
      expect(find.text(l10n.homeCaptureOff), findsNothing);
      expect(find.text(l10n.navSettings), findsNothing);

      await enterPin(tester, '0000');
      expect(find.textContaining(l10n.lockWrongPin), findsOneWidget);
      expect(find.text(l10n.homeCaptureOff), findsNothing);

      await enterPin(tester, testPin);
      await tester.pump();
      expect(find.text(l10n.lockTitlePin), findsNothing);
      expect(find.text(l10n.homeCaptureOff), findsOneWidget);
    });

    testApp('too many wrong PINs make the user wait, and the wait ends', (
      tester,
    ) async {
      final app = TestApp(unlocked: false);
      await app.pump(tester);

      for (var i = 0; i <= LockoutPolicy.freeAttempts; i++) {
        await enterPin(tester, '0000');
      }
      final wait = app.lock.waitRemaining();
      expect(wait, greaterThan(Duration.zero));
      expect(find.textContaining(waitText), findsOneWidget);

      // Even the right PIN is not accepted during the wait.
      await enterPin(tester, testPin);
      expect(find.text(l10n.lockTitlePin), findsOneWidget);
      expect(app.lock.state.isUnlocked, isFalse);

      app.now = app.now.add(wait + const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.textContaining(waitText), findsNothing);

      await enterPin(tester, testPin);
      await tester.pump();
      expect(find.text(l10n.homeCaptureOff), findsOneWidget);
    });

    testApp('a forgotten PIN can only be answered by deleting everything', (
      tester,
    ) async {
      final app = TestApp(unlocked: false)..seedCaptures(3);
      await app.pump(tester);

      await tester.tap(find.text(l10n.lockForgot));
      await tester.pump();
      expect(find.text(l10n.resetTitle), findsOneWidget);

      await tester.tap(find.text(l10n.actionCancel));
      await tester.pump();
      expect(find.text(l10n.lockTitlePin), findsOneWidget);
      expect(app.vault.length, 3);

      await tester.tap(find.text(l10n.lockForgot));
      await tester.pump();
      await tester.tap(find.text(l10n.resetConfirm));
      await tester.pump();
      await tester.pump();

      expect(app.vault.length, 0);
      expect(app.documents.documents, isNot(contains(DocumentNames.passcodes)));
      expect(find.text(l10n.onboardingTitle), findsOneWidget);
    });

    testApp('a drawn pattern opens the app once one is set', (tester) async {
      final app = TestApp();
      await app.pump(tester);
      expect(
        await app.lock.setPattern(currentPin: testPin, dots: [0, 1, 2, 5]),
        isTrue,
      );
      app.lock.lock();
      await tester.pump();

      await tester.tap(find.text(l10n.lockUsePattern));
      await tester.pump();
      expect(find.text(l10n.lockTitlePattern), findsOneWidget);

      final pad = tester.getRect(
        find.descendant(
          of: find.byType(PatternPad),
          matching: find.byType(CustomPaint),
        ),
      );
      Offset dot(int index) => Offset(
        pad.left + (index % 3 + 0.5) * pad.width / 3,
        pad.top + (index ~/ 3 + 0.5) * pad.height / 3,
      );

      // A wrong pattern first.
      var gesture = await tester.startGesture(dot(6));
      for (final index in [7, 8, 5]) {
        await gesture.moveTo(dot(index));
        await tester.pump();
      }
      await gesture.up();
      await tester.pump();
      await tester.pump();
      expect(find.textContaining(l10n.lockWrongPattern), findsOneWidget);

      gesture = await tester.startGesture(dot(0));
      for (final index in [1, 2, 5]) {
        await gesture.moveTo(dot(index));
        await tester.pump();
      }
      await gesture.up();
      await tester.pump();
      await tester.pump();
      expect(find.text(l10n.homeCaptureOff), findsOneWidget);
    });
  });

  group('locking by itself', () {
    testApp('locks after being out of sight longer than the setting', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester);
      expect(find.text(l10n.homeCaptureOff), findsOneWidget);

      await leaveAndReturn(tester, app, const Duration(seconds: 10));
      expect(find.text(l10n.homeCaptureOff), findsOneWidget);

      await leaveAndReturn(tester, app, const Duration(seconds: 31));
      expect(find.text(l10n.lockTitlePin), findsOneWidget);
      expect(find.text(l10n.homeCaptureOff), findsNothing);
    });

    testApp('with "immediately" it is locked the moment it is hidden', (
      tester,
    ) async {
      final app = TestApp(settings: const AuditSettings(autoLockSeconds: 0));
      await app.pump(tester);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      expect(app.lock.state.phase, LockPhase.locked);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    });

    testApp('a clock set back while away counts as a long absence', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester);
      await leaveAndReturn(tester, app, const Duration(hours: -2));
      expect(find.text(l10n.lockTitlePin), findsOneWidget);
    });

    testApp('locking does not stop a running capture session', (tester) async {
      final app = TestApp();
      await app.pump(tester);
      await app.container.read(captureControllerProvider.notifier).start();
      await leaveAndReturn(tester, app, const Duration(minutes: 10));

      expect(find.text(l10n.lockTitlePin), findsOneWidget);
      expect(app.capture.status.isRunning, isTrue);
      expect(app.keyHolder.hasKey, isTrue);
    });
  });

  group('passcode problem', () {
    Future<void> settle(WidgetTester tester) async {
      // The retries wait between reads, in fake time.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
    }

    testApp('captures without a passcode file close the whole app', (
      tester,
    ) async {
      final app = TestApp(withPin: false, startupLock: lostPasscodeLock)
        ..seedCaptures(2);
      await app.pump(tester);

      expect(find.text(l10n.passcodeProblemTitle), findsOneWidget);
      expect(find.text(l10n.homeStart), findsNothing);
      expect(find.text(l10n.homeCaptureOff), findsNothing);
      expect(find.text(l10n.onboardingTitle), findsNothing);
      expect(find.text(l10n.navSettings), findsNothing);

      await tester.tap(find.text(l10n.actionRetry));
      await settle(tester);
      expect(find.text(l10n.passcodeProblemStill), findsOneWidget);
      expect(find.text(l10n.passcodeProblemTitle), findsOneWidget);
      expect(app.vault.length, 2);
    });

    testApp('deleting everything needs a second step and then starts over', (
      tester,
    ) async {
      final app = TestApp(withPin: false, startupLock: lostPasscodeLock)
        ..seedCaptures(2);
      await app.pump(tester);

      await tester.tap(find.text(l10n.passcodeProblemReset));
      await tester.pump();
      expect(find.text(l10n.resetTitle), findsOneWidget);
      expect(find.text(l10n.passcodeProblemResetBody), findsOneWidget);
      expect(app.vault.length, 2);

      await tester.tap(find.text(l10n.resetConfirm));
      await tester.pump();
      await tester.pump();

      expect(app.vault.length, 0);
      expect(find.text(l10n.onboardingTitle), findsOneWidget);
      expect(find.text(l10n.passcodeProblemTitle), findsNothing);
    });

    testApp('cancelling the confirmation deletes nothing', (tester) async {
      final app = TestApp(withPin: false, startupLock: lostPasscodeLock)
        ..seedCaptures(2);
      await app.pump(tester);

      await tester.tap(find.text(l10n.passcodeProblemReset));
      await tester.pump();
      await tester.tap(find.text(l10n.actionCancel));
      await tester.pump();

      expect(find.text(l10n.passcodeProblemTitle), findsOneWidget);
      expect(find.text(l10n.resetTitle), findsNothing);
      expect(app.vault.length, 2);
    });

    testApp('an unreadable passcode file is waited out with Try again', (
      tester,
    ) async {
      final app = TestApp(
        withPin: false,
        startupLock: unreadableLock,
        settings: AuditSettings(disclosureAcceptedAt: DateTime.utc(2027)),
      );
      // A PIN set before, whose file now cannot be read.
      app.documents.failingReads.add(DocumentNames.passcodes);
      await app.pump(tester);
      expect(find.text(l10n.passcodeProblemTitle), findsOneWidget);
      expect(find.text(l10n.lockTitlePin), findsNothing);

      await tester.tap(find.text(l10n.actionRetry));
      await settle(tester);
      expect(find.text(l10n.passcodeProblemStill), findsOneWidget);

      // The file is there again; its content is what the app wrote.
      app.documents.failingReads.clear();
      await app.storePasscodeFile();
      await tester.tap(find.text(l10n.actionRetry));
      await settle(tester);

      expect(find.text(l10n.lockTitlePin), findsOneWidget);
      await enterPin(tester, testPin);
      await tester.pump();
      expect(find.text(l10n.homeCaptureOff), findsOneWidget);
    });
  });

  group('cover while inactive', () {
    final cover = find.byKey(AppGate.coverKey);

    testApp('on Android the open app is covered until it is resumed', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester);
      expect(cover, findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(cover, findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(cover, findsNothing);
      expect(find.text(l10n.homeCaptureOff), findsOneWidget);
    });

    testApp('on the desktop nothing is covered', (tester) async {
      final app = TestApp(capabilities: PlatformCapabilities.desktop);
      await app.pump(tester);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(cover, findsNothing);
      expect(find.text(l10n.homeCaptureOff), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(cover, findsNothing);
    });
  });
}
