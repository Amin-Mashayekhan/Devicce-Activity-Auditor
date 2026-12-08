import 'package:auditor_core/auditor_core.dart';

/// Whether this app may read the system's usage log.
enum UsageAccess {
  granted,

  /// The user has not switched it on in the system settings.
  denied,

  /// This platform has no usage log an app can read.
  unsupported,
}

/// The raw usage log for a span of time, with a display name per app.
class UsageLog {
  const UsageLog({required this.events, this.labels = const {}});

  static const UsageLog empty = UsageLog(events: []);

  final List<UsageEvent> events;

  /// App id to the name the system shows for it. An app that is no longer
  /// installed has no entry; the id is shown instead.
  final Map<String, String> labels;
}

/// The system's record of which app was in front when.
abstract interface class UsageSource {
  Future<UsageAccess> access();

  /// Opens the system page where the user grants the access.
  Future<void> openAccessSettings();

  /// Events between [start] and [end]. Requires [UsageAccess.granted].
  Future<UsageLog> query({required DateTime start, required DateTime end});
}

enum BiometricOutcome {
  success,

  /// The user cancelled or the print did not match.
  failed,

  /// No sensor, or no fingerprint enrolled.
  unavailable,
}

/// The device's fingerprint (or face) check.
abstract interface class BiometricGate {
  /// True when a check can be made right now.
  Future<bool> isAvailable();

  /// Shows the system's prompt with [reason] as its text.
  Future<BiometricOutcome> authenticate(String reason);
}

/// What a retention pass did.
class SweepOutcome {
  const SweepOutcome({this.deletedCount = 0, this.freedBytes = 0});

  static const SweepOutcome nothing = SweepOutcome();

  final int deletedCount;
  final int freedBytes;
}

/// Deletes captures that are past the retention window or over the storage
/// cap.
abstract interface class RetentionService {
  /// Tells the platform the policy, for a platform that also deletes while
  /// the app is closed. Called at start-up and whenever the user changes the
  /// retention settings.
  Future<void> configure(RetentionPolicy policy);

  /// Applies [policy] now.
  Future<SweepOutcome> sweep(RetentionPolicy policy);
}

/// The app's own "capturing" sign outside its screens: the window title on a
/// desktop, the tab title in a browser. The operating system's sign, where
/// there is one, is not ours to control and stays on by itself.
abstract interface class CaptureIndicator {
  // One method on purpose: the sign has two states and nothing else.
  // ignore: avoid_positional_boolean_parameters
  Future<void> setCapturing(bool capturing);
}
