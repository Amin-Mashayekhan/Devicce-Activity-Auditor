import 'dart:async';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

/// The stored captures, newest first.
///
/// The list follows the vault: when captures are added or deleted it is read
/// again. A running session adds a capture every few seconds, so reloads are
/// spaced at least [minReloadGap] apart; a change that arrives sooner is
/// served by one reload at the end of the gap, never dropped.
class CapturesController extends AsyncNotifier<List<CaptureRecord>> {
  static const Duration minReloadGap = Duration(seconds: 3);

  Timer? _pending;
  DateTime? _lastLoadAt;
  bool _loading = false;
  bool _dirty = false;

  @override
  Future<List<CaptureRecord>> build() async {
    final vault = ref.watch(captureVaultProvider);
    final subscription = vault.changes.listen((_) => _onChanged());
    ref.onDispose(() {
      _pending?.cancel();
      unawaited(subscription.cancel());
    });
    return await _load();
  }

  Future<List<CaptureRecord>> _load() async {
    _lastLoadAt = ref.read(clockProvider).now();
    final records = await ref.read(captureVaultProvider).list();
    return records..sort((a, b) {
      final byTime = b.takenAt.compareTo(a.takenAt);
      return byTime != 0 ? byTime : b.id.compareTo(a.id);
    });
  }

  void _onChanged() {
    if (_loading) {
      _dirty = true;
      return;
    }
    if (_pending != null) return;
    final last = _lastLoadAt;
    final since = last == null
        ? minReloadGap
        : ref.read(clockProvider).now().difference(last);
    final wait = since >= minReloadGap || since.isNegative
        ? Duration.zero
        : minReloadGap - since;
    _pending = Timer(wait, () {
      _pending = null;
      unawaited(_reload());
    });
  }

  Future<void> _reload() async {
    _loading = true;
    try {
      final records = await _load();
      if (ref.mounted) state = AsyncData(records);
    } on Object catch (e, stack) {
      if (ref.mounted) state = AsyncError(e, stack);
    } finally {
      _loading = false;
    }
    if (_dirty && ref.mounted) {
      _dirty = false;
      _onChanged();
    }
  }

  /// Reads the vault again now, for pull-to-refresh and for retry.
  Future<void> refresh() => _reload();

  /// Deletes captures the user picked. The list is read again at once: what
  /// the user deleted must not stay on screen for the length of the gap.
  Future<void> delete(Iterable<String> ids) async {
    await ref.read(captureVaultProvider).delete(ids);
    if (ref.mounted) await _reload();
  }

  /// Deletes every capture.
  Future<void> deleteAll() async {
    final vault = ref.read(captureVaultProvider);
    final records = await vault.list();
    await vault.delete(records.map((r) => r.id));
    if (ref.mounted) await _reload();
  }
}

final capturesProvider =
    AsyncNotifierProvider<CapturesController, List<CaptureRecord>>(
      CapturesController.new,
    );

/// Counts and sizes of what is stored.
@immutable
class CaptureStats {
  const CaptureStats({
    required this.count,
    required this.totalBytes,
    this.oldest,
    this.newest,
  });

  static const CaptureStats none = CaptureStats(count: 0, totalBytes: 0);

  final int count;
  final int totalBytes;
  final DateTime? oldest;
  final DateTime? newest;
}

final captureStatsProvider = Provider<CaptureStats>((ref) {
  final records = ref.watch(capturesProvider).value;
  if (records == null || records.isEmpty) return CaptureStats.none;
  var bytes = 0;
  for (final record in records) {
    bytes += record.byteSize;
  }
  return CaptureStats(
    count: records.length,
    totalBytes: bytes,
    oldest: records.last.takenAt,
    newest: records.first.takenAt,
  );
});

/// What the stored captures say about this device's screen and content, for
/// the storage estimate. Null until a first capture exists.
final calibrationProvider = Provider<Calibration?>((ref) {
  final records = ref.watch(capturesProvider).value;
  if (records == null || records.isEmpty) return null;
  // The list is newest first; the calibration needs only its head.
  return Calibration.fromRecords(records.take(50));
});

/// The storage the current settings will use.
final storageEstimateProvider = Provider<StorageEstimate>((ref) {
  final settings = ref.watch(settingsControllerProvider);
  final calibration = ref.watch(calibrationProvider);
  return estimateStorage(
    intervalSeconds: settings.intervalSeconds,
    bytesPerCapture: estimateBytesPerCapture(
      quality: settings.quality,
      scalePercent: settings.scalePercent,
      calibration: calibration,
    ),
    activeHoursPerDay: settings.activeHoursPerDay,
    retentionDays: settings.retentionDays,
    capBytes: settings.storageCapBytes,
  );
});
