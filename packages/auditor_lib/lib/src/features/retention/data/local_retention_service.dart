import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/platform/capture_vault.dart';
import 'package:auditor_lib/src/core/platform/system_services.dart';
import 'package:clock/clock.dart';

/// Retention for platforms where only the running app can delete (desktop and
/// browser): list the vault, ask the pure policy what must go, delete it.
///
/// It needs no key. A capture is deleted by its name alone, so expired
/// captures go at start-up even while the app is still locked.
class LocalRetentionService implements RetentionService {
  LocalRetentionService({required this._vault, this._clock = const Clock()});

  final CaptureVault _vault;
  final Clock _clock;

  @override
  Future<void> configure(RetentionPolicy policy) async {}

  @override
  Future<SweepOutcome> sweep(RetentionPolicy policy) async {
    final plan = planRetention(
      now: _clock.now(),
      policy: policy,
      records: await _vault.list(),
    );
    if (plan.isEmpty) return SweepOutcome.nothing;
    await _vault.delete(plan.idsToDelete);
    return SweepOutcome(
      deletedCount: plan.deletions.length,
      freedBytes: plan.freedBytes,
    );
  }
}
