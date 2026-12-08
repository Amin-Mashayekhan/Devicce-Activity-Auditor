import 'package:auditor_lib/auditor_lib.dart';
import 'package:flutter/services.dart';

/// Marks the app's window on Windows while capture is on: the title gets a
/// dot in front, which also shows in the taskbar when the window is
/// minimised. The native part sets it (`windows/runner/flutter_window.cpp`),
/// because Flutter does not pass the app's title on to a Windows window.
class WindowTitleIndicator implements CaptureIndicator {
  const WindowTitleIndicator();

  static const MethodChannel _channel = MethodChannel('device_auditor/desktop');

  @override
  Future<void> setCapturing(bool capturing) async {
    try {
      await _channel.invokeMethod<void>('setCapturing', {
        'capturing': capturing,
      });
    } on PlatformException {
      // The home screen still says that capture is on.
    } on MissingPluginException {
      // The same, in an app built without the native part.
    }
  }
}
