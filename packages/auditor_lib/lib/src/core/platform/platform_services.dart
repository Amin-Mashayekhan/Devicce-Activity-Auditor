import 'package:auditor_lib/src/core/crypto/passcode_crypto.dart';
import 'package:auditor_lib/src/core/crypto/vault_cipher.dart';
import 'package:auditor_lib/src/core/logging/app_log.dart';
import 'package:auditor_lib/src/core/platform/capture_vault.dart';
import 'package:auditor_lib/src/core/platform/document_store.dart';
import 'package:auditor_lib/src/core/platform/platform_capabilities.dart';
import 'package:auditor_lib/src/core/platform/screen_capture_service.dart';
import 'package:auditor_lib/src/core/platform/system_services.dart';

/// Everything the operating system provides, handed over in one bundle by the
/// runner at start-up. `bootstrap` puts each member behind its provider.
///
/// Adding a service means: its interface in this folder, a fake in `fakes/`,
/// a field here, a provider in `platform_providers.dart`, the override in
/// `bootstrap`, and one implementation per platform in the runner.
class PlatformServices {
  const PlatformServices({
    required this.capabilities,
    required this.documents,
    required this.vault,
    required this.capture,
    required this.retention,
    required this.usage,
    required this.biometric,
    required this.indicator,
    required this.keyHolder,
    required this.passcodeCrypto,
    required this.log,
  });

  final PlatformCapabilities capabilities;
  final DocumentStore documents;
  final CaptureVault vault;
  final ScreenCaptureService capture;
  final RetentionService retention;
  final UsageSource usage;
  final BiometricGate biometric;
  final CaptureIndicator indicator;

  /// The in-memory vault key, shared between the lock (which fills it) and
  /// the vault's cipher (which reads it).
  final VaultKeyHolder keyHolder;

  final PasscodeCrypto passcodeCrypto;
  final AppLog log;
}
