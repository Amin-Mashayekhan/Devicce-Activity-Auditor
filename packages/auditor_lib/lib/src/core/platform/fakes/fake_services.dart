import 'dart:async';
import 'dart:typed_data';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/crypto/passcode_crypto.dart';
import 'package:auditor_lib/src/core/platform/frame_grabber.dart';
import 'package:auditor_lib/src/core/platform/screen_capture_service.dart';
import 'package:auditor_lib/src/core/platform/system_services.dart';

/// A capture service a test drives by hand. It stands in for a platform's
/// own service (Android), so it can also end a session by itself, the way the
/// system does when the screen is locked.
class FakeScreenCaptureService implements ScreenCaptureService {
  FakeScreenCaptureService({this.now});

  /// Source of the timestamps in the status. Fixed when not given.
  final DateTime Function()? now;

  final StreamController<CaptureStatus> _changes =
      StreamController<CaptureStatus>.broadcast();

  /// What the next [start] answers.
  CaptureStartOutcome nextStartOutcome = CaptureStartOutcome.started;

  /// Every config the service was given, by [start] and [updateConfig].
  final List<CaptureConfig> configs = [];

  CaptureStatus _status = CaptureStatus.idle;

  DateTime get _now => now?.call() ?? DateTime.utc(2027, 1, 15, 8);

  @override
  CaptureStatus get status => _status;

  @override
  Stream<CaptureStatus> get statusChanges => _changes.stream;

  void _set(CaptureStatus status) {
    _status = status;
    _changes.add(status);
  }

  @override
  Future<CaptureStartOutcome> start(CaptureConfig config) async {
    if (_status.isRunning) return CaptureStartOutcome.started;
    final outcome = nextStartOutcome;
    if (outcome == CaptureStartOutcome.started) {
      configs.add(config);
      _set(CaptureStatus(phase: CapturePhase.running, startedAt: _now));
    }
    return outcome;
  }

  @override
  Future<void> updateConfig(CaptureConfig config) async {
    if (_status.isRunning) configs.add(config);
  }

  @override
  Future<void> stop() async => endSession(CaptureStopReason.user);

  @override
  Future<void> acknowledgeStop() async {
    if (_status.isRunning || _status.lastStop == null) return;
    _set(CaptureStatus.idle);
  }

  /// Ends the session the way the platform would.
  void endSession(CaptureStopReason reason) {
    if (!_status.isRunning) return;
    _set(
      CaptureStatus(
        capturedCount: _status.capturedCount,
        lastCaptureAt: _status.lastCaptureAt,
        lastStop: CaptureStop(reason: reason, at: _now),
      ),
    );
  }

  /// Reports one more stored frame.
  void frameStored() {
    if (!_status.isRunning) return;
    _set(
      _status.copyWith(
        capturedCount: _status.capturedCount + 1,
        lastCaptureAt: _now,
      ),
    );
  }
}

/// A frame source a test scripts: it can refuse consent, fail single frames,
/// take its time, and go away by itself.
class FakeFrameGrabber implements FrameGrabber {
  final StreamController<void> _ended = StreamController<void>.broadcast();

  /// Thrown by the next [open], then cleared.
  FrameGrabException? failNextOpenWith;

  /// Number of coming [grab] calls that throw.
  int failNextGrabs = 0;

  /// When set, every [grab] waits for this future first: a slow screenshot
  /// tool.
  Future<void>? grabGate;

  int sourceWidth = 1000;
  int sourceHeight = 2000;

  int openCount = 0;
  int closeCount = 0;
  int grabCount = 0;
  bool get isOpen => openCount > closeCount;

  @override
  Future<void> open() async {
    final failure = failNextOpenWith;
    if (failure != null) {
      failNextOpenWith = null;
      throw failure;
    }
    openCount++;
  }

  @override
  Future<GrabbedFrame> grab(CaptureConfig config) async {
    grabCount++;
    final gate = grabGate;
    if (gate != null) await gate;
    if (failNextGrabs > 0) {
      failNextGrabs--;
      throw const FrameGrabException(FrameGrabProblem.failed, 'scripted');
    }
    final size = config.scaledSize(sourceWidth, sourceHeight);
    return GrabbedFrame(
      bytes: Uint8List.fromList(List.filled(64, config.quality)),
      width: size.width,
      height: size.height,
      format: ImageFormat.jpeg,
    );
  }

  @override
  Future<void> close() async {
    if (isOpen) closeCount++;
  }

  @override
  Stream<void> get ended => _ended.stream;

  /// The user pressed the platform's own "stop sharing".
  void endBySystem() => _ended.add(null);
}

class FakeUsageSource implements UsageSource {
  FakeUsageSource({
    this.currentAccess = UsageAccess.granted,
    this.log = UsageLog.empty,
  });

  UsageAccess currentAccess;
  UsageLog log;
  int openedSettings = 0;

  /// Thrown by the next [query], then cleared.
  Object? failNextQueryWith;

  @override
  Future<UsageAccess> access() async => currentAccess;

  @override
  Future<void> openAccessSettings() async => openedSettings++;

  @override
  Future<UsageLog> query({
    required DateTime start,
    required DateTime end,
  }) async {
    final failure = failNextQueryWith;
    if (failure != null) {
      failNextQueryWith = null;
      // A test double throws whatever the test asked for.
      // ignore: only_throw_errors
      throw failure;
    }
    return log;
  }
}

class FakeBiometricGate implements BiometricGate {
  FakeBiometricGate({
    this.available = false,
    this.outcome = BiometricOutcome.success,
  });

  bool available;
  BiometricOutcome outcome;
  int prompts = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<BiometricOutcome> authenticate(String reason) async {
    prompts++;
    return available ? outcome : BiometricOutcome.unavailable;
  }
}

class FakeCaptureIndicator implements CaptureIndicator {
  /// Every value the indicator was set to, in order.
  final List<bool> states = [];

  @override
  Future<void> setCapturing(bool capturing) async => states.add(capturing);
}

/// Passcode slots with no real cryptography, for widget tests: they run on
/// fake time, and the real derivation would only make them slow. The real
/// implementation has its own tests.
class FakePasscodeCrypto implements PasscodeCrypto {
  int _keys = 0;

  @override
  Uint8List newVaultKey() => Uint8List.fromList(List.filled(32, ++_keys));

  @override
  Future<PasscodeSlot> seal({
    required String secret,
    required Uint8List vaultKey,
  }) async => PasscodeSlot(
    salt: Uint8List.fromList(secret.codeUnits),
    iterations: 1,
    wrappedKey: vaultKey,
  );

  @override
  Future<Uint8List?> open(PasscodeSlot slot, String secret) async =>
      String.fromCharCodes(slot.salt) == secret ? slot.wrappedKey : null;
}
