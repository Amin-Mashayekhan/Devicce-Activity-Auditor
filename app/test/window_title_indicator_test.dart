import 'package:device_auditor/src/platform/desktop/window_title_indicator.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('device_auditor/desktop');

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(_channel, null));

  test('tells the native part when capture starts and stops', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return null;
    });
    const indicator = WindowTitleIndicator();
    await indicator.setCapturing(true);
    await indicator.setCapturing(false);
    expect(calls.map((c) => c.method), ['setCapturing', 'setCapturing']);
    expect(calls.map((c) => c.arguments), [
      {'capturing': true},
      {'capturing': false},
    ]);
  });

  test(
    'a native part that is missing or fails does not break the app',
    () async {
      const indicator = WindowTitleIndicator();
      // No handler: an app built without the native part.
      await indicator.setCapturing(true);
      messenger.setMockMethodCallHandler(
        _channel,
        (_) async => throw PlatformException(code: 'boom'),
      );
      await indicator.setCapturing(true);
    },
  );
}
