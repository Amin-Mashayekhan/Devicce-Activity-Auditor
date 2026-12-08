import 'dart:async';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/logging/app_log.dart';
import 'package:auditor_lib/src/core/platform/capture_vault.dart';
import 'package:auditor_lib/src/core/platform/frame_grabber.dart';
import 'package:auditor_lib/src/core/platform/screen_capture_service.dart';
import 'package:clock/clock.dart';

/// The capture session for platforms where the app itself takes the frames
/// (desktop and browser). The platform part is a [FrameGrabber]; everything
/// about timing, storing and stopping is here, in one place.
///
/// Who owns what: this service opens the grabber when a session starts and
/// closes it when the session ends, whoever ended it. It owns the one timer
/// of the session. It does not own the vault.
///
/// A session exists only inside the running app. Nothing here starts by
/// itself: not at launch, not after a crash, not after a restart.
class LocalCaptureService implements ScreenCaptureService {
  LocalCaptureService({
    required this._grabber,
    required this._vault,
    required this._isUnlocked,
    this._clock = const Clock(),
    this._log,
  });

  /// Frames that may fail in a row before the session gives up. One failed
  /// frame is normal (a tool that was busy); a run of them means capture no
  /// longer works, and the user must be told instead of trusting an empty
  /// record.
  static const int maxConsecutiveFailures = 3;

  final FrameGrabber _grabber;
  final WritableCaptureVault _vault;
  final bool Function() _isUnlocked;
  final Clock _clock;
  final AppLog? _log;

  final StreamController<CaptureStatus> _changes =
      StreamController<CaptureStatus>.broadcast();

  CaptureStatus _status = CaptureStatus.idle;
  CaptureConfig _config = const CaptureConfig();
  Timer? _timer;
  // Cancelled in _end, which every way out of a session goes through.
  // ignore: cancel_subscriptions
  StreamSubscription<void>? _endedSubscription;
  DateTime? _lastFrameAt;
  bool _grabbing = false;
  int _failuresInARow = 0;

  /// Raised each time a session ends. A frame that was being taken when its
  /// session ended sees a different number and is thrown away.
  int _generation = 0;

  @override
  CaptureStatus get status => _status;

  @override
  Stream<CaptureStatus> get statusChanges => _changes.stream;

  void _set(CaptureStatus status) {
    if (status == _status) return;
    _status = status;
    _changes.add(status);
  }

  @override
  Future<CaptureStartOutcome> start(CaptureConfig config) async {
    if (_status.phase != CapturePhase.idle) return CaptureStartOutcome.started;
    if (!_isUnlocked()) return CaptureStartOutcome.locked;

    _set(
      CaptureStatus(phase: CapturePhase.starting, lastStop: _status.lastStop),
    );
    try {
      await _grabber.open();
    } on FrameGrabException catch (e) {
      _log?.warning('capture', 'could not start: $e');
      _set(CaptureStatus(lastStop: _status.lastStop));
      return switch (e.problem) {
        FrameGrabProblem.denied => CaptureStartOutcome.consentDenied,
        FrameGrabProblem.unsupported => CaptureStartOutcome.unsupported,
        FrameGrabProblem.failed => CaptureStartOutcome.failed,
      };
    } on Object catch (e) {
      // A platform error of any other kind must not leave the service stuck
      // in the starting phase.
      _log?.warning('capture', 'could not start: $e');
      _set(CaptureStatus(lastStop: _status.lastStop));
      return CaptureStartOutcome.failed;
    }

    _config = config;
    _lastFrameAt = null;
    _failuresInARow = 0;
    _endedSubscription = _grabber.ended.listen(
      (_) => unawaited(_end(CaptureStopReason.system)),
    );
    _set(CaptureStatus(phase: CapturePhase.running, startedAt: _clock.now()));
    _restartTimer();
    unawaited(_tick());
    return CaptureStartOutcome.started;
  }

  @override
  Future<void> updateConfig(CaptureConfig config) async {
    if (!_status.isRunning || config == _config) return;
    _config = config;
    _restartTimer();
    // A shorter interval may already be due; the decision sorts that out.
    unawaited(_tick());
  }

  @override
  Future<void> stop() => _end(CaptureStopReason.user);

  @override
  Future<void> acknowledgeStop() async {
    if (_status.phase != CapturePhase.idle) return;
    _set(CaptureStatus.idle);
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(
      _config.interval,
      (_) => unawaited(_tick(fromTimer: true)),
    );
  }

  /// Takes a frame if one is due.
  ///
  /// A tick from the session's own timer ([fromTimer]) is due by definition.
  /// Timers jitter, and the time of the last frame is read a little after the
  /// previous tick fired, so the next tick can arrive a few milliseconds
  /// before a full interval has passed on the clock. Skipping it would leave
  /// a gap of two intervals.
  Future<void> _tick({bool fromTimer = false}) async {
    // A frame still being taken means the tool is slower than the interval.
    // Skip this turn rather than pile frames up.
    if (!_status.isRunning || _grabbing) return;

    final now = _clock.now();
    final verdict = decideCapture(
      now: now,
      lastCaptureAt: _lastFrameAt,
      interval: _config.interval,
      // A desktop or a browser tab cannot tell whether its screen is on.
      screenInteractive: true,
    );
    final due =
        verdict == CaptureVerdict.capture ||
        (fromTimer && verdict == CaptureVerdict.notDue);
    if (!due) return;

    final generation = _generation;
    final config = _config;
    _grabbing = true;
    _lastFrameAt = now;
    try {
      final frame = await _grabber.grab(config);
      if (generation != _generation) return;
      await _vault.put(
        takenAt: now,
        width: frame.width,
        height: frame.height,
        quality: config.quality,
        scalePercent: config.scalePercent,
        format: frame.format,
        imageBytes: frame.bytes,
      );
      if (generation != _generation) return;
      _failuresInARow = 0;
      _set(
        _status.copyWith(
          capturedCount: _status.capturedCount + 1,
          lastCaptureAt: now,
        ),
      );
    } on FrameGrabException catch (e) {
      if (generation != _generation) return;
      _failuresInARow++;
      _log?.warning('capture', 'frame failed ($_failuresInARow): $e');
      if (_failuresInARow >= maxConsecutiveFailures) {
        await _end(CaptureStopReason.error, detail: e.toString());
      }
    } on CaptureWriteException catch (e) {
      if (generation != _generation) return;
      _log?.warning('capture', 'frame not stored: $e');
      await _end(
        e.problem == CaptureWriteProblem.storageFull
            ? CaptureStopReason.storageFull
            : CaptureStopReason.error,
        detail: e.toString(),
      );
    } on Object catch (e) {
      // Any other error counts as a failed frame, like a grab failure.
      if (generation != _generation) return;
      _failuresInARow++;
      _log?.warning('capture', 'frame failed ($_failuresInARow): $e');
      if (_failuresInARow >= maxConsecutiveFailures) {
        await _end(CaptureStopReason.error, detail: e.toString());
      }
    } finally {
      _grabbing = false;
    }
  }

  Future<void> _end(CaptureStopReason reason, {String? detail}) async {
    if (_status.phase == CapturePhase.idle) return;
    _generation++;
    _timer?.cancel();
    _timer = null;
    final subscription = _endedSubscription;
    _endedSubscription = null;
    _set(
      CaptureStatus(
        capturedCount: _status.capturedCount,
        lastCaptureAt: _status.lastCaptureAt,
        lastStop: CaptureStop(reason: reason, at: _clock.now(), detail: detail),
      ),
    );
    await subscription?.cancel();
    await _grabber.close();
  }
}
