import 'dart:io';

import 'package:auditor_lib/auditor_lib.dart';
import 'package:auditor_lib/io.dart';
import 'package:device_auditor/src/platform/android/android_services.dart';
import 'package:device_auditor/src/platform/desktop/desktop_frame_grabber.dart';
import 'package:device_auditor/src/platform/desktop/window_title_indicator.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Start-up on Android and on the desktop systems.
///
/// This is the only place that knows which implementation serves which
/// platform. Everything it builds is handed to the app as one bundle; the
/// screens and the state see interfaces and the capability table.
Future<void> runOnPlatform() async {
  WidgetsFlutterBinding.ensureInitialized();
  await runAuditor(
    await buildNativeServices(await getApplicationSupportDirectory()),
  );
}

/// Builds the services of this platform, with everything the app stores kept
/// under [support]. A test hands in a folder of its own.
Future<PlatformServices> buildNativeServices(Directory support) async {
  final log = AppLog();
  final keyHolder = VaultKeyHolder();
  final documents = FileDocumentStore(support);
  final captures = Directory(p.join(support.path, 'captures'));

  final PlatformServices services;
  if (Platform.isAndroid) {
    // Capture, sealing, the usage record and deletion while the app is
    // closed all live on the native side; see app/android.
    final bridge = AndroidBridge();
    final capture = AndroidCaptureService(bridge, log: log);
    await capture.connect();
    services = PlatformServices(
      capabilities: PlatformCapabilities.android,
      documents: documents,
      vault: AndroidCaptureVault(directory: captures, bridge: bridge),
      capture: capture,
      retention: AndroidRetentionService(bridge),
      usage: AndroidUsageSource(bridge),
      biometric: AndroidBiometricGate(bridge, log: log),
      indicator: const NoCaptureIndicator(),
      keyHolder: keyHolder,
      passcodeCrypto: Pbkdf2PasscodeCrypto(
        iterations: Pbkdf2PasscodeCrypto.keystoreBackedIterations,
      ),
      log: log,
    );
  } else {
    final vault = FileCaptureVault(
      directory: captures,
      cipher: AesGcmVaultCipher(keyHolder),
    );
    final grabber = DesktopFrameGrabber(
      scratch: Directory(p.join(support.path, 'grab')),
      log: log,
    );
    await vault.removeLeftovers();
    await grabber.removeLeftovers();
    services = PlatformServices(
      capabilities: PlatformCapabilities.desktop,
      documents: documents,
      vault: vault,
      capture: LocalCaptureService(
        grabber: grabber,
        vault: vault,
        isUnlocked: () => keyHolder.hasKey,
        log: log,
      ),
      retention: LocalRetentionService(vault: vault),
      usage: const NoUsageSource(),
      biometric: const NoBiometricGate(),
      // Linux takes the window title from the app itself; Windows does not.
      indicator: Platform.isWindows
          ? const WindowTitleIndicator()
          : const NoCaptureIndicator(),
      keyHolder: keyHolder,
      passcodeCrypto: Pbkdf2PasscodeCrypto(),
      log: log,
    );
  }
  return services;
}
