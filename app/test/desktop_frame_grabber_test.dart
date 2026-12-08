// The Dart half of screen capture on Windows, with the native half played
// by the test. The real native half is exercised by
// integration_test/desktop_capture_test.dart, which needs the built app.
@TestOn('windows')
library;

import 'dart:io';

import 'package:auditor_lib/auditor_lib.dart';
import 'package:device_auditor/src/platform/desktop/desktop_frame_grabber.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _channel = MethodChannel('device_auditor/desktop');
const _config = CaptureConfig(quality: 60, scalePercent: 50);

Matcher _fails(FrameGrabProblem problem) => throwsA(
  isA<FrameGrabException>().having((e) => e.problem, 'problem', problem),
);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  late Directory base;
  late DesktopFrameGrabber grabber;
  late List<MethodCall> calls;

  void answerWith(Object? Function(MethodCall call) answer) {
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return answer(call);
    });
  }

  setUp(() async {
    calls = [];
    base = await Directory.systemTemp.createTemp('daa_grab_');
    grabber = DesktopFrameGrabber(
      scratch: Directory(p.join(base.path, 'grab')),
    );
  });

  tearDown(() async {
    await grabber.close();
    messenger.setMockMethodCallHandler(_channel, null);
    if (base.existsSync()) await base.delete(recursive: true);
  });

  test('grab before open is refused', () async {
    await expectLater(grabber.grab(_config), _fails(FrameGrabProblem.failed));
  });

  test('open fails when the native part is not there', () async {
    // No handler at all: what an app built without the native part gives.
    await expectLater(grabber.open(), _fails(FrameGrabProblem.unsupported));
  });

  test('open fails when the native part does not say yes', () async {
    answerWith((_) => false);
    await expectLater(grabber.open(), _fails(FrameGrabProblem.unsupported));
  });

  test('a picture is asked for with the settings and handed on', () async {
    final jpeg = Uint8List.fromList([0xFF, 0xD8, 1, 2, 3]);
    answerWith(
      (call) => call.method == 'available'
          ? true
          : {'width': 960, 'height': 540, 'bytes': jpeg},
    );
    await grabber.open();
    final frame = await grabber.grab(_config);
    expect(calls.map((c) => c.method), ['available', 'grab']);
    expect(calls.last.arguments, {'scalePercent': 50, 'quality': 60});
    expect(frame.bytes, jpeg);
    expect(frame.width, 960);
    expect(frame.height, 540);
    expect(frame.format, ImageFormat.jpeg);
  });

  test('an answer without a picture is a failed grab, not a frame', () async {
    for (final answer in <Object?>[
      null,
      {'width': 10, 'height': 10},
      {'width': 10, 'height': 10, 'bytes': Uint8List(0)},
      {'width': '10', 'height': 10, 'bytes': Uint8List(3)},
    ]) {
      answerWith((call) => call.method == 'available' ? true : answer);
      await grabber.open();
      await expectLater(grabber.grab(_config), _fails(FrameGrabProblem.failed));
    }
  });

  test('an error of the native part is a failed grab', () async {
    answerWith(
      (call) => call.method == 'available'
          ? true
          : throw PlatformException(code: 'failed', message: 'no screen'),
    );
    await grabber.open();
    await expectLater(grabber.grab(_config), _fails(FrameGrabProblem.failed));
  });

  test('after close a grab is refused until it is opened again', () async {
    answerWith(
      (call) => call.method == 'available'
          ? true
          : {'width': 1, 'height': 1, 'bytes': Uint8List(4)},
    );
    await grabber.open();
    await grabber.close();
    await expectLater(grabber.grab(_config), _fails(FrameGrabProblem.failed));
    await grabber.open();
    expect((await grabber.grab(_config)).bytes, hasLength(4));
  });
}
