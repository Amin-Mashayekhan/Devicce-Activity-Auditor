import 'package:auditor_lib/src/core/crypto/passcode_crypto.dart';
import 'package:auditor_lib/src/core/crypto/vault_cipher.dart';
import 'package:auditor_lib/src/core/logging/app_log.dart';
import 'package:auditor_lib/src/core/platform/capture_vault.dart';
import 'package:auditor_lib/src/core/platform/document_store.dart';
import 'package:auditor_lib/src/core/platform/fakes/fake_services.dart';
import 'package:auditor_lib/src/core/platform/fakes/memory_capture_vault.dart';
import 'package:auditor_lib/src/core/platform/fakes/memory_document_store.dart';
import 'package:auditor_lib/src/core/platform/platform_capabilities.dart';
import 'package:auditor_lib/src/core/platform/screen_capture_service.dart';
import 'package:auditor_lib/src/core/platform/system_services.dart';
import 'package:auditor_lib/src/features/retention/data/local_retention_service.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// The defaults below are in-memory fakes, so a widget test can open any
// screen with no set-up. `bootstrap` overrides every one of them with what the
// runner handed over.

/// The one source of the current time. No other code reads the system clock;
/// `test/rules/clock_rule_test.dart` fails the build if it does.
final clockProvider = Provider<Clock>((ref) => const Clock());

final appLogProvider = Provider<AppLog>(
  (ref) => AppLog(clock: ref.watch(clockProvider)),
);

/// What this platform can do. The desktop by default.
final platformCapabilitiesProvider = Provider<PlatformCapabilities>(
  (ref) => PlatformCapabilities.desktop,
);

final documentStoreProvider = Provider<DocumentStore>(
  (ref) => MemoryDocumentStore(),
);

final captureVaultProvider = Provider<CaptureVault>(
  (ref) => MemoryCaptureVault(),
);

final screenCaptureServiceProvider = Provider<ScreenCaptureService>(
  (ref) => FakeScreenCaptureService(),
);

final retentionServiceProvider = Provider<RetentionService>(
  (ref) => LocalRetentionService(
    vault: ref.watch(captureVaultProvider),
    clock: ref.watch(clockProvider),
  ),
);

final usageSourceProvider = Provider<UsageSource>((ref) => FakeUsageSource());

final biometricGateProvider = Provider<BiometricGate>(
  (ref) => FakeBiometricGate(),
);

final captureIndicatorProvider = Provider<CaptureIndicator>(
  (ref) => FakeCaptureIndicator(),
);

final vaultKeyHolderProvider = Provider<VaultKeyHolder>(
  (ref) => VaultKeyHolder(),
);

final passcodeCryptoProvider = Provider<PasscodeCrypto>(
  (ref) => FakePasscodeCrypto(),
);
