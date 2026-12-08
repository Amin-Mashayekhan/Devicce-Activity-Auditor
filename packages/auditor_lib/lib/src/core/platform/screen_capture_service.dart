import 'package:auditor_core/auditor_core.dart';
import 'package:meta/meta.dart';

enum CapturePhase { idle, starting, running }

/// Why a capture session is no longer running.
enum CaptureStopReason {
  /// The user stopped it, here or from the system's own control.
  user,

  /// The system ended it: the screen was locked, another app began to record
  /// the screen, or the shared window or tab was closed.
  system,

  /// A frame could not be stored because there is no room left.
  storageFull,

  /// Frames could not be taken or stored for another reason.
  error,
}

@immutable
class CaptureStop {
  CaptureStop({required this.reason, required DateTime at, this.detail})
    : at = at.toUtc();

  final CaptureStopReason reason;
  final DateTime at;

  /// A technical detail for the log and the diagnostics text. Never shown as
  /// the message itself.
  final String? detail;

  @override
  bool operator ==(Object other) =>
      other is CaptureStop &&
      other.reason == reason &&
      other.at == at &&
      other.detail == detail;

  @override
  int get hashCode => Object.hash(reason, at, detail);
}

/// What a capture session is doing. The home screen, the window title and the
/// tests all read this one value; nothing else says "capturing".
@immutable
class CaptureStatus {
  const CaptureStatus({
    this.phase = CapturePhase.idle,
    this.startedAt,
    this.capturedCount = 0,
    this.lastCaptureAt,
    this.lastStop,
  });

  static const CaptureStatus idle = CaptureStatus();

  final CapturePhase phase;
  final DateTime? startedAt;

  /// Frames stored since the session started.
  final int capturedCount;
  final DateTime? lastCaptureAt;

  /// How the previous session ended. Kept after the session, so that a stop
  /// the user did not ask for is still explained when they next look.
  final CaptureStop? lastStop;

  bool get isRunning => phase == CapturePhase.running;

  CaptureStatus copyWith({
    CapturePhase? phase,
    DateTime? startedAt,
    int? capturedCount,
    DateTime? lastCaptureAt,
    CaptureStop? lastStop,
  }) => CaptureStatus(
    phase: phase ?? this.phase,
    startedAt: startedAt ?? this.startedAt,
    capturedCount: capturedCount ?? this.capturedCount,
    lastCaptureAt: lastCaptureAt ?? this.lastCaptureAt,
    lastStop: lastStop ?? this.lastStop,
  );

  @override
  bool operator ==(Object other) =>
      other is CaptureStatus &&
      other.phase == phase &&
      other.startedAt == startedAt &&
      other.capturedCount == capturedCount &&
      other.lastCaptureAt == lastCaptureAt &&
      other.lastStop == lastStop;

  @override
  int get hashCode =>
      Object.hash(phase, startedAt, capturedCount, lastCaptureAt, lastStop);

  @override
  String toString() =>
      'CaptureStatus(${phase.name}, $capturedCount frames, stop: ${lastStop?.reason.name})';
}

/// The answer to "start capturing".
enum CaptureStartOutcome {
  started,

  /// The user said no in the system's or the browser's consent dialog.
  consentDenied,

  /// This device or browser cannot capture the screen.
  unsupported,

  /// The app is locked; there is no key to encrypt frames with.
  locked,

  /// It could not start for another reason; the detail is in the log.
  failed,
}

/// Takes a screenshot every few seconds, with the user's consent and with the
/// platform's own "this screen is being captured" sign visible.
///
/// There is one session at most. [start] while one runs does nothing and
/// reports [CaptureStartOutcome.started]; [stop] while none runs does nothing.
abstract interface class ScreenCaptureService {
  CaptureStatus get status;

  /// Every change of [status].
  Stream<CaptureStatus> get statusChanges;

  /// Asks the platform for consent and begins the session.
  Future<CaptureStartOutcome> start(CaptureConfig config);

  /// Applies new settings to a running session. Does nothing when idle.
  Future<void> updateConfig(CaptureConfig config);

  Future<void> stop();

  /// Forgets how the previous session ended, once the user has seen it.
  Future<void> acknowledgeStop();
}
