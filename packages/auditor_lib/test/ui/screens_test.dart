import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/notices/app_notices.dart';
import 'package:auditor_lib/src/core/platform/document_store.dart';
import 'package:auditor_lib/src/core/platform/platform_capabilities.dart';
import 'package:auditor_lib/src/core/platform/screen_capture_service.dart';
import 'package:auditor_lib/src/core/platform/system_services.dart';
import 'package:auditor_lib/src/features/about/domain/project_info.dart';
import 'package:auditor_lib/src/features/gallery/presentation/viewer_screen.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  final l10n = l10nFor(AppLanguage.english);
  // The label of a tile, whatever its time.
  final captureLabel = RegExp(
    '^${RegExp.escape(l10n.captureSemantics('@').split('@').first)}',
  );

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  group('home', () {
    testApp('Start asks the platform and shows the session; Stop ends it', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester);
      expect(app.capture.status.isRunning, isFalse);

      await tester.tap(find.text(l10n.homeStart));
      await tester.pump();
      await tester.pump();
      expect(app.capture.status.isRunning, isTrue);
      expect(find.text(l10n.homeCaptureOn), findsOneWidget);
      expect(app.capture.configs.single.intervalSeconds, 30);
      expect(app.indicator.states.last, isTrue);

      app.capture.frameStored();
      await tester.pump();
      expect(find.text(l10n.homeSessionCount(1)), findsOneWidget);

      await tester.tap(find.text(l10n.homeStop));
      await tester.pump();
      await tester.pump();
      expect(app.capture.status.isRunning, isFalse);
      expect(find.text(l10n.homeCaptureOff), findsOneWidget);
      expect(app.indicator.states.last, isFalse);
      // A stop the user asked for needs no explanation.
      expect(find.text(l10n.actionDismiss), findsNothing);
    });

    testApp('a refused permission is said plainly and nothing runs', (
      tester,
    ) async {
      final app = TestApp();
      app.capture.nextStartOutcome = CaptureStartOutcome.consentDenied;
      await app.pump(tester);

      await tester.tap(find.text(l10n.homeStart));
      await tester.pump();
      await tester.pump();
      expect(find.text(l10n.startDeniedAndroid), findsOneWidget);
      expect(app.capture.status.isRunning, isFalse);
    });

    testApp('a session the system ended is explained until dismissed', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester);
      await tester.tap(find.text(l10n.homeStart));
      await tester.pump();
      app.capture.endSession(CaptureStopReason.system);
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('ended by the system'), findsOneWidget);
      expect(find.text(l10n.homeCaptureOff), findsOneWidget);

      await tester.tap(find.text(l10n.actionDismiss));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('ended by the system'), findsNothing);
    });

    testApp('a background failure shows as a notice the user can dismiss', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester);
      app.container
          .read(appNoticesProvider.notifier)
          .report(AppNotice.settingsNotSaved);
      await tester.pump();
      expect(find.text(l10n.noticeSettingsNotSaved), findsOneWidget);

      await tester.tap(find.text(l10n.actionDismiss));
      await tester.pump();
      expect(find.text(l10n.noticeSettingsNotSaved), findsNothing);
    });

    testApp('a platform that cannot capture offers no Start button', (
      tester,
    ) async {
      final app = TestApp(
        capabilities: const PlatformCapabilities(
          captureKind: CaptureKind.none,
          usageTimeline: false,
          biometric: false,
          deletesWhileClosed: false,
        ),
      );
      await app.pump(tester);
      expect(find.text(l10n.homeNoCapture), findsOneWidget);
      expect(find.text(l10n.homeStart), findsNothing);
    });

    testApp('the lock button closes the app at once', (tester) async {
      final app = TestApp();
      await app.pump(tester);
      await tester.tap(find.byTooltip(l10n.homeLockNow));
      await tester.pump();
      expect(find.text(l10n.lockTitlePin), findsOneWidget);
    });
  });

  group('navigation', () {
    testApp('the usage screen is listed only where the platform has it', (
      tester,
    ) async {
      final desktop = TestApp(capabilities: PlatformCapabilities.desktop);
      await desktop.pump(tester);
      expect(find.text(l10n.navUsage), findsNothing);
      expect(find.text(l10n.navCaptures), findsOneWidget);
    });

    testApp('a wide window uses a rail, a phone a bottom bar', (tester) async {
      final phone = TestApp();
      await phone.pump(tester);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });

    testApp('wide', (tester) async {
      final wide = TestApp();
      await wide.pump(tester, size: const Size(1280, 800));
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });
  });

  group('captures', () {
    testApp('says so when there are none', (tester) async {
      final app = TestApp();
      await app.pump(tester);
      await openTab(tester, l10n.navCaptures);
      expect(find.text(l10n.galleryEmptyTitle), findsOneWidget);
    });

    testApp('lists what is stored, grouped by day', (tester) async {
      final app = TestApp()..seedCaptures(3);
      await app.pump(tester);
      await openTab(tester, l10n.navCaptures);

      expect(find.textContaining(l10n.galleryToday), findsOneWidget);
      expect(find.bySemanticsLabel(captureLabel), findsNWidgets(3));
    });

    testApp('builds only the tiles that fit, however many are stored', (
      tester,
    ) async {
      final app = TestApp()..seedCaptures(5000);
      await app.pump(tester);
      await openTab(tester, l10n.navCaptures);

      final built = find.bySemanticsLabel(captureLabel).evaluate().length;
      expect(built, greaterThan(3));
      expect(built, lessThan(80));
    });

    testApp('one capture can be opened and deleted after a question', (
      tester,
    ) async {
      final app = TestApp()..seedCaptures(3);
      await app.pump(tester);
      await openTab(tester, l10n.navCaptures);

      await tester.tap(find.bySemanticsLabel(captureLabel).first);
      await tester.pumpAndSettle();
      expect(find.byType(ViewerScreen), findsOneWidget);

      await tester.tap(find.byTooltip(l10n.actionDelete));
      await tester.pumpAndSettle();
      expect(find.text(l10n.viewerDeleteConfirm), findsOneWidget);
      await tester.tap(find.text(l10n.actionCancel));
      await tester.pumpAndSettle();
      expect(app.vault.length, 3);

      await tester.tap(find.byTooltip(l10n.actionDelete));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, l10n.actionDelete));
      await tester.pumpAndSettle();
      expect(app.vault.length, 2);
      // The viewer stays open on the neighbour.
      expect(find.byType(ViewerScreen), findsOneWidget);
    });

    testApp('deleting the last capture closes the viewer', (tester) async {
      final app = TestApp()..seedCaptures(1);
      await app.pump(tester);
      await openTab(tester, l10n.navCaptures);
      await tester.tap(find.bySemanticsLabel(captureLabel).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l10n.actionDelete));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, l10n.actionDelete));
      await tester.pumpAndSettle();

      expect(app.vault.length, 0);
      expect(find.byType(ViewerScreen), findsNothing);
      expect(find.text(l10n.galleryEmptyTitle), findsOneWidget);
    });

    testApp('the viewer keeps its capture when a newer one arrives', (
      tester,
    ) async {
      final app = TestApp()
        ..seedCaptures(3, newestAgo: const Duration(minutes: 5));
      await app.pump(tester);
      await openTab(tester, l10n.navCaptures);
      await tester.tap(find.bySemanticsLabel(captureLabel).first);
      await tester.pumpAndSettle();
      final before = tester.widget<AppBar>(find.byType(AppBar).last).title!;
      final titleBefore = (before as Text).data;

      app.vault.seed(takenAt: app.now, bytes: tinyPng);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      final after = tester.widget<AppBar>(find.byType(AppBar).last).title!;
      expect((after as Text).data, titleBefore);
    });

    testApp('Delete all asks first and then empties the vault', (tester) async {
      final app = TestApp()..seedCaptures(4);
      await app.pump(tester);
      await openTab(tester, l10n.navCaptures);

      await tester.tap(find.byTooltip(l10n.galleryDeleteAll));
      await tester.pumpAndSettle();
      expect(find.text(l10n.galleryDeleteAllConfirm(4)), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, l10n.actionDelete));
      await tester.pumpAndSettle();

      expect(app.vault.length, 0);
      expect(find.text(l10n.galleryEmptyTitle), findsOneWidget);
    });
  });

  group('usage', () {
    testApp('explains the missing access and opens the system setting', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester);
      await openTab(tester, l10n.navUsage);

      expect(find.text(l10n.usageAccessTitle), findsOneWidget);
      await tester.tap(find.text(l10n.usageOpenSettings));
      await tester.pump();
      expect(app.usage.openedSettings, 1);

      // Back from the system's settings with access granted: no button to
      // press, the screen asks again by itself.
      app.usage.currentAccess = UsageAccess.granted;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();
      expect(find.text(l10n.usageAccessTitle), findsNothing);
      expect(find.text(l10n.usageEmptyTitle), findsOneWidget);
    });

    testApp('shows totals and sessions with the names of the apps', (
      tester,
    ) async {
      final app = TestApp();
      final t = app.now.subtract(const Duration(hours: 2));
      app.usage
        ..currentAccess = UsageAccess.granted
        ..log = UsageLog(
          events: [
            UsageEvent(type: UsageEventType.foreground, at: t, appId: 'a.b'),
            UsageEvent(
              type: UsageEventType.background,
              at: t.add(const Duration(minutes: 25)),
              appId: 'a.b',
            ),
          ],
          labels: const {'a.b': 'Example Reader'},
        );
      await app.pump(tester);
      await openTab(tester, l10n.navUsage);

      expect(find.text('Example Reader'), findsNWidgets(2));
      expect(find.textContaining('25 min'), findsWidgets);
      expect(find.text(l10n.usageSessions(1)), findsOneWidget);
    });
  });

  group('settings', () {
    Future<void> reveal(WidgetTester tester, Finder finder) async {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pump();
    }

    testApp('a choice is stored and the estimate follows it', (tester) async {
      final app = TestApp();
      await app.pump(tester);
      await openTab(tester, l10n.navSettings);

      String perDay() {
        final row = find.ancestor(
          of: find.text(l10n.estimatePerDay),
          matching: find.byType(Row),
        );
        return tester
            .widgetList<Text>(
              find.descendant(of: row.first, matching: find.byType(Text)),
            )
            .last
            .data!;
      }

      await reveal(tester, find.text(l10n.estimatePerDay));
      final before = perDay();

      final chip = find.widgetWithText(ChoiceChip, '5 s');
      await reveal(tester, chip);
      await tester.tap(chip);
      await tester.pump();
      await tester.pump();
      expect(app.container.read(settingsControllerProvider).intervalSeconds, 5);
      expect(app.documents.documents, contains(DocumentNames.settings));

      await reveal(tester, find.text(l10n.estimatePerDay));
      expect(perDay(), isNot(before));
    });

    testApp('the language changes at once, and Persian reads right to '
        'left', (tester) async {
      final app = TestApp();
      await app.pump(tester);
      await openTab(tester, l10n.navSettings);

      final persian = find.widgetWithText(ChoiceChip, 'فارسی');
      await reveal(tester, persian);
      await tester.tap(persian);
      await tester.pumpAndSettle();

      final fa = l10nFor(AppLanguage.persian);
      expect(find.text(fa.navSettings), findsWidgets);
      expect(
        Directionality.of(tester.element(find.byType(NavigationBar))),
        TextDirection.rtl,
      );
    });

    testApp('Arabic can be chosen and reads right to left', (tester) async {
      final app = TestApp();
      await app.pump(tester);
      await openTab(tester, l10n.navSettings);

      final arabic = find.widgetWithText(ChoiceChip, 'العربية');
      await reveal(tester, arabic);
      await tester.tap(arabic);
      await tester.pumpAndSettle();

      final ar = l10nFor(AppLanguage.arabic);
      expect(ar.localeName, 'ar');
      expect(find.text(ar.navSettings), findsWidgets);
      expect(
        Directionality.of(tester.element(find.byType(NavigationBar))),
        TextDirection.rtl,
      );
    });

    testApp('the PIN is changed only after the current one is given', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester);
      await openTab(tester, l10n.navSettings);
      await reveal(tester, find.text(l10n.settingsChangePin));
      await tester.tap(find.text(l10n.settingsChangePin));
      await tester.pumpAndSettle();

      await enterPin(tester, '0000');
      expect(find.text(l10n.lockWrongPin), findsOneWidget);
      await enterPin(tester, testPin);
      expect(find.text(l10n.newPinTitle), findsOneWidget);
      await enterPin(tester, '97531');
      await enterPin(tester, '97531');
      await tester.pumpAndSettle();

      expect(find.text(l10n.pinChanged), findsOneWidget);
      expect(await app.lock.verifyPin('97531'), isTrue);
      expect(await app.lock.verifyPin(testPin), isFalse);
    });

    testApp('Reset asks, then deletes captures and PIN', (tester) async {
      final app = TestApp()..seedCaptures(2);
      await app.pump(tester);
      await openTab(tester, l10n.navSettings);
      await reveal(tester, find.text(l10n.settingsReset));
      await tester.tap(find.text(l10n.settingsReset));
      await tester.pumpAndSettle();
      expect(find.text(l10n.resetBody), findsOneWidget);

      await tester.tap(find.text(l10n.resetConfirm));
      await tester.pumpAndSettle();
      expect(app.vault.length, 0);
      expect(find.text(l10n.onboardingTitle), findsOneWidget);
    });

    testApp('the diagnostics text holds no app name and no picture', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      final app = TestApp()..seedCaptures(2);
      app.log.info('capture', 'session started');
      await app.pump(tester);
      await openTab(tester, l10n.navSettings);
      await reveal(tester, find.text(l10n.aboutDiagnostics));
      await tester.tap(find.text(l10n.aboutDiagnostics));
      await tester.pumpAndSettle();

      expect(copied, contains('Ayna '));
      expect(copied, contains('stored: 2 captures'));
      expect(copied, contains('session started'));
      expect(copied, isNot(contains('cap1_')));
      expect(find.text(l10n.diagnosticsCopied), findsOneWidget);
    });

    testApp('the developer page shows every way to reach and support them', (
      tester,
    ) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      final app = TestApp();
      await app.pump(tester);
      await openTab(tester, l10n.navSettings);
      await reveal(tester, find.text(l10n.projectOpenTitle));
      await tester.tap(find.text(l10n.projectOpenTitle));
      await tester.pumpAndSettle();

      expect(find.text(l10n.projectScreenTitle), findsOneWidget);
      for (final value in [
        ProjectInfo.authorNameLatin,
        ProjectInfo.authorGithub,
        ProjectInfo.authorTelegram,
        ProjectInfo.authorEmail,
        ProjectInfo.authorPhone,
        ProjectInfo.bankCardGrouped,
        ProjectInfo.usdtAddress,
      ]) {
        await bringIntoView(tester, find.text(value));
        expect(find.text(value), findsOneWidget, reason: value);
      }
      expect(find.text(l10n.projectLicenceNote), findsOneWidget);

      // The card is shown in groups of four and copied without spaces.
      await bringIntoView(tester, find.text(ProjectInfo.bankCardGrouped));
      final cardRow = find.ancestor(
        of: find.text(ProjectInfo.bankCardGrouped),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(
          of: cardRow,
          matching: find.byTooltip(l10n.projectCopy),
        ),
      );
      await tester.pumpAndSettle();
      expect(copied.last, ProjectInfo.bankCard);
      expect(find.text(l10n.projectCopied), findsOneWidget);

      await bringIntoView(tester, find.text(ProjectInfo.usdtAddress));
      final addressRow = find.ancestor(
        of: find.text(ProjectInfo.usdtAddress),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(
          of: addressRow,
          matching: find.byTooltip(l10n.projectCopy),
        ),
      );
      await tester.pumpAndSettle();
      expect(copied.last, ProjectInfo.usdtAddress);
    });

    testApp(
      'in Persian the developer page writes the name in Persian letters',
      (tester) async {
        final fa = l10nFor(AppLanguage.persian);
        final app = TestApp(language: AppLanguage.persian);
        await app.pump(tester);
        await openTab(tester, fa.navSettings);
        await reveal(tester, find.text(fa.projectOpenTitle));
        await tester.tap(find.text(fa.projectOpenTitle));
        await tester.pumpAndSettle();
        expect(find.text(ProjectInfo.authorNameFa), findsOneWidget);
        expect(find.text(ProjectInfo.authorNameLatin), findsNothing);
      },
    );

    testApp('fingerprint is offered only when one is enrolled', (tester) async {
      final app = TestApp();
      await app.pump(tester);
      await openTab(tester, l10n.navSettings);
      await reveal(tester, find.text(l10n.settingsFingerprint));
      expect(find.text(l10n.settingsFingerprintUnavailable), findsOneWidget);
    });

    testApp('the pattern switch is not offered on the desktop', (tester) async {
      final app = TestApp(capabilities: PlatformCapabilities.desktop);
      await app.pump(tester);
      await openTab(tester, l10n.navSettings);
      await reveal(tester, find.text(l10n.settingsChangePin));
      expect(find.text(l10n.settingsPattern), findsNothing);
    });

    testApp('the pattern switch is offered on Android', (tester) async {
      final app = TestApp();
      await app.pump(tester);
      await openTab(tester, l10n.navSettings);
      await reveal(tester, find.text(l10n.settingsPattern));
      expect(find.text(l10n.settingsPattern), findsOneWidget);
    });
  });
}
