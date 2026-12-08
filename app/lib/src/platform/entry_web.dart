import 'package:auditor_lib/auditor_lib.dart';
import 'package:auditor_lib/idb.dart';
import 'package:device_auditor/src/platform/web/web_frame_grabber.dart';
import 'package:flutter/widgets.dart';
import 'package:idb_shim/idb_browser.dart';

/// Start-up in a browser.
///
/// Everything is stored in this browser's IndexedDB, sealed with the key the
/// PIN opens. Pictures come from the browser's own screen sharing. There is
/// no usage list and no fingerprint here, and expired captures are deleted
/// while the page is open, since a page cannot run while it is closed.
Future<void> runOnPlatform() async {
  WidgetsFlutterBinding.ensureInitialized();
  final log = AppLog();
  final keyHolder = VaultKeyHolder();
  final idb = await AuditorIdb.open(idbFactoryBrowser);
  final vault = IdbCaptureVault(idb, AesGcmVaultCipher(keyHolder));

  await runAuditor(
    PlatformServices(
      capabilities: PlatformCapabilities.browser,
      documents: IdbDocumentStore(idb),
      vault: vault,
      capture: LocalCaptureService(
        grabber: WebFrameGrabber(),
        vault: vault,
        isUnlocked: () => keyHolder.hasKey,
        log: log,
      ),
      retention: LocalRetentionService(vault: vault),
      usage: const NoUsageSource(),
      biometric: const NoBiometricGate(),
      indicator: const NoCaptureIndicator(),
      keyHolder: keyHolder,
      passcodeCrypto: Pbkdf2PasscodeCrypto(),
      log: log,
    ),
  );
}
