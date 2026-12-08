import 'package:auditor_lib/src/core/platform/system_services.dart';

/// What a platform puts in the place of a service it does not have.
///
/// These are real implementations, not test doubles: on a platform without a
/// usage record the honest answer to "may I read it?" is "there is none".
/// The screens never reach them anyway, because the capability table hides
/// what a platform cannot do.
class NoUsageSource implements UsageSource {
  const NoUsageSource();

  @override
  Future<UsageAccess> access() async => UsageAccess.unsupported;

  @override
  Future<void> openAccessSettings() async {}

  @override
  Future<UsageLog> query({
    required DateTime start,
    required DateTime end,
  }) async => UsageLog.empty;
}

class NoBiometricGate implements BiometricGate {
  const NoBiometricGate();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<BiometricOutcome> authenticate(String reason) async =>
      BiometricOutcome.unavailable;
}

/// For platforms where the sign that capture is on is shown by the system or
/// by the app's own title, so nothing more is needed.
class NoCaptureIndicator implements CaptureIndicator {
  const NoCaptureIndicator();

  @override
  Future<void> setCapturing(bool capturing) async {}
}
