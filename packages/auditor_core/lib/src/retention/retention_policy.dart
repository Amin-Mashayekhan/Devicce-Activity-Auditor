import 'package:auditor_core/src/capture/capture_record.dart';
import 'package:meta/meta.dart';

/// How long captures live and how much room they may take.
@immutable
class RetentionPolicy {
  const RetentionPolicy({required this.maxAge, this.maxTotalBytes});

  /// A capture older than this is deleted. One that is exactly this old is
  /// still kept: the window is closed at its far end.
  final Duration maxAge;

  /// Upper bound on the bytes all captures may take together, or null for no
  /// bound. When the bound is exceeded the oldest captures go first.
  final int? maxTotalBytes;

  @override
  bool operator ==(Object other) =>
      other is RetentionPolicy &&
      other.maxAge == maxAge &&
      other.maxTotalBytes == maxTotalBytes;

  @override
  int get hashCode => Object.hash(maxAge, maxTotalBytes);
}

enum DeletionReason {
  /// Older than the retention window.
  expired,

  /// Inside the window, but the storage cap forced the oldest out.
  overCap,
}

@immutable
class RetentionDeletion {
  const RetentionDeletion(this.id, this.reason, this.byteSize);

  final String id;
  final DeletionReason reason;
  final int byteSize;
}

/// The outcome of applying a [RetentionPolicy] to a set of captures.
@immutable
class RetentionPlan {
  const RetentionPlan({
    required this.deletions,
    required this.keptCount,
    required this.keptBytes,
  });

  /// What to delete, oldest first.
  final List<RetentionDeletion> deletions;
  final int keptCount;
  final int keptBytes;

  Iterable<String> get idsToDelete => deletions.map((d) => d.id);

  int get freedBytes => deletions.fold(0, (sum, d) => sum + d.byteSize);

  bool get isEmpty => deletions.isEmpty;
}

/// Decides which of [records] must be deleted at [now].
///
/// Two rules, applied in this order:
///
/// 1. Age. A capture whose age is greater than [RetentionPolicy.maxAge] goes.
/// 2. Size. If what is left still exceeds [RetentionPolicy.maxTotalBytes],
///    the oldest remaining captures go until it fits.
///
/// Age is measured on UTC instants, so a change of time zone or a
/// daylight-saving switch never moves a capture across the boundary.
///
/// A capture dated after [now] (the clock was set back since it was taken) is
/// not expired by the age rule, because its real age cannot be known. It is
/// still subject to the size rule, which is what bounds such captures.
///
/// The function only reads its arguments; calling it again with the same
/// values gives the same plan, so it is safe to run often and from several
/// triggers.
RetentionPlan planRetention({
  required DateTime now,
  required RetentionPolicy policy,
  required Iterable<CaptureRecord> records,
}) {
  final sorted = records.toList()
    ..sort((a, b) {
      final byTime = a.takenAt.compareTo(b.takenAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });

  final deletions = <RetentionDeletion>[];
  final kept = <CaptureRecord>[];
  var keptBytes = 0;

  for (final record in sorted) {
    if (now.difference(record.takenAt) > policy.maxAge) {
      deletions.add(
        RetentionDeletion(record.id, DeletionReason.expired, record.byteSize),
      );
    } else {
      kept.add(record);
      keptBytes += record.byteSize;
    }
  }

  final cap = policy.maxTotalBytes;
  var firstKept = 0;
  if (cap != null) {
    while (keptBytes > cap && firstKept < kept.length) {
      final record = kept[firstKept];
      deletions.add(
        RetentionDeletion(record.id, DeletionReason.overCap, record.byteSize),
      );
      keptBytes -= record.byteSize;
      firstKept++;
    }
  }

  return RetentionPlan(
    deletions: List.unmodifiable(deletions),
    keptCount: kept.length - firstKept,
    keptBytes: keptBytes,
  );
}
