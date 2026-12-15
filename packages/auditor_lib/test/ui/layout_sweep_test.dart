import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/notices/app_notices.dart';
import 'package:auditor_lib/src/core/platform/screen_capture_service.dart';
import 'package:auditor_lib/src/core/platform/system_services.dart';
import 'package:auditor_lib/src/features/lock/presentation/passcode_change_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

/// Every screen in every language, on a small phone, a common phone and a
/// desktop window, with normal and with large text.
///
/// The test font is wider than the real one, so text that fits here fits on
/// a device. A widget that overflows throws, and the throw fails the test;
/// there is nothing else to assert.
void main() {
  const sizes = [Size(360, 640), Size(390, 844), Size(1280, 800)];
  const scales = [1.0, 1.6];

  for (final language in [
    AppLanguage.english,
    AppLanguage.arabic,
    AppLanguage.persian,
  ]) {
    final l10n = l10nFor(language);
    for (final size in sizes) {
      for (final scale in scales) {
        final where =
            '${language.name} ${size.width.round()}x${size.height.round()} '
            'text x$scale';

        Future<void> tapText(WidgetTester tester, String text) async {
          final finder = find.text(text).last;
          await bringIntoView(tester, finder);
          await tester.tap(finder);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
        }

        testApp('first run fits: $where', (tester) async {
          final app = TestApp(withPin: false, language: language);
          await app.pump(tester, size: size, textScale: scale);
          expect(find.text(l10n.onboardingTitle), findsOneWidget);

          await bringIntoView(tester, find.byType(Checkbox));
          await tester.tap(find.byType(Checkbox));
          await tester.pump();
          await tapText(tester, l10n.actionContinue);
          expect(find.text(l10n.pinCreateTitle), findsOneWidget);

          await enterPin(tester, '123456789012', language: language);
          expect(find.text(l10n.pinConfirmTitle), findsOneWidget);
          await enterPin(tester, '1111', language: language);
          expect(find.text(l10n.pinMismatch), findsOneWidget);
        });

        testApp('lock screen fits: $where', (tester) async {
          final app = TestApp(unlocked: false, language: language);
          await app.pump(tester, size: size, textScale: scale);
          await app.lock.setPattern(currentPin: testPin, dots: [0, 1, 2, 5]);
          app.settings.setBiometricUnlock(true);
          await tester.pump();

          for (var i = 0; i <= LockoutPolicy.freeAttempts; i++) {
            await enterPin(tester, '0000', language: language);
          }
          await tapText(tester, l10n.lockUsePattern);
          expect(find.text(l10n.lockTitlePattern), findsOneWidget);
          await tapText(tester, l10n.lockForgot);
          expect(find.text(l10n.resetTitle), findsOneWidget);
        });

        testApp('main screens fit: $where', (tester) async {
          final app = TestApp(language: language)..seedCaptures(40);
          final t = app.now.subtract(const Duration(hours: 3));
          app.usage
            ..currentAccess = UsageAccess.granted
            ..log = UsageLog(
              events: [
                for (var i = 0; i < 6; i++) ...[
                  UsageEvent(
                    type: UsageEventType.foreground,
                    at: t.add(Duration(minutes: 20 * i)),
                    appId: 'com.example.a_rather_long_application_id.app$i',
                  ),
                  UsageEvent(
                    type: UsageEventType.background,
                    at: t.add(Duration(minutes: 20 * i + 7 + i)),
                    appId: 'com.example.a_rather_long_application_id.app$i',
                  ),
                ],
              ],
              labels: const {
                'com.example.a_rather_long_application_id.app0':
                    'An application with quite a long display name',
              },
            );
          await app.pump(tester, size: size, textScale: scale);

          // Home: idle, running, then stopped by the system with notices.
          expect(find.text(l10n.homeCaptureOff), findsOneWidget);
          await tapText(tester, l10n.homeStart);
          expect(find.text(l10n.homeCaptureOn), findsOneWidget);
          app.capture.endSession(CaptureStopReason.storageFull);
          AppNotice.values.forEach(
            app.container.read(appNoticesProvider.notifier).report,
          );
          await tester.pump();
          await tester.pump();
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -600),
          );
          await tester.pump();

          // Captures and the viewer.
          await tapText(tester, l10n.navCaptures);
          expect(find.textContaining(l10n.galleryToday), findsOneWidget);
          await tester.tap(find.byType(InkWell).first);
          await tester.pumpAndSettle();
          expect(find.byTooltip(l10n.viewerNext), findsOneWidget);
          await tester.tap(find.byTooltip(l10n.actionDelete));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.actionCancel));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();

          // Usage with data, then both windows.
          await tapText(tester, l10n.navUsage);
          expect(find.text(l10n.usageTotalsTitle), findsOneWidget);
          await tapText(tester, l10n.usageWindowTwoDays);
          await tester.drag(
            find.byType(Scrollable).last,
            const Offset(0, -500),
          );
          await tester.pump();

          // Settings, top to bottom.
          await tapText(tester, l10n.navSettings);
          final list = find.byType(Scrollable).last;
          await tapText(tester, l10n.settingsIntervalOther);
          expect(find.text(l10n.settingsIntervalDialogTitle), findsOneWidget);
          await tapText(tester, l10n.actionCancel);
          for (var i = 0; i < 14; i++) {
            await tester.drag(list, const Offset(0, -300));
            await tester.pump();
          }
          await tapText(tester, l10n.settingsReset);
          expect(find.text(l10n.resetBody), findsOneWidget);
          await tapText(tester, l10n.actionCancel);
          await tester.pumpAndSettle();

          // The developer and support page, opened from settings and read to
          // its end.
          final navigator = tester.state<NavigatorState>(
            find.byType(Navigator).first,
          );
          await tapText(tester, l10n.projectOpenTitle);
          await tester.pumpAndSettle();
          expect(find.text(l10n.projectScreenTitle), findsOneWidget);
          await bringIntoView(tester, find.text(l10n.supportCheckNote));
          expect(
            tester.getRect(find.text(l10n.supportCheckNote)).top,
            lessThan(size.height),
          );
          navigator.pop();
          await tester.pumpAndSettle();

          // The two screens that change the lock.
          for (final screen in <Widget>[
            const PinChangeScreen(),
            const PatternSetupScreen(),
          ]) {
            final route = MaterialPageRoute<void>(builder: (_) => screen);
            navigator.push(route);
            await tester.pumpAndSettle();
            await enterPin(tester, testPin, language: language);
            await tester.pumpAndSettle();
            navigator.pop();
            await tester.pumpAndSettle();
          }
        });
      }
    }
  }
}
