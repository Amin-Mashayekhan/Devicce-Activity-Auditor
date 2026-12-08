import 'dart:async';

import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/platform/screen_capture_service.dart';
import 'package:auditor_lib/src/features/lock/application/lock_controller.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The capture session as the screens see it: the status of the platform's
/// service, and the three things a user can do to it.
class CaptureController extends Notifier<CaptureStatus> {
  @override
  CaptureStatus build() {
    final service = ref.watch(screenCaptureServiceProvider);
    final subscription = service.statusChanges.listen((s) => state = s);
    ref.onDispose(subscription.cancel);
    return service.status;
  }

  /// Starts a session with the current settings.
  ///
  /// Capture never starts by itself. This is called from the Start button
  /// only, and the platform then asks for its own consent on top.
  Future<CaptureStartOutcome> start() async {
    final settings = ref.read(settingsControllerProvider);
    if (!ref.read(lockControllerProvider).isUnlocked ||
        settings.disclosureAcceptedAt == null) {
      return CaptureStartOutcome.locked;
    }
    if (!ref.read(platformCapabilitiesProvider).canCapture) {
      return CaptureStartOutcome.unsupported;
    }
    try {
      return await ref
          .read(screenCaptureServiceProvider)
          .start(settings.captureConfig);
    } on Object catch (e) {
      ref.read(appLogProvider).warning('capture', 'start failed: $e');
      return CaptureStartOutcome.failed;
    }
  }

  Future<void> stop() => ref.read(screenCaptureServiceProvider).stop();

  /// The user has read why the last session ended.
  Future<void> acknowledgeStop() =>
      ref.read(screenCaptureServiceProvider).acknowledgeStop();
}

final captureControllerProvider =
    NotifierProvider<CaptureController, CaptureStatus>(CaptureController.new);
