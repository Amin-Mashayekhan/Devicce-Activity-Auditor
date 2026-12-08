import 'dart:async';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/logging/app_log.dart';
import 'package:auditor_lib/src/core/platform/capture_vault.dart';
import 'package:auditor_lib/src/core/platform/fakes/fake_services.dart';
import 'package:auditor_lib/src/core/platform/fakes/memory_capture_vault.dart';
import 'package:auditor_lib/src/core/platform/frame_grabber.dart';
import 'package:auditor_lib/src/core/platform/screen_capture_service.dart';
import 'package:auditor_lib/src/features/capture/data/local_capture_service.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/unit_harness.dart';

/// One session under fake time.
class _Rig {
  _Rig(this.async, {Clock? clock}) {
    clock ??= fakeTimeClock(async);
    service = LocalCaptureService(
      grabber: grabber,
      vault: vault,
      isUnlocked: () => unlocked,
      clock: clock,
      log: AppLog(clock: clock),
    );
    service.statusChanges.listen(statuses.add);
  }

  final FakeAsync async;
  final _CrashingGrabber grabber = _CrashingGrabber();
  final MemoryCaptureVault vault = MemoryCaptureVault();
  final List<CaptureStatus> statuses = [];
  bool unlocked = true;
  late final LocalCaptureService service;

  CaptureStatus get status => service.status;

  CaptureStartOutcome? start([CaptureConfig config = _every10s]) {
    CaptureStartOutcome? outcome;
    unawaited(service.start(config).then((o) => outcome = o));
    async.flushMicrotasks();
    return outcome;
  }

  void stop() {
    unawaited(service.stop());
    async.flushMicrotasks();
  }

  void elapse(Duration by) {
    async
      ..elapse(by)
      ..flushMicrotasks();
  }

  Future<List<CaptureRecord>> records() async {
    final list = await vault.list();
    return list..sort((a, b) => a.takenAt.compareTo(b.takenAt));
  }

  List<CaptureRecord> recordsNow() {
    late List<CaptureRecord> result;
    unawaited(records().then((r) => result = r));
    async.flushMicrotasks();
    return result;
  }
}

const CaptureConfig _every10s = CaptureConfig(intervalSeconds: 10);
const Duration _s = Duration(seconds: 1);

/// Runs [body] on fake time and returns the rig for checks afterwards.
///
/// [clockOf] replaces the clock that follows fake time, to model a clock that
/// disagrees a little with the timers.
_Rig _withRig(
  void Function(_Rig rig) body, {
  Clock Function(FakeAsync async)? clockOf,
}) {
  late _Rig rig;
  fakeAsync((async) => body(rig = _Rig(async, clock: clockOf?.call(async))));
  return rig;
}

/// A grabber whose calls fail with an error that is not a
/// [FrameGrabException].
class _CrashingGrabber extends FakeFrameGrabber {
  bool crashOnOpen = false;
  bool crashOnGrab = false;

  @override
  Future<void> open() async {
    if (crashOnOpen) throw StateError('open crashed');
    await super.open();
  }

  @override
  Future<GrabbedFrame> grab(CaptureConfig config) async {
    if (crashOnGrab) {
      grabCount++;
      throw StateError('grab crashed');
    }
    return await super.grab(config);
  }
}

/// Whether the session let go of the grabber.
///
/// Checked after the fake-time part, on the real event loop: the service
/// awaits the cancel of its subscription to `ended` before it closes the
/// grabber, and a broadcast subscription's cancel hands back a future of the
/// root zone, which fake time cannot flush.
Future<void> _expectReleased(_Rig rig) async {
  await pumpEventQueue();
  expect(rig.grabber.isOpen, isFalse, reason: 'grabber still open');
  expect(rig.grabber.closeCount, rig.grabber.openCount);
}

void main() {
  test('start opens the grabber, runs, and takes the first frame at once', () {
    _withRig((rig) {
      expect(rig.start(), CaptureStartOutcome.started);
      expect(rig.grabber.isOpen, isTrue);
      expect(rig.status.phase, CapturePhase.running);
      expect(rig.status.startedAt, t0);
      expect(rig.status.capturedCount, 1);
      expect(rig.vault.length, 1);
      expect(rig.statuses.map((s) => s.phase).take(2), [
        CapturePhase.starting,
        CapturePhase.running,
      ]);
      rig.stop();
    });
  });

  test('frames are stored one per interval', () {
    _withRig((rig) {
      rig
        ..start()
        ..elapse(_s * 9);
      expect(rig.status.capturedCount, 1);
      rig.elapse(_s);
      expect(rig.status.capturedCount, 2);
      rig.elapse(_s * 50);
      expect(rig.status.capturedCount, 7);
      expect(rig.vault.length, 7);
      expect(rig.status.lastCaptureAt, t0.add(_s * 60));
      final records = rig.recordsNow();
      expect(records.map((r) => r.takenAt), [
        for (var i = 0; i <= 6; i++) t0.add(_s * (10 * i)),
      ]);
      expect(records.every((r) => r.quality == _every10s.quality), isTrue);
      expect(records.first.width, 600); // 60 % of the fake's 1000 px
      rig.stop();
    });
  });

  test('a locked app does not start and does not open the grabber', () {
    _withRig((rig) {
      rig.unlocked = false;
      expect(rig.start(), CaptureStartOutcome.locked);
      expect(rig.grabber.openCount, 0);
      expect(rig.status, CaptureStatus.idle);
      expect(rig.async.pendingTimers, isEmpty);
    });
  });

  for (final (problem, outcome) in [
    (FrameGrabProblem.denied, CaptureStartOutcome.consentDenied),
    (FrameGrabProblem.unsupported, CaptureStartOutcome.unsupported),
    (FrameGrabProblem.failed, CaptureStartOutcome.failed),
  ]) {
    test('an open that fails with ${problem.name} answers ${outcome.name}', () {
      _withRig((rig) {
        rig.grabber.failNextOpenWith = FrameGrabException(problem);
        expect(rig.start(), outcome);
        expect(rig.status.phase, CapturePhase.idle);
        expect(rig.grabber.isOpen, isFalse);
        expect(rig.async.pendingTimers, isEmpty);
        rig.elapse(_s * 60);
        expect(rig.grabber.grabCount, 0);
        // The next try can succeed.
        expect(rig.start(), CaptureStartOutcome.started);
        rig.stop();
      });
    });
  }

  test('a run of failed frames ends the session with an error', () async {
    final rig = _withRig((rig) {
      rig.grabber.failNextGrabs = LocalCaptureService.maxConsecutiveFailures;
      rig.start();
      expect(rig.status.isRunning, isTrue);
      rig.elapse(_s * 10 * (LocalCaptureService.maxConsecutiveFailures - 2));
      expect(rig.status.isRunning, isTrue);
      rig.elapse(_s * 10);
      expect(rig.status.isRunning, isFalse);
      expect(rig.status.lastStop?.reason, CaptureStopReason.error);
      expect(rig.status.lastStop?.detail, isNotNull);
      expect(rig.grabber.grabCount, LocalCaptureService.maxConsecutiveFailures);
      expect(rig.vault.length, 0);
      expect(rig.async.pendingTimers, isEmpty);
    });
    await _expectReleased(rig);
  });

  test('a grab that crashes with another error counts as a failed frame', () {
    _withRig((rig) {
      rig.grabber.crashOnGrab = true;
      rig
        ..start()
        ..elapse(_s * 10 * (LocalCaptureService.maxConsecutiveFailures - 2));
      expect(rig.status.isRunning, isTrue);
      rig.elapse(_s * 10);
      expect(rig.status.isRunning, isFalse);
      expect(rig.status.lastStop?.reason, CaptureStopReason.error);
      expect(rig.grabber.grabCount, LocalCaptureService.maxConsecutiveFailures);
      expect(rig.async.pendingTimers, isEmpty);
    });
  });

  test('an open that crashes with another error answers failed', () {
    _withRig((rig) {
      rig.grabber.crashOnOpen = true;
      expect(rig.start(), CaptureStartOutcome.failed);
      expect(rig.status.phase, CapturePhase.idle);
      expect(rig.async.pendingTimers, isEmpty);
      rig.grabber.crashOnOpen = false;
      expect(rig.start(), CaptureStartOutcome.started);
      rig.stop();
    });
  });

  test('a timer tick a little early still takes its frame', () {
    // The clock runs 2 % slow against the timers, so each tick reads less
    // than a full interval since the last frame.
    _withRig((rig) {
      rig
        ..start()
        ..elapse(_s * 10);
      expect(rig.status.capturedCount, 2);
      rig.elapse(_s * 10);
      expect(rig.status.capturedCount, 3);
      rig.stop();
    }, clockOf: (async) => Clock(() => t0.add(async.elapsed * 0.98)));
  });

  test('fewer failed frames followed by a good one keep the session', () {
    _withRig((rig) {
      const fewer = LocalCaptureService.maxConsecutiveFailures - 1;
      rig.grabber.failNextGrabs = fewer;
      rig
        ..start()
        ..elapse(_s * 10 * fewer);
      expect(rig.status.isRunning, isTrue);
      expect(rig.status.capturedCount, 1);
      // The count starts again after a success.
      rig.grabber.failNextGrabs = fewer;
      rig.elapse(_s * 10 * fewer);
      expect(rig.status.isRunning, isTrue);
      rig.elapse(_s * 10);
      expect(rig.status.capturedCount, 2);
      expect(rig.grabber.isOpen, isTrue);
      rig.stop();
    });
  });

  test('a full disk ends the session with storageFull', () async {
    final rig = _withRig((rig) {
      rig.start();
      rig.vault.failNextPutWith = const CaptureWriteException(
        CaptureWriteProblem.storageFull,
      );
      rig.elapse(_s * 10);
      expect(rig.status.isRunning, isFalse);
      expect(rig.status.lastStop?.reason, CaptureStopReason.storageFull);
      expect(rig.status.capturedCount, 1);
      expect(rig.async.pendingTimers, isEmpty);
    });
    await _expectReleased(rig);
  });

  test('another failed write ends the session with an error', () async {
    final rig = _withRig((rig) {
      rig.vault.failNextPutWith = const CaptureWriteException(
        CaptureWriteProblem.failed,
      );
      rig.start();
      expect(rig.status.lastStop?.reason, CaptureStopReason.error);
      expect(rig.async.pendingTimers, isEmpty);
    });
    await _expectReleased(rig);
  });

  test('the source going away ends the session with system', () async {
    final rig = _withRig((rig) {
      rig
        ..start()
        ..elapse(_s * 10)
        ..grabber.endBySystem();
      rig.async.flushMicrotasks();
      expect(rig.status.isRunning, isFalse);
      expect(rig.status.lastStop?.reason, CaptureStopReason.system);
      expect(rig.status.capturedCount, 2);
      expect(rig.async.pendingTimers, isEmpty);
    });
    await _expectReleased(rig);
  });

  test(
    'stop ends with user, cancels the timer, and no frame follows',
    () async {
      final rig = _withRig((rig) {
        rig
          ..start()
          ..elapse(_s * 15)
          ..stop();
        expect(rig.status.phase, CapturePhase.idle);
        expect(rig.status.lastStop?.reason, CaptureStopReason.user);
        expect(rig.status.lastStop?.at, t0.add(_s * 15));
        expect(rig.status.capturedCount, 2);
        expect(rig.async.pendingTimers, isEmpty);
        final grabs = rig.grabber.grabCount;
        rig.elapse(const Duration(minutes: 5));
        expect(rig.grabber.grabCount, grabs);
        expect(rig.vault.length, 2);
        // A second stop does nothing.
        final stop = rig.status.lastStop;
        rig.stop();
        expect(rig.status.lastStop, stop);
      });
      await _expectReleased(rig);
    },
  );

  test('a frame being taken when the session stops is thrown away', () {
    _withRig((rig) {
      final gate = Completer<void>();
      rig.grabber.grabGate = gate.future;
      rig.start();
      expect(rig.grabber.grabCount, 1);
      rig.stop();
      gate.complete();
      rig.async.flushMicrotasks();
      expect(rig.vault.length, 0);
      expect(rig.status.capturedCount, 0);
    });
  });

  test('a new interval changes the cadence at once', () {
    _withRig((rig) {
      rig
        ..start(const CaptureConfig())
        ..elapse(_s * 30);
      expect(rig.status.capturedCount, 2); // 0 s and 30 s
      unawaited(rig.service.updateConfig(_every10s));
      rig.async.flushMicrotasks();
      expect(rig.status.capturedCount, 2); // 30 s was just now
      rig.elapse(_s * 10);
      expect(rig.status.capturedCount, 3); // 40 s; the old cadence says 60 s
      rig.elapse(_s * 10);
      expect(rig.status.capturedCount, 4);
      expect(rig.async.pendingTimers, hasLength(1));
      rig.stop();
    });
  });

  test('a new quality is used for the next frame', () {
    _withRig((rig) {
      rig.start();
      const better = CaptureConfig(intervalSeconds: 10, quality: 40);
      unawaited(rig.service.updateConfig(better));
      rig.async.flushMicrotasks();
      rig.elapse(_s * 10);
      final newest = rig.recordsNow().last;
      expect(newest.quality, 40);
      late List<int> bytes;
      unawaited(rig.vault.read(newest.id).then((b) => bytes = b));
      rig.async.flushMicrotasks();
      // The fake grabber fills a frame with the quality it was asked for.
      expect(bytes.toSet(), {40});
      expect(rig.recordsNow().first.quality, _every10s.quality);
      rig.stop();
    });
  });

  test('updateConfig while idle does nothing', () {
    _withRig((rig) {
      unawaited(rig.service.updateConfig(_every10s));
      rig.async.flushMicrotasks();
      expect(rig.status, CaptureStatus.idle);
      expect(rig.grabber.grabCount, 0);
      expect(rig.async.pendingTimers, isEmpty);
    });
  });

  test('a slow frame is not overlapped by the next tick', () {
    _withRig((rig) {
      final gate = Completer<void>();
      rig.grabber.grabGate = gate.future;
      rig.start();
      expect(rig.grabber.grabCount, 1);
      rig.elapse(_s * 35);
      expect(rig.grabber.grabCount, 1);
      expect(rig.status.capturedCount, 0);

      rig.grabber.grabGate = null;
      gate.complete();
      rig.async.flushMicrotasks();
      expect(rig.status.capturedCount, 1);
      // Dated when it was asked for, not when it arrived.
      expect(rig.status.lastCaptureAt, t0);

      rig.elapse(_s * 5); // the tick at 40 s
      expect(rig.grabber.grabCount, 2);
      expect(rig.status.capturedCount, 2);
      rig.stop();
    });
  });

  test('acknowledgeStop forgets how the last session ended', () {
    _withRig((rig) {
      rig.start();
      unawaited(rig.service.acknowledgeStop());
      rig.async.flushMicrotasks();
      expect(rig.status.isRunning, isTrue, reason: 'ignored while running');

      rig.stop();
      expect(rig.status.lastStop, isNotNull);
      unawaited(rig.service.acknowledgeStop());
      rig.async.flushMicrotasks();
      expect(rig.status.lastStop, isNull);
      expect(rig.status, CaptureStatus.idle);
    });
  });

  test('start while running is a no-op that answers started', () {
    _withRig((rig) {
      rig
        ..start()
        ..elapse(_s * 3);
      expect(
        rig.start(const CaptureConfig(intervalSeconds: 5)),
        CaptureStartOutcome.started,
      );
      expect(rig.grabber.openCount, 1);
      expect(rig.status.capturedCount, 1);
      expect(rig.async.pendingTimers, hasLength(1));
      // The first config still rules.
      rig.elapse(_s * 6);
      expect(rig.status.capturedCount, 1);
      rig.elapse(_s);
      expect(rig.status.capturedCount, 2);
      rig.stop();
    });
  });

  test('a new session after a stop starts counting from zero', () {
    _withRig((rig) {
      rig
        ..start()
        ..elapse(_s * 10)
        ..stop();
      expect(rig.start(), CaptureStartOutcome.started);
      expect(rig.status.capturedCount, 1);
      expect(rig.status.lastStop, isNull);
      expect(rig.grabber.openCount, 2);
      rig.stop();
    });
  });
}
