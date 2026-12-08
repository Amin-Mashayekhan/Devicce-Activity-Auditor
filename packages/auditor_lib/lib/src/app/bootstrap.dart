import 'package:auditor_lib/src/app/auditor_app.dart';
import 'package:auditor_lib/src/core/notices/app_notices.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/platform/platform_services.dart';
import 'package:auditor_lib/src/features/lock/application/lock_controller.dart';
import 'package:auditor_lib/src/features/lock/data/lock_repository.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:auditor_lib/src/features/settings/data/settings_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// `Override` is not part of the main riverpod export.
import 'package:flutter_riverpod/misc.dart' show Override;

/// Reads what the app needs before its first frame and builds the provider
/// container with the platform's real services in place of the fakes.
///
/// Start-up does only this: a few small documents are read. Captures are
/// listed only when there is no passcode file (see `loadLock`); otherwise
/// the screens that show them ask when they are opened.
Future<ProviderContainer> prepareApp(PlatformServices services) async {
  final settingsRepository = SettingsRepository(services.documents);
  final lockRepository = LockRepository(services.documents);
  final loadedSettings = await settingsRepository.load();
  final loadedLock = await loadLock(
    lockRepository,
    services.vault,
    log: services.log,
  );

  if (loadedSettings.damagedFileKeptAs != null) {
    services.log.warning(
      'settings',
      'unreadable file kept as ${loadedSettings.damagedFileKeptAs}',
    );
  }
  if (loadedSettings.unreadable) {
    services.log.warning('settings', 'file could not be read; on defaults');
  }
  // With settings in doubt, deletion of old pictures waits: run on the
  // defaults, it could delete pictures the user chose to keep longer. The
  // hold is written down, so it outlasts a restart, and ends when the user
  // dismisses the notice about it.
  var retentionHeld = loadedSettings.inDoubt;
  if (loadedSettings.inDoubt) {
    try {
      await settingsRepository.holdRetention();
    } on Object catch (e) {
      services.log.warning('settings', 'retention hold not saved: $e');
    }
  } else {
    retentionHeld = await settingsRepository.isRetentionHeld();
  }
  if (loadedLock.damagedFileKeptAs != null) {
    services.log.warning(
      'lock',
      'unreadable file kept as ${loadedLock.damagedFileKeptAs}',
    );
  }
  if (loadedLock.unreadable) {
    services.log.warning('lock', 'passcode file could not be read');
  }
  if (loadedLock.capturesWithoutPasscode) {
    services.log.warning('lock', 'captures stored but no passcode file');
  }

  return ProviderContainer(
    overrides: [
      ...serviceOverrides(services),
      settingsRepositoryProvider.overrideWithValue(settingsRepository),
      lockRepositoryProvider.overrideWithValue(lockRepository),
      initialSettingsProvider.overrideWithValue(loadedSettings.settings),
      initialLockProvider.overrideWithValue(loadedLock),
      initialNoticesProvider.overrideWithValue({
        if (retentionHeld) AppNotice.settingsFileDamaged,
        if (loadedLock.damagedFileKeptAs != null) AppNotice.passcodeFileDamaged,
      }),
    ],
  );
}

/// The provider overrides that put [services] in place of the fakes.
List<Override> serviceOverrides(PlatformServices services) => [
  appLogProvider.overrideWithValue(services.log),
  platformCapabilitiesProvider.overrideWithValue(services.capabilities),
  documentStoreProvider.overrideWithValue(services.documents),
  captureVaultProvider.overrideWithValue(services.vault),
  screenCaptureServiceProvider.overrideWithValue(services.capture),
  retentionServiceProvider.overrideWithValue(services.retention),
  usageSourceProvider.overrideWithValue(services.usage),
  biometricGateProvider.overrideWithValue(services.biometric),
  captureIndicatorProvider.overrideWithValue(services.indicator),
  vaultKeyHolderProvider.overrideWithValue(services.keyHolder),
  passcodeCryptoProvider.overrideWithValue(services.passcodeCrypto),
];

/// The whole start-up: prepare, then show the app.
Future<void> runAuditor(PlatformServices services) async {
  final container = await prepareApp(services);
  runApp(
    UncontrolledProviderScope(container: container, child: const AuditorApp()),
  );
}
