// Runs inside the built desktop app and takes real pictures of the screen
// through the real native part. Each picture is held in memory for the
// checks and then dropped; nothing is stored.
//
//   flutter run -d windows -t integration_test/desktop_capture_test.dart
//
// It needs a desktop session with a screen, so it is run by hand and not by
// the hosted checks.

import 'dart:io';

import 'package:auditor_lib/auditor_lib.dart';
import 'package:device_auditor/src/platform/desktop/desktop_frame_grabber.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

void main() {
  // The binding that runs a test inside the real app, in real time.
  LiveTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the screen is captured at the asked size, repeatedly', (
    tester,
  ) async {
    final base = await Directory.systemTemp.createTemp('daa_grab_it_');
    final scratch = Directory(p.join(base.path, 'grab'));
    final grabber = DesktopFrameGrabber(scratch: scratch);
    addTearDown(() async {
      await grabber.close();
      if (base.existsSync()) await base.delete(recursive: true);
    });

    await grabber.open();
    final full = await grabber.grab(
      const CaptureConfig(quality: 60, scalePercent: 100),
    );
    final half = await grabber.grab(
      const CaptureConfig(quality: 60, scalePercent: 50),
    );

    expect(full.format, ImageFormat.jpeg);
    expect(full.bytes.sublist(0, 2), [0xFF, 0xD8], reason: 'a JPEG file');
    expect(full.width, greaterThan(300));
    expect(full.height, greaterThan(200));
    expect(half.width, (full.width / 2).round());
    expect(half.height, (full.height / 2).round());

    // The size in the answer is the size of the picture itself.
    final decoded = img.decodeJpg(half.bytes)!;
    expect(decoded.width, half.width);
    expect(decoded.height, half.height);

    // A screen that is all one colour would mean nothing was read.
    final colours = <int>{};
    for (var y = 0; y < decoded.height; y += 16) {
      for (var x = 0; x < decoded.width; x += 16) {
        final pixel = decoded.getPixel(x, y);
        colours.add(
          (pixel.r.toInt() << 16) | (pixel.g.toInt() << 8) | pixel.b.toInt(),
        );
      }
    }
    expect(colours.length, greaterThan(1), reason: 'the picture is not blank');

    // A lower quality gives a smaller file for the same screen.
    final rough = await grabber.grab(
      const CaptureConfig(quality: 10, scalePercent: 50),
    );
    expect(rough.bytes.length, lessThan(half.bytes.length));

    // Fast enough to run every few seconds.
    final watch = Stopwatch()..start();
    for (var i = 0; i < 5; i++) {
      await grabber.grab(const CaptureConfig(quality: 60, scalePercent: 50));
    }
    final perPicture = watch.elapsedMilliseconds / 5;
    debugPrint(
      'desktop capture: ${full.width}x${full.height} screen, '
      '${half.bytes.length} bytes at 50%, '
      '${perPicture.toStringAsFixed(0)} ms per picture',
    );
    expect(perPicture, lessThan(2000));

    // Nothing was written to disk on the way (Windows never does; the tools
    // of the other systems delete their file at once).
    expect(
      scratch.existsSync() ? scratch.listSync() : const <FileSystemEntity>[],
      isEmpty,
    );
  });
}
