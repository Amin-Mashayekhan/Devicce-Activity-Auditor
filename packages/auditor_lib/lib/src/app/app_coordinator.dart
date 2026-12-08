import 'dart:async';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/notices/app_notices.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/features/capture/application/capture_controller.dart';
import 'package:auditor_lib/src/features/lock/application/lock_controller.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The background wiring of the app: what must happen when a setting or the
/// capture status changes, whichever screen is open.
///
/// It lives in the provider container, not in a widget, so it keeps working
/// while the lock screen is up. It only reads settings; it never writes one.
///
/// - Retention: the policy is handed to the platform and a pass runs at
///   start-up, after every change of the retention settings, and every
///   [sweepEvery] while the app runs. The pass only deletes what the policy
///   says, so running it often and from several triggers is safe.
///   While the settings are in doubt (the notice
///   [AppNotice.settingsFileDamaged] is up) retention waits, and it runs
///   when the user dismisses the notice.
/// - A change of the capture settings reaches a running session at once.
/// - The app's own "capturing" sign follows the capture status.
/// - When a session ends while the app is locked, the vault key is
///   forgotten: nothing needs it any more until the next unlock.
class AppCoordinator {
  AppCoordinator(this._ref);

  /// How often retention runs while the app is open. It bounds how far a
  /// running session can overshoot the storage cap between two passes.
  static const Duration sweepEvery = Duration(minutes: 10);

  final Ref _ref;
  Timer? _sweepTimer;
  bool _sweeping = false;

  void start() {
    _ref
      ..listen<RetentionPolicy>(
        settingsControllerProvider.select((s) => s.retentionPolicy),
        (_, policy) => unawaited(_applyPolicy(policy)),
        fireImmediately: true,
      )
      ..listen<bool>(
        appNoticesProvider.select(
          (n) => n.contains(AppNotice.settingsFileDamaged),
        ),
        (was, held) {
          if ((was ?? false) && !held) unawaited(_releaseHold());
        },
      )
      ..listen<CaptureConfig>(
        settingsControllerProvider.select((s) => s.captureConfig),
        (_, config) => unawaited(_updateCapture(config)),
      )
      ..listen<bool>(captureControllerProvider.select((s) => s.isRunning), (
        _,
        running,
      ) {
        unawaited(_showIndicator(running: running));
        if (!running) _forgetKeyIfLocked();
      }, fireImmediately: true)
      ..onDispose(() => _sweepTimer?.cancel());
    _sweepTimer = Timer.periodic(sweepEvery, (_) => unawaited(sweepNow()));
  }

  bool get _retentionHeld =>
      _ref.read(appNoticesProvider).contains(AppNotice.settingsFileDamaged);

  Future<void> _applyPolicy(RetentionPolicy policy) async {
    // Held: the platform keeps the policy it had, which on Android is the
    // one the user set before the settings file was lost.
    if (_retentionHeld) return;
    try {
      await _ref.read(retentionServiceProvider).configure(policy);
    } on Object catch (e) {
      _ref.read(appLogProvider).warning('retention', 'not configured: $e');
    }
    await sweepNow();
  }

  /// One retention pass with the current settings. Never throws.
  Future<void> sweepNow() async {
    if (_sweeping || _retentionHeld) return;
    _sweeping = true;
    try {
      final policy = _ref.read(settingsControllerProvider).retentionPolicy;
      final outcome = await _ref.read(retentionServiceProvider).sweep(policy);
      if (outcome.deletedCount > 0) {
        _ref
            .read(appLogProvider)
            .info(
              'retention',
              'deleted ${outcome.deletedCount} captures, ${outcome.freedBytes} bytes',
            );
      }
    } on Object catch (e) {
      _ref.read(appLogProvider).warning('retention', 'pass failed: $e');
    } finally {
      _sweeping = false;
    }
  }

  Future<void> _releaseHold() async {
    try {
      await _ref.read(settingsRepositoryProvider).releaseRetention();
    } on Object catch (e) {
      // The hold comes back at the next start, with its notice.
      _ref.read(appLogProvider).warning('retention', 'hold not released: $e');
    }
    await _applyPolicy(_ref.read(settingsControllerProvider).retentionPolicy);
  }

  void _forgetKeyIfLocked() {
    if (_ref.read(lockControllerProvider).isUnlocked) return;
    _ref.read(vaultKeyHolderProvider).clear();
  }

  Future<void> _updateCapture(CaptureConfig config) async {
    try {
      await _ref.read(screenCaptureServiceProvider).updateConfig(config);
    } on Object catch (e) {
      _ref.read(appLogProvider).warning('capture', 'settings not applied: $e');
    }
  }

  Future<void> _showIndicator({required bool running}) async {
    try {
      await _ref.read(captureIndicatorProvider).setCapturing(running);
    } on Object catch (e) {
      _ref.read(appLogProvider).warning('indicator', 'not updated: $e');
    }
  }
}

/// Read once by the app's root widget, which starts the wiring.
final appCoordinatorProvider = Provider<AppCoordinator>(
  (ref) => AppCoordinator(ref)..start(),
);
