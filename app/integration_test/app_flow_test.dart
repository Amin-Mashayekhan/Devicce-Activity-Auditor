// The whole app with the real services of the platform: real files, real
// encryption, real pictures of the screen.
//
//   flutter run -d windows -t integration_test/app_flow_test.dart
//   flutter run -d <android device> -t integration_test/app_flow_test.dart
//
// The result is printed to the console ("All tests passed!"); see
// docs/manual-test-checklist.md for why it is not `flutter test`.
//
// On a desktop everything is kept in a temporary folder that is deleted at
// the end, so the app's own data on the machine is not touched.
//
// On Android the capture service writes to the app's own folder, so the test
// uses it, and refuses to run unless the app is freshly installed. The
// system's two questions (notifications, screen sharing) cannot be answered
// from inside the app; on a test device they are answered beforehand:
//
//   adb shell pm grant app.ayna android.permission.POST_NOTIFICATIONS
//   adb shell appops set app.ayna PROJECT_MEDIA allow
//
// It needs a screen that is on, so it is run by hand.

import 'dart:io';

import 'package:auditor_lib/auditor_lib.dart';
import 'package:device_auditor/src/platform/entry_native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const _pin = '2580';

/// Pumps frames until [condition] holds, for at most [timeout].
Future<void> _until(
  WidgetTester tester,
  bool Function() condition, {
  required String what,
  Duration timeout = const Duration(seconds: 30),
}) async {
  final watch = Stopwatch()..start();
  while (!condition()) {
    if (watch.elapsed > timeout) fail('timed out waiting for: $what');
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Taps [finder] once a tap at its centre would reach it, as a person's
/// would: scrolled into view first, and only when nothing lies on top. On a
/// slow device a page can still be sliding in, or a page that is leaving can
/// still lie on top, long after the test asked for it; a tap sent then is
/// lost.
Future<void> _tap(WidgetTester tester, Finder finder, String what) async {
  var seen = 'nothing found';
  final watch = Stopwatch()..start();
  while (true) {
    if (finder.evaluate().isNotEmpty) {
      await tester.ensureVisible(finder);
      final miss = _missOf(tester, finder);
      if (miss == null) break;
      seen = miss;
    }
    if (watch.elapsed > const Duration(minutes: 1)) {
      fail('a tap would not reach $what; last check: $seen');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.tap(finder);
  await tester.pump();
}

/// Null when a tap on [finder] would land; otherwise why not. It uses the
/// framework's own check, made fatal for the moment of the check, instead
/// of a copy of it.
String? _missOf(WidgetTester tester, Finder finder) {
  final fatal = WidgetController.hitTestWarningShouldBeFatal;
  WidgetController.hitTestWarningShouldBeFatal = true;
  try {
    tester.getCenter(finder, warnIfMissed: true, callee: 'tap');
    return null;
    // With the setting above, a miss is reported as this error; it is the
    // answer to the question, not a fault.
    // ignore: avoid_catching_errors
  } on FlutterError catch (e) {
    final lines = e.message.split('\n');
    return lines.where((l) => l.contains('hit test result')).join(' ') +
        lines.where((l) => l.contains('derived an Offset')).join(' ');
  } finally {
    WidgetController.hitTestWarningShouldBeFatal = fatal;
  }
}

Future<void> _typePin(WidgetTester tester, String pin, String submit) async {
  for (final digit in pin.split('')) {
    await _tap(tester, find.widgetWithText(FilledButton, digit), 'key $digit');
  }
  await _tap(tester, find.bySemanticsLabel(submit), 'the submit key');
}

/// The title of the app's window, asked from the native part (Windows).
Future<String?> _windowTitle() =>
    const MethodChannel('device_auditor/desktop')
        .invokeMethod<String>('windowTitle');

List<File> _captureFiles(Directory support) {
  final folder = Directory(p.join(support.path, 'captures'));
  if (!folder.existsSync()) return const [];
  return folder.listSync().whereType<File>().toList();
}

void main() {
  // The binding that runs a test inside the real app, in real time.
  LiveTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first run, capture, view, stop, lock and unlock', (
    tester,
  ) async {
    final android = Platform.isAndroid;

    // On a phone the test can start before the window has a size, and the
    // test framework's own first frames, drawn into nothing, trip checks of
    // the framework (invisible semantics nodes, a first frame not sent to
    // the engine). The app has not been shown yet at this point, so nothing
    // reported here can come from it: it is logged, not counted.
    while (tester.view.physicalSize.isEmpty) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final early = tester.takeException();
    if (early != null) debugPrint('before the app was shown: $early');

    // The framework's first-frame timing check also fires later under the
    // live binding on Android. It is about the frames the test framework
    // sends, not about the app: that one is dropped, every other error
    // still fails the test.
    final reportError = FlutterError.onError;
    FlutterError.onError = (details) {
      if ('${details.exception}'.contains('debugFrameWasSentToEngine')) return;
      reportError?.call(details);
    };

    final support = android
        ? await getApplicationSupportDirectory()
        : await Directory.systemTemp.createTemp('daa_flow_');
    if (android &&
        (File(p.join(support.path, DocumentNames.passcodes)).existsSync() ||
            _captureFiles(support).isNotEmpty)) {
      fail('this test needs a freshly installed app: it would use its data');
    }
    final services = await buildNativeServices(support);
    final container = await prepareApp(services);
    addTearDown(() async {
      await services.capture.stop();
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      if (!android && support.existsSync()) {
        await support.delete(recursive: true);
      }
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const AuditorApp(),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = lookupAppLocalizations(
      Localizations.localeOf(tester.element(find.byType(Scaffold).first)),
    );

    // First run: nothing but the disclosure, then a PIN typed twice.
    expect(find.text(l10n.homeCaptureOff), findsNothing);
    await tester.ensureVisible(find.byType(Checkbox));
    await _tap(tester, find.byType(Checkbox), 'the consent box');
    await _tap(
      tester,
      find.widgetWithText(FilledButton, l10n.actionContinue),
      'Continue',
    );
    await tester.pumpAndSettle();
    await _typePin(tester, _pin, l10n.pinSubmit);
    await tester.pumpAndSettle();
    await _typePin(tester, _pin, l10n.pinSubmit);
    await _until(
      tester,
      () => find.text(l10n.homeCaptureOff).evaluate().isNotEmpty,
      what: 'the home screen after the PIN is created',
      // Deriving the key is slow in a debug build on an emulator.
      timeout: const Duration(minutes: 3),
    );
    expect(
      File(p.join(support.path, DocumentNames.passcodes)).existsSync(),
      isTrue,
    );
    // The PIN itself is nowhere in what was written. Read as bytes: on
    // Android the folder also holds binary files of the system.
    for (final file in support.listSync().whereType<File>()) {
      expect(
        String.fromCharCodes(file.readAsBytesSync()),
        isNot(contains(_pin)),
        reason: file.path,
      );
    }
    expect(_captureFiles(support), isEmpty, reason: 'nothing before Start');

    // Start: a picture of the screen is stored, sealed.
    await _tap(tester, find.text(l10n.homeStart), 'Start');
    await _until(
      tester,
      () => _captureFiles(support).any((f) => !f.path.endsWith('.tmp')),
      what: 'the first stored capture',
      // On Android a person answers the system's two questions in between,
      // and has to notice them first.
      timeout: const Duration(minutes: 10),
    );
    expect(find.text(l10n.homeCaptureOn), findsOneWidget);
    if (Platform.isWindows) {
      expect(await _windowTitle(), startsWith('● '));
    }
    final stored = _captureFiles(support)
        .firstWhere((f) => !f.path.endsWith('.tmp'));
    final record = CaptureFileName.tryParse(p.basename(stored.path));
    expect(record, isNotNull, reason: 'the file name is the record');
    expect(record!.format, android ? ImageFormat.webp : ImageFormat.jpeg);
    final onDisk = stored.readAsBytesSync();
    expect(record.byteSize, onDisk.length);
    expect(
      String.fromCharCodes(onDisk.sublist(0, 4)),
      android ? 'DAK1' : 'DAA1',
    );
    expect(img.decodeImage(onDisk), isNull, reason: 'no picture on disk');

    // Opened with the key, it is a picture of the stated size that shows
    // something.
    final picture = img.decodeImage(await services.vault.read(record.id))!;
    expect(picture.width, record.width);
    expect(picture.height, record.height);
    final colours = <int>{};
    for (var y = 0; y < picture.height; y += 16) {
      for (var x = 0; x < picture.width; x += 16) {
        final pixel = picture.getPixel(x, y);
        colours.add(
          (pixel.r.toInt() << 16) | (pixel.g.toInt() << 8) | pixel.b.toInt(),
        );
      }
    }
    expect(colours.length, greaterThan(1), reason: 'the picture is not blank');

    // The pictures tab shows it, and the viewer opens it at full size.
    await tester.tap(find.text(l10n.navCaptures).first);
    await _until(
      tester,
      () => find
          .byWidgetPredicate((w) => w is Image && w.image is ResizeImage)
          .evaluate()
          .isNotEmpty,
      what: 'a tile in the pictures tab',
    );
    await tester.tap(
      find.byWidgetPredicate((w) => w is Image && w.image is ResizeImage).first,
      // The tap lands on the ink layer that lies over the picture.
      warnIfMissed: false,
    );
    await _until(
      tester,
      () => tester
          .widgetList<RawImage>(find.byType(RawImage))
          .any((raw) => raw.image?.width == record.width),
      what: 'the decrypted picture in the viewer',
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Stop: the session ends and says so.
    await tester.tap(find.text(l10n.navHome).first);
    await tester.pumpAndSettle();
    await _tap(tester, find.text(l10n.homeStop), 'Stop');
    await _until(
      tester,
      () => find.text(l10n.homeCaptureOff).evaluate().isNotEmpty,
      what: 'capture to be off after Stop',
    );
    final countAfterStop = _captureFiles(support).length;
    if (Platform.isWindows) {
      await _until(tester, () => true, what: 'a frame after Stop');
      expect(await _windowTitle(), isNot(contains('●')));
    }

    // Lock: the app is covered, a wrong PIN keeps it covered, the right one
    // opens it.
    await _tap(tester, find.byTooltip(l10n.homeLockNow), 'Lock now');
    await tester.pumpAndSettle();
    expect(find.text(l10n.homeCaptureOff), findsNothing);
    expect(find.text(l10n.lockTitlePin), findsOneWidget);
    await _typePin(tester, '1111', l10n.pinSubmit);
    await _until(
      tester,
      () => find.textContaining(l10n.lockWrongPin).evaluate().isNotEmpty,
      what: 'the wrong-PIN message',
      timeout: const Duration(minutes: 3),
    );
    expect(find.text(l10n.homeCaptureOff), findsNothing);
    await _typePin(tester, _pin, l10n.pinSubmit);
    await _until(
      tester,
      () => find.text(l10n.homeCaptureOff).evaluate().isNotEmpty,
      what: 'the home screen after the right PIN',
      timeout: const Duration(minutes: 3),
    );
    expect(
      _captureFiles(support).length,
      countAfterStop,
      reason: 'nothing is captured after Stop',
    );
    // That timing check never removes itself, so it would fire again at the
    // next frame report, after the handler is restored, and fail a test whose
    // steps all passed. Frame timings are not needed past this point.
    tester.binding.platformDispatcher.onReportTimings = null;
    FlutterError.onError = reportError;
  });
}
