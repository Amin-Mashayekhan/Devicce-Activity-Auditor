import 'dart:async';
import 'dart:typed_data';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/platform/capture_vault.dart';
import 'package:auditor_lib/src/core/platform/fakes/memory_capture_vault.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/features/gallery/application/captures_provider.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/unit_harness.dart';

/// A memory vault that counts how often it is listed, and can hold a listing
/// back to stand for a slow disk.
class _CountingVault implements CaptureVault {
  _CountingVault(this.inner);

  final MemoryCaptureVault inner;
  int listCalls = 0;

  /// When set, a listing takes its snapshot at once but is delivered only
  /// when this completes.
  Future<void>? listGate;

  @override
  Future<List<CaptureRecord>> list() async {
    listCalls++;
    final snapshot = await inner.list();
    final gate = listGate;
    if (gate != null) await gate;
    return snapshot;
  }

  @override
  Future<Uint8List> read(String id) => inner.read(id);

  @override
  Future<void> delete(Iterable<String> ids) => inner.delete(ids);

  @override
  Stream<void> get changes => inner.changes;
}

const Duration _gap = CapturesController.minReloadGap;
const Duration _ms = Duration(milliseconds: 1);

void main() {
  late MemoryCaptureVault memory;
  late _CountingVault vault;

  setUp(() {
    memory = MemoryCaptureVault();
    vault = _CountingVault(memory);
  });

  ProviderContainer start(FakeAsync async) {
    final c = makeContainer([
      captureVaultProvider.overrideWithValue(vault),
      clockProvider.overrideWithValue(fakeTimeClock(async)),
    ])..listen(capturesProvider, (_, _) {});
    async.flushMicrotasks();
    return c;
  }

  List<CaptureRecord> listed(ProviderContainer c) =>
      c.read(capturesProvider).requireValue;

  CaptureRecord seedAt(Duration offset, {int byteSize = 1000}) =>
      memory.seed(takenAt: t0.add(offset), byteSize: byteSize);

  test('the list is newest first, ties broken by id', () {
    fakeAsync((async) {
      final old = seedAt(-const Duration(hours: 2));
      final newest = seedAt(Duration.zero, byteSize: 100);
      final tie = seedAt(Duration.zero, byteSize: 200);
      final middle = seedAt(-const Duration(hours: 1));
      final c = start(async);
      final ids = [newest.id, tie.id]..sort((a, b) => b.compareTo(a));
      expect(listed(c).map((r) => r.id), [...ids, middle.id, old.id]);
    });
  });

  test('a change in the vault is picked up', () {
    fakeAsync((async) {
      final c = start(async);
      expect(listed(c), isEmpty);
      async.elapse(const Duration(minutes: 1));
      final added = seedAt(const Duration(minutes: 1));
      async.elapse(Duration.zero);
      expect(listed(c), [added]);
    });
  });

  test('a burst of changes inside the gap is one reload at its end, with all of them', () {
    fakeAsync((async) {
      final c = start(async);
      expect(vault.listCalls, 1);
      final added = <CaptureRecord>[];
      for (var i = 0; i < 5; i++) {
        added.add(seedAt(Duration(milliseconds: 500 * i)));
        async.elapse(const Duration(milliseconds: 500));
      }
      // 2.5 s since the first load: still inside the gap.
      expect(vault.listCalls, 1);
      expect(listed(c), isEmpty);

      async.elapse(_gap - const Duration(milliseconds: 2500) - _ms);
      expect(vault.listCalls, 1);
      async.elapse(_ms);
      expect(vault.listCalls, 2);
      expect(listed(c).toSet(), added.toSet());

      // Nothing more is pending.
      async.elapse(_gap * 10);
      expect(vault.listCalls, 2);
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('a change that arrives during a reload is not lost', () {
    fakeAsync((async) {
      final c = start(async);
      async.elapse(_gap * 2);
      final gate = Completer<void>();
      vault.listGate = gate.future;
      final first = seedAt(Duration.zero);
      async.elapse(Duration.zero);
      expect(vault.listCalls, 2, reason: 'a reload is under way');

      final second = seedAt(const Duration(seconds: 1));
      vault.listGate = null;
      gate.complete();
      async.flushMicrotasks();
      // The reload that was under way had only the first.
      expect(listed(c), [first]);

      async.elapse(_gap);
      expect(vault.listCalls, 3);
      expect(listed(c), [second, first]);
    });
  });

  test('delete updates the list at once, without waiting for the gap', () {
    fakeAsync((async) {
      final a = seedAt(Duration.zero);
      final b = seedAt(const Duration(seconds: 30));
      final c = start(async);
      expect(listed(c), [b, a]);

      unawaited(c.read(capturesProvider.notifier).delete([b.id]));
      async.flushMicrotasks();
      expect(listed(c), [a]);
      expect(memory.length, 1);
    });
  });

  test('deleteAll empties the list at once', () {
    fakeAsync((async) {
      seedAt(Duration.zero);
      seedAt(const Duration(seconds: 30));
      final c = start(async);
      unawaited(c.read(capturesProvider.notifier).deleteAll());
      async.flushMicrotasks();
      expect(listed(c), isEmpty);
      expect(memory.length, 0);
    });
  });

  test('captureStatsProvider totals what is stored', () {
    fakeAsync((async) {
      final c = start(async);
      expect(
        identical(c.read(captureStatsProvider), CaptureStats.none),
        isTrue,
      );

      final first = seedAt(-const Duration(days: 2));
      seedAt(-const Duration(days: 1), byteSize: 2000);
      final last = seedAt(Duration.zero, byteSize: 3000);
      unawaited(c.read(capturesProvider.notifier).refresh());
      async.flushMicrotasks();

      final stats = c.read(captureStatsProvider);
      expect(stats.count, 3);
      expect(stats.totalBytes, 6000);
      expect(stats.oldest, first.takenAt);
      expect(stats.newest, last.takenAt);
    });
  });

  test('calibrationProvider is null with no captures, measured with some', () {
    fakeAsync((async) {
      final c = start(async);
      expect(c.read(calibrationProvider), isNull);

      memory.seed(takenAt: t0, width: 648, height: 1440, byteSize: 90000);
      unawaited(c.read(capturesProvider.notifier).refresh());
      async.flushMicrotasks();
      final calibration = c.read(calibrationProvider);
      expect(calibration, isNotNull);
      expect(calibration!.sampleCount, 1);
      expect(calibration.sourcePixels, 1080 * 2400);
    });
  });

  test('storageEstimateProvider follows a change of settings', () {
    fakeAsync((async) {
      final c = start(async)..listen(storageEstimateProvider, (_, _) {});
      final before = c.read(storageEstimateProvider);
      const defaults = AuditSettings();
      expect(
        before.capturesPerDay,
        defaults.activeHoursPerDay * 3600 / defaults.intervalSeconds,
      );

      c
          .read(settingsControllerProvider.notifier)
          .setIntervalSeconds(defaults.intervalSeconds * 2);
      final after = c.read(storageEstimateProvider);
      expect(after.capturesPerDay, before.capturesPerDay / 2);
      expect(after.bytesPerDay, closeTo(before.bytesPerDay / 2, 1));

      c.read(settingsControllerProvider.notifier).setRetentionDays(14);
      expect(
        c.read(storageEstimateProvider).steadyStateBytes,
        after.bytesPerDay * 14,
      );
    });
  });
}
