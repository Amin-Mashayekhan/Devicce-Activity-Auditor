import 'dart:async';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/app/app_coordinator.dart';
import 'package:auditor_lib/src/core/crypto/vault_cipher.dart';
import 'package:auditor_lib/src/core/logging/app_log.dart';
import 'package:auditor_lib/src/core/notices/app_notices.dart';
import 'package:auditor_lib/src/core/platform/document_store.dart';
import 'package:auditor_lib/src/core/platform/fakes/fake_services.dart';
import 'package:auditor_lib/src/core/platform/fakes/memory_capture_vault.dart';
import 'package:auditor_lib/src/core/platform/fakes/memory_document_store.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/platform/screen_capture_service.dart';
import 'package:auditor_lib/src/core/platform/system_services.dart';
import 'package:auditor_lib/src/features/retention/data/local_retention_service.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/unit_harness.dart';

/// The real retention service, with a record of what it was asked.
class _RecordingRetention implements RetentionService {
  _RecordingRetention(this._inner);

  final RetentionService _inner;
  final List<RetentionPolicy> configured = [];
  final List<RetentionPolicy> swept = [];

  @override
  Future<void> configure(RetentionPolicy policy) {
    configured.add(policy);
    return _inner.configure(policy);
  }

  @override
  Future<SweepOutcome> sweep(RetentionPolicy policy) {
    swept.add(policy);
    return _inner.sweep(policy);
  }
}

/// A retention service that fails at everything.
class _ThrowingRetention implements RetentionService {
  int calls = 0;

  @override
  Future<void> configure(RetentionPolicy policy) async {
    calls++;
    throw StateError('configure failed');
  }

  @override
  Future<SweepOutcome> sweep(RetentionPolicy policy) {
    calls++;
    // Synchronously, not only as a failed future.
    throw StateError('sweep failed');
  }
}

List<String> _sortedIds(Iterable<CaptureRecord> records) =>
    records.map((r) => r.id).toList()..sort();

/// Whether [future] completed without an error once microtasks ran.
bool _completesCleanly(FakeAsync async, Future<void> future) {
  var done = false;
  unawaited(future.then((_) => done = true));
  async.flushMicrotasks();
  return done;
}

void main() {
  group('LocalRetentionService', () {
    const day = Duration(days: 1);

    test(
      'deletes the expired, then the oldest over the cap, as planned',
      () async {
        final vault = MemoryCaptureVault();
        final expired = vault.seed(takenAt: t0.subtract(day * 10));
        final exactlyMaxAge = vault.seed(takenAt: t0.subtract(day * 7));
        final threeDays = vault.seed(takenAt: t0.subtract(day * 3));
        final oneDay = vault.seed(takenAt: t0.subtract(day), byteSize: 700);
        final fresh = vault.seed(takenAt: t0, byteSize: 800);
        const policy = RetentionPolicy(
          maxAge: Duration(days: 7),
          maxTotalBytes: 1600,
        );

        final plan = planRetention(
          now: t0,
          policy: policy,
          records: await vault.list(),
        );
        final service = LocalRetentionService(
          vault: vault,
          clock: Clock.fixed(t0),
        );
        final outcome = await service.sweep(policy);

        // Age takes the ten-day one (the seven-day one is exactly at the limit
        // and stays). 1000 + 1000 + 700 + 800 = 3500 is left, over the cap of
        // 1600: the two oldest go, leaving 1500.
        expect(plan.idsToDelete, [expired.id, exactlyMaxAge.id, threeDays.id]);
        expect(outcome.deletedCount, 3);
        expect(outcome.freedBytes, 3000);
        expect(outcome.freedBytes, plan.freedBytes);
        expect(_sortedIds(await vault.list()), _sortedIds([oneDay, fresh]));
      },
    );

    test(
      'with nothing to delete it answers nothing and touches nothing',
      () async {
        final vault = MemoryCaptureVault()
          ..seed(takenAt: t0.subtract(const Duration(hours: 1)))
          // Dated in the future: the clock was set back. Not expired by age.
          ..seed(takenAt: t0.add(const Duration(days: 30)));
        var changes = 0;
        final subscription = vault.changes.listen((_) => changes++);
        addTearDown(subscription.cancel);

        final outcome = await LocalRetentionService(
          vault: vault,
          clock: Clock.fixed(t0),
        ).sweep(const RetentionPolicy(maxAge: Duration(days: 1)));
        await pumpEventQueue();
        expect(outcome, same(SweepOutcome.nothing));
        expect(vault.length, 2);
        expect(changes, 0);
      },
    );

    test('the age limit is measured on the injected clock', () async {
      final vault = MemoryCaptureVault()..seed(takenAt: t0);
      const policy = RetentionPolicy(maxAge: Duration(days: 1));
      final service = LocalRetentionService(
        vault: vault,
        clock: Clock.fixed(t0.add(const Duration(days: 1))),
      );
      expect((await service.sweep(policy)).deletedCount, 0);
      final later = LocalRetentionService(
        vault: vault,
        clock: Clock.fixed(t0.add(const Duration(days: 1, milliseconds: 1))),
      );
      expect((await later.sweep(policy)).deletedCount, 1);
      expect(vault.length, 0);
    });
  });

  group('AppCoordinator', () {
    late MemoryCaptureVault vault;
    late FakeScreenCaptureService capture;
    late FakeCaptureIndicator indicator;
    late AppLog log;

    setUp(() {
      vault = MemoryCaptureVault();
      indicator = FakeCaptureIndicator();
    });

    /// The container the app would have, with the coordinator started.
    /// Without [retention] it uses the real [LocalRetentionService] on
    /// [vault], from the default provider.
    ProviderContainer start(
      FakeAsync async, {
      RetentionService? retention,
      AuditSettings settings = const AuditSettings(),
      Set<AppNotice> notices = const {},
      MemoryDocumentStore? documents,
      VaultKeyHolder? keys,
    }) {
      final clock = fakeTimeClock(async);
      capture = FakeScreenCaptureService(now: clock.now);
      log = AppLog(clock: clock);
      final container = makeContainer([
        clockProvider.overrideWithValue(clock),
        appLogProvider.overrideWithValue(log),
        captureVaultProvider.overrideWithValue(vault),
        screenCaptureServiceProvider.overrideWithValue(capture),
        captureIndicatorProvider.overrideWithValue(indicator),
        initialSettingsProvider.overrideWithValue(settings),
        initialNoticesProvider.overrideWithValue(notices),
        if (documents != null)
          documentStoreProvider.overrideWithValue(documents),
        if (keys != null) vaultKeyHolderProvider.overrideWithValue(keys),
        if (retention != null)
          retentionServiceProvider.overrideWithValue(retention),
      ])..read(appCoordinatorProvider);
      async.flushMicrotasks();
      return container;
    }

    test('holds retention while the settings are in doubt, and runs it '
        'when the notice is dismissed', () {
      fakeAsync((async) {
        final retention = _RecordingRetention(_NoopRetention());
        final documents = MemoryDocumentStore({
          DocumentNames.retentionHold: '{"held":true}',
        });
        final c = start(
          async,
          retention: retention,
          notices: {AppNotice.settingsFileDamaged},
          documents: documents,
        );
        expect(retention.configured, isEmpty);
        expect(retention.swept, isEmpty);

        async.elapse(AppCoordinator.sweepEvery * 2);
        c.read(settingsControllerProvider.notifier).setRetentionDays(3);
        async.flushMicrotasks();
        expect(retention.configured, isEmpty);
        expect(retention.swept, isEmpty);

        c
            .read(appNoticesProvider.notifier)
            .dismiss(AppNotice.settingsFileDamaged);
        async.flushMicrotasks();
        expect(
          documents.documents.containsKey(DocumentNames.retentionHold),
          isFalse,
        );
        expect(retention.configured.single.maxAge, const Duration(days: 3));
        expect(retention.swept, hasLength(1));
      });
    });

    test('forgets the vault key when a session ends while locked', () {
      fakeAsync((async) {
        final keys = VaultKeyHolder();
        start(async, keys: keys);
        keys.set(List.filled(32, 7));
        unawaited(capture.start(const CaptureConfig()));
        async.flushMicrotasks();
        expect(keys.hasKey, isTrue);

        unawaited(capture.stop());
        async.flushMicrotasks();
        expect(keys.hasKey, isFalse);
      });
    });

    test('sweeps at start-up', () {
      fakeAsync((async) {
        final retention = _RecordingRetention(
          LocalRetentionService(vault: vault, clock: fakeTimeClock(async)),
        );
        vault
          ..seed(takenAt: t0.subtract(const Duration(days: 30)))
          ..seed(takenAt: t0);
        start(async, retention: retention);
        const policy = AuditSettings();
        expect(retention.configured, [policy.retentionPolicy]);
        expect(retention.swept, [policy.retentionPolicy]);
        expect(vault.length, 1);
        expect(log.entries.map((e) => e.topic), contains('retention'));
      });
    });

    test('sweeps again when the retention setting changes, and only then', () {
      fakeAsync((async) {
        final retention = _RecordingRetention(_NoopRetention());
        final c = start(async, retention: retention);
        expect(retention.swept, hasLength(1));

        c.read(settingsControllerProvider.notifier).setRetentionDays(3);
        async.flushMicrotasks();
        expect(retention.configured, hasLength(2));
        expect(retention.configured.last.maxAge, const Duration(days: 3));
        expect(retention.swept, hasLength(2));
        expect(retention.swept.last.maxAge, const Duration(days: 3));

        c
            .read(settingsControllerProvider.notifier)
            .setStorageCapBytes(ByteUnits.gib);
        async.flushMicrotasks();
        expect(retention.swept, hasLength(3));
        expect(retention.swept.last.maxTotalBytes, ByteUnits.gib);

        // Not a retention setting.
        c.read(settingsControllerProvider.notifier).setQuality(40);
        async.flushMicrotasks();
        expect(retention.swept, hasLength(3));
      });
    });

    test('sweeps every sweepEvery while the app runs', () {
      fakeAsync((async) {
        final retention = _RecordingRetention(_NoopRetention());
        final c = start(async, retention: retention);
        expect(retention.swept, hasLength(1));
        async.elapse(AppCoordinator.sweepEvery - const Duration(seconds: 1));
        expect(retention.swept, hasLength(1));
        async.elapse(const Duration(seconds: 1));
        expect(retention.swept, hasLength(2));
        async.elapse(AppCoordinator.sweepEvery * 3);
        expect(retention.swept, hasLength(5));

        // The timer goes with the container.
        c.dispose();
        expect(async.pendingTimers, isEmpty);
      });
    });

    test(
      'a capture that ages out while the app runs is deleted by the timer',
      () {
        fakeAsync((async) {
          start(async, settings: const AuditSettings(retentionDays: 1));
          vault.seed(takenAt: t0);
          async.elapse(const Duration(days: 1));
          expect(vault.length, 1);
          async.elapse(AppCoordinator.sweepEvery);
          expect(vault.length, 0);
        });
      },
    );

    test('pushes a changed capture config to a running session', () {
      fakeAsync((async) {
        final c = start(async);
        unawaited(capture.start(const CaptureConfig()));
        async.flushMicrotasks();
        expect(capture.configs, [const CaptureConfig()]);

        c.read(settingsControllerProvider.notifier).setIntervalSeconds(10);
        async.flushMicrotasks();
        expect(capture.configs.last, const CaptureConfig(intervalSeconds: 10));

        c.read(settingsControllerProvider.notifier).setQuality(40);
        async.flushMicrotasks();
        expect(
          capture.configs.last,
          const CaptureConfig(intervalSeconds: 10, quality: 40),
        );

        // A setting that is not about capture is not pushed.
        c.read(settingsControllerProvider.notifier).setRetentionDays(2);
        async.flushMicrotasks();
        expect(capture.configs, hasLength(3));
      });
    });

    test("the app's capturing sign follows the session", () {
      fakeAsync((async) {
        start(async);
        expect(indicator.states, [false]);

        unawaited(capture.start(const CaptureConfig()));
        async.flushMicrotasks();
        expect(indicator.states, [false, true]);

        // A stored frame is not a change of the sign.
        capture.frameStored();
        async.flushMicrotasks();
        expect(indicator.states, [false, true]);

        unawaited(capture.stop());
        async.flushMicrotasks();
        expect(indicator.states, [false, true, false]);

        unawaited(capture.start(const CaptureConfig()));
        async.flushMicrotasks();
        capture.endSession(CaptureStopReason.system);
        async.flushMicrotasks();
        expect(indicator.states, [false, true, false, true, false]);
      });
    });

    test(
      'a retention service that throws never throws out of the coordinator',
      () {
        fakeAsync((async) {
          final retention = _ThrowingRetention();
          final c = start(async, retention: retention);
          expect(retention.calls, 2); // configure and sweep
          c.read(settingsControllerProvider.notifier).setRetentionDays(3);
          async
            ..flushMicrotasks()
            ..elapse(AppCoordinator.sweepEvery);
          expect(retention.calls, 5);
          expect(
            _completesCleanly(async, c.read(appCoordinatorProvider).sweepNow()),
            isTrue,
          );
          expect(retention.calls, 6);
          expect(
            log.entries.where(
              (e) => e.level == LogLevel.warning && e.topic == 'retention',
            ),
            hasLength(6),
          );
          // The rest of the wiring still works.
          unawaited(capture.start(const CaptureConfig()));
          async.flushMicrotasks();
          expect(indicator.states.last, isTrue);
        });
      },
    );
  });
}

/// A retention service that deletes nothing, for counting the passes.
class _NoopRetention implements RetentionService {
  @override
  Future<void> configure(RetentionPolicy policy) async {}

  @override
  Future<SweepOutcome> sweep(RetentionPolicy policy) async =>
      SweepOutcome.nothing;
}
