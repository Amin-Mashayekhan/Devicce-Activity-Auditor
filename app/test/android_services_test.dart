// The Dart half of the Android bridge, with the native half played by the
// test. What is checked here is the translation: an answer the native side
// could send, and what the app makes of it.

import 'dart:io';

import 'package:auditor_lib/auditor_lib.dart';
import 'package:device_auditor/src/platform/android/android_services.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _methods = MethodChannel('device_auditor/native');
const _events = EventChannel('device_auditor/events');

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;

  /// Calls the native side received, in order.
  late List<MethodCall> calls;

  /// Sends an event from the native side, once something listens.
  MockStreamHandlerEventSink? sink;

  void answerWith(Object? Function(MethodCall call) answer) {
    messenger.setMockMethodCallHandler(_methods, (call) async {
      calls.add(call);
      return answer(call);
    });
  }

  setUp(() {
    calls = [];
    sink = null;
    answerWith((_) => null);
    messenger.setMockStreamHandler(
      _events,
      MockStreamHandler.inline(onListen: (_, events) => sink = events),
    );
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(_methods, null)
      ..setMockStreamHandler(_events, null);
  });

  group('captureStatusFromNative', () {
    test('no answer reads as not running', () {
      final status = captureStatusFromNative(null);
      expect(status.phase, CapturePhase.idle);
      expect(status.lastStop, isNull);
      expect(status.capturedCount, 0);
    });

    test('a running session is read with its numbers', () {
      final status = captureStatusFromNative({
        'phase': 'running',
        'startedAtMs': 1000,
        'capturedCount': 7,
        'lastCaptureAtMs': 5000,
      });
      expect(status.isRunning, isTrue);
      expect(
        status.startedAt,
        DateTime.fromMillisecondsSinceEpoch(1000, isUtc: true),
      );
      expect(status.capturedCount, 7);
      expect(
        status.lastCaptureAt,
        DateTime.fromMillisecondsSinceEpoch(5000, isUtc: true),
      );
      expect(status.lastStop, isNull);
    });

    test('a phase it does not know reads as not running, never running', () {
      for (final phase in ['paused', '', null, 3]) {
        expect(
          captureStatusFromNative({'phase': phase}).phase,
          CapturePhase.idle,
        );
      }
    });

    test('each stop reason is read, with its time and detail', () {
      const reasons = {
        'user': CaptureStopReason.user,
        'system': CaptureStopReason.system,
        'storageFull': CaptureStopReason.storageFull,
        'error': CaptureStopReason.error,
      };
      for (final entry in reasons.entries) {
        final stop = captureStatusFromNative({
          'phase': 'idle',
          'stopReason': entry.key,
          'stopAtMs': 9000,
          'stopDetail': 'why',
        }).lastStop;
        expect(stop?.reason, entry.value);
        expect(
          stop?.at,
          DateTime.fromMillisecondsSinceEpoch(9000, isUtc: true),
        );
        expect(stop?.detail, 'why');
      }
    });

    test('a stop without a known reason or without a time is no stop', () {
      expect(
        captureStatusFromNative({'stopReason': 'bored', 'stopAtMs': 1})
            .lastStop,
        isNull,
      );
      expect(captureStatusFromNative({'stopReason': 'user'}).lastStop, isNull);
    });

    test('values of the wrong type are ignored, not thrown on', () {
      final status = captureStatusFromNative({
        'phase': 'running',
        'startedAtMs': 'soon',
        'capturedCount': '7',
        'lastCaptureAtMs': 1.5,
      });
      expect(status.isRunning, isTrue);
      expect(status.startedAt, isNull);
      expect(status.capturedCount, 0);
      expect(status.lastCaptureAt, isNull);
    });
  });

  group('usageLogFromNative', () {
    test('no answer is an empty log', () {
      final log = usageLogFromNative(null);
      expect(log.events, isEmpty);
      expect(log.labels, isEmpty);
    });

    test('events and labels are read in order', () {
      final log = usageLogFromNative({
        'events': [
          ['foreground', 1000, 'com.a'],
          ['background', 2000, 'com.a'],
          ['screenOff', 3000, null],
          ['screenOn', 4000, null],
          ['shutdown', 5000, null],
          ['startup', 6000, null],
        ],
        'labels': {'com.a': 'App A'},
      });
      expect(log.events.map((e) => e.type), [
        UsageEventType.foreground,
        UsageEventType.background,
        UsageEventType.screenOff,
        UsageEventType.screenOn,
        UsageEventType.shutdown,
        UsageEventType.startup,
      ]);
      expect(log.events.first.appId, 'com.a');
      expect(
        log.events.first.at,
        DateTime.fromMillisecondsSinceEpoch(1000, isUtc: true),
      );
      expect(log.events[2].appId, isNull);
      expect(log.labels, {'com.a': 'App A'});
    });

    test('entries it does not understand are skipped', () {
      final log = usageLogFromNative({
        'events': [
          ['foreground', 1000, 'com.a'],
          ['teleported', 1500, 'com.a'], // unknown type
          ['foreground', 'noon', 'com.b'], // no time
          ['foreground', 1700], // too short
          'nonsense',
          ['background', 2000, 'com.a'],
        ],
        'labels': {'com.a': 'App A', 7: 'seven', 'com.b': 9},
      });
      expect(log.events, hasLength(2));
      expect(log.events.last.type, UsageEventType.background);
      expect(log.labels, {'com.a': 'App A'});
    });
  });

  group('AndroidCaptureService', () {
    test('connect reads the status the service has right now', () async {
      answerWith(
        (call) => call.method == 'captureStatus'
            ? {'phase': 'running', 'capturedCount': 3}
            : null,
      );
      final service = AndroidCaptureService(AndroidBridge());
      expect(service.status.phase, CapturePhase.idle);
      await service.connect();
      expect(service.status.isRunning, isTrue);
      expect(service.status.capturedCount, 3);
    });

    test('connect survives a native side that fails', () async {
      answerWith((_) => throw PlatformException(code: 'boom'));
      final service = AndroidCaptureService(AndroidBridge());
      await service.connect();
      expect(service.status.phase, CapturePhase.idle);
    });

    test('status events are repeated; other events are not', () async {
      final service = AndroidCaptureService(AndroidBridge());
      await service.connect();
      await pumpEventQueue();
      final seen = <CaptureStatus>[];
      final subscription = service.statusChanges.listen(seen.add);
      sink!.success({'type': 'vault'});
      sink!.success({'type': 'status', 'phase': 'running', 'capturedCount': 1});
      sink!.success('not a map');
      await pumpEventQueue();
      expect(seen, hasLength(1));
      expect(seen.single.isRunning, isTrue);
      expect(service.status.capturedCount, 1);
      await subscription.cancel();
    });

    test('start sends the settings and reads each answer', () async {
      const config = CaptureConfig(
        intervalSeconds: 45,
        quality: 60,
        scalePercent: 50,
      );
      final service = AndroidCaptureService(AndroidBridge());
      const answers = {
        'started': CaptureStartOutcome.started,
        'consentDenied': CaptureStartOutcome.consentDenied,
        'failed': CaptureStartOutcome.failed,
        'something new': CaptureStartOutcome.failed,
      };
      for (final entry in answers.entries) {
        answerWith((_) => entry.key);
        expect(await service.start(config), entry.value);
      }
      expect(calls.last.method, 'captureStart');
      expect(calls.last.arguments, {
        'intervalSeconds': 45,
        'quality': 60,
        'scalePercent': 50,
      });
    });

    test('a start the native side throws on is a failed start', () async {
      answerWith((_) => throw PlatformException(code: 'boom'));
      final service = AndroidCaptureService(AndroidBridge());
      expect(
        await service.start(const CaptureConfig(quality: 60, scalePercent: 50)),
        CaptureStartOutcome.failed,
      );
    });

    test('stop, update and acknowledge reach the native side', () async {
      final service = AndroidCaptureService(AndroidBridge());
      await service.stop();
      await service.updateConfig(
        const CaptureConfig(
          intervalSeconds: 10,
          quality: 80,
          scalePercent: 100,
        ),
      );
      await service.acknowledgeStop();
      expect(calls.map((c) => c.method), [
        'captureStop',
        'captureUpdate',
        'captureAcknowledge',
      ]);
      expect(calls[1].arguments, {
        'intervalSeconds': 10,
        'quality': 80,
        'scalePercent': 100,
      });
    });
  });

  group('AndroidRetentionService', () {
    const policy = RetentionPolicy(
      maxAge: Duration(hours: 24),
      maxTotalBytes: 1000,
    );

    test('configure and sweep send the policy', () async {
      final service = AndroidRetentionService(AndroidBridge());
      await service.configure(policy);
      await service.sweep(policy);
      expect(calls.map((c) => c.method), [
        'retentionConfigure',
        'retentionSweep',
      ]);
      for (final call in calls) {
        expect(call.arguments, {
          'maxAgeMs': const Duration(hours: 24).inMilliseconds,
          'maxTotalBytes': 1000,
        });
      }
    });

    test('a pass that deleted something is reported with its size', () async {
      answerWith((_) => {'deleted': 4, 'freedBytes': 4096});
      final outcome = await AndroidRetentionService(AndroidBridge())
          .sweep(policy);
      expect(outcome.deletedCount, 4);
      expect(outcome.freedBytes, 4096);
    });

    test('nothing deleted, or no answer, is "nothing"', () async {
      final service = AndroidRetentionService(AndroidBridge());
      for (final answer in [
        null,
        {'deleted': 0, 'freedBytes': 0},
        {'deleted': 'many'},
      ]) {
        answerWith((_) => answer);
        expect((await service.sweep(policy)).deletedCount, 0);
      }
    });
  });

  group('AndroidUsageSource', () {
    test('only "granted" is access', () async {
      final source = AndroidUsageSource(AndroidBridge());
      answerWith((_) => 'granted');
      expect(await source.access(), UsageAccess.granted);
      for (final answer in ['denied', 'maybe', null]) {
        answerWith((_) => answer);
        expect(await source.access(), UsageAccess.denied);
      }
    });

    test('a query sends the span in milliseconds', () async {
      answerWith(
        (_) => {
          'events': [
            ['foreground', 1000, 'com.a'],
          ],
        },
      );
      final log = await AndroidUsageSource(AndroidBridge()).query(
        start: DateTime.fromMillisecondsSinceEpoch(500, isUtc: true),
        end: DateTime.fromMillisecondsSinceEpoch(2500, isUtc: true),
      );
      expect(calls.single.method, 'usageQuery');
      expect(calls.single.arguments, {'startMs': 500, 'endMs': 2500});
      expect(log.events, hasLength(1));
    });
  });

  group('AndroidBiometricGate', () {
    test('availability is false unless the native side says true', () async {
      final gate = AndroidBiometricGate(AndroidBridge());
      answerWith((_) => true);
      expect(await gate.isAvailable(), isTrue);
      answerWith((_) => false);
      expect(await gate.isAvailable(), isFalse);
      answerWith((_) => null);
      expect(await gate.isAvailable(), isFalse);
      answerWith((_) => throw PlatformException(code: 'boom'));
      expect(await gate.isAvailable(), isFalse);
    });

    test('only "success" opens; everything else does not', () async {
      final gate = AndroidBiometricGate(AndroidBridge());
      const answers = {
        'success': BiometricOutcome.success,
        'unavailable': BiometricOutcome.unavailable,
        'failed': BiometricOutcome.failed,
        'SUCCESS': BiometricOutcome.failed,
      };
      for (final entry in answers.entries) {
        answerWith((_) => entry.key);
        expect(await gate.authenticate('Unlock'), entry.value);
      }
      expect(calls.last.arguments, {'title': 'Unlock'});
      answerWith((_) => null);
      expect(await gate.authenticate('Unlock'), BiometricOutcome.failed);
      answerWith((_) => throw PlatformException(code: 'boom'));
      expect(await gate.authenticate('Unlock'), BiometricOutcome.failed);
    });
  });

  group('AndroidCaptureVault', () {
    late Directory base;
    late Directory folder;
    const name = 'cap1_1800000000000_540x1200_q60_s50_b5.webp';

    setUp(() async {
      base = await Directory.systemTemp.createTemp('daa_android_');
      folder = Directory(p.join(base.path, 'captures'))..createSync();
      // What the native service would have written: sealed bytes.
      File(p.join(folder.path, name)).writeAsBytesSync([9, 9, 9, 9, 9]);
    });

    tearDown(() async {
      if (base.existsSync()) await base.delete(recursive: true);
    });

    test('lists the files the native service wrote', () async {
      final vault = AndroidCaptureVault(
        directory: folder,
        bridge: AndroidBridge(),
      );
      final records = await vault.list();
      expect(records.single.id, name);
      expect(records.single.width, 540);
    });

    test('read hands the sealed bytes over and returns the picture', () async {
      answerWith((_) => Uint8List.fromList([1, 2, 3]));
      final vault = AndroidCaptureVault(
        directory: folder,
        bridge: AndroidBridge(),
      );
      expect(await vault.read(name), [1, 2, 3]);
      expect(calls.single.method, 'vaultOpen');
      expect(calls.single.arguments, [9, 9, 9, 9, 9]);
    });

    test('a capture the native side cannot open reads as damaged', () async {
      answerWith((_) => throw PlatformException(code: 'damaged'));
      final vault = AndroidCaptureVault(
        directory: folder,
        bridge: AndroidBridge(),
      );
      await expectLater(
        vault.read(name),
        throwsA(
          isA<CaptureReadException>().having(
            (e) => e.problem,
            'problem',
            CaptureReadProblem.damaged,
          ),
        ),
      );
    });

    test('changes come from this app and from the native side', () async {
      final vault = AndroidCaptureVault(
        directory: folder,
        bridge: AndroidBridge(),
      );
      var changes = 0;
      final subscription = vault.changes.listen((_) => changes++);
      await pumpEventQueue();
      sink!.success({'type': 'vault'});
      sink!.success({'type': 'status', 'phase': 'running'});
      await pumpEventQueue();
      expect(changes, 1, reason: 'a status event is not a vault change');
      await vault.delete([name]);
      await pumpEventQueue();
      expect(changes, 2);
      expect(await vault.list(), isEmpty);
      await subscription.cancel();
    });
  });
}
