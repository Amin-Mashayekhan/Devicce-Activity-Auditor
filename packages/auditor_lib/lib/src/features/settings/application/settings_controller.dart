import 'dart:async';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/notices/app_notices.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/features/settings/data/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The settings read at start-up. Overridden by `bootstrap`.
final initialSettingsProvider = Provider<AuditSettings>(
  (ref) => const AuditSettings(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(documentStoreProvider)),
);

/// The only writer of the user's settings.
///
/// Every change is a named method that is called from something the user just
/// did. Each method pulls its argument into the allowed range, so a value out
/// of bounds can never be stored. Nothing else in the app writes settings:
/// not a timer, not a screen being opened, not a capture being taken.
/// `test/features/settings_controller_test.dart` holds that rule.
class SettingsController extends Notifier<AuditSettings> {
  @override
  AuditSettings build() => ref.watch(initialSettingsProvider);

  void setIntervalSeconds(int seconds) => _update(
    state.copyWith(
      intervalSeconds: seconds.clamp(
        CaptureLimits.minIntervalSeconds,
        CaptureLimits.maxIntervalSeconds,
      ),
    ),
  );

  void setQuality(int quality) => _update(
    state.copyWith(
      quality: quality.clamp(
        CaptureLimits.minQuality,
        CaptureLimits.maxQuality,
      ),
    ),
  );

  void setScalePercent(int percent) => _update(
    state.copyWith(
      scalePercent: percent.clamp(
        CaptureLimits.minScalePercent,
        CaptureLimits.maxScalePercent,
      ),
    ),
  );

  void setRetentionDays(int days) => _update(
    state.copyWith(
      retentionDays: days.clamp(
        SettingsLimits.minRetentionDays,
        SettingsLimits.maxRetentionDays,
      ),
    ),
  );

  void setStorageCapBytes(int bytes) => _update(
    state.copyWith(
      storageCapBytes: bytes.clamp(
        SettingsLimits.minCapBytes,
        SettingsLimits.maxCapBytes,
      ),
    ),
  );

  void setActiveHoursPerDay(double hours) => _update(
    state.copyWith(
      activeHoursPerDay: hours.clamp(
        SettingsLimits.minActiveHours,
        SettingsLimits.maxActiveHours,
      ),
    ),
  );

  void setAutoLockSeconds(int seconds) => _update(
    state.copyWith(
      autoLockSeconds: seconds.clamp(0, SettingsLimits.maxAutoLockSeconds),
    ),
  );

  // A named setter for one boolean setting.
  // ignore: avoid_positional_boolean_parameters
  void setBiometricUnlock(bool enabled) =>
      _update(state.copyWith(biometricUnlock: enabled));

  void setLanguage(AppLanguage language) =>
      _update(state.copyWith(language: language));

  void setThemeMode(AppThemeMode mode) =>
      _update(state.copyWith(themeMode: mode));

  /// Records that the user confirmed the "what this app records" screen.
  void acceptDisclosure() => _update(
    state.copyWith(disclosureAcceptedAt: ref.read(clockProvider).now().toUtc()),
  );

  void _update(AuditSettings next) {
    if (next == state) return;
    state = next;
    unawaited(_save(next));
  }

  Future<void> _save(AuditSettings settings) async {
    try {
      await ref.read(settingsRepositoryProvider).save(settings);
      ref.read(appNoticesProvider.notifier).dismiss(AppNotice.settingsNotSaved);
    } on Object catch (e) {
      // The change stays in effect for this run; the user is told that it
      // will not survive a restart.
      ref.read(appLogProvider).warning('settings', 'not saved: $e');
      ref.read(appNoticesProvider.notifier).report(AppNotice.settingsNotSaved);
    }
  }
}

final settingsControllerProvider =
    NotifierProvider<SettingsController, AuditSettings>(SettingsController.new);
