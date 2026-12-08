import 'package:meta/meta.dart';

/// One uninterrupted stretch of an app being in front.
@immutable
class UsageSession {
  const UsageSession({
    required this.appId,
    required this.start,
    required this.end,
    this.ongoing = false,
  });

  final String appId;
  final DateTime start;
  final DateTime end;

  /// True when the app was still in front at the end of the report: [end] is
  /// then the moment the report was made, not the moment the app was left.
  final bool ongoing;

  Duration get duration => end.difference(start);

  @override
  bool operator ==(Object other) =>
      other is UsageSession &&
      other.appId == appId &&
      other.start == start &&
      other.end == end &&
      other.ongoing == ongoing;

  @override
  int get hashCode => Object.hash(appId, start, end, ongoing);

  @override
  String toString() =>
      'UsageSession($appId, $start -> $end${ongoing ? ', ongoing' : ''})';
}

/// The sum of an app's sessions inside the report window.
@immutable
class AppUsageTotal {
  const AppUsageTotal({
    required this.appId,
    required this.total,
    required this.sessionCount,
    required this.lastUsed,
  });

  final String appId;
  final Duration total;
  final int sessionCount;

  /// End of the app's latest session.
  final DateTime lastUsed;
}

@immutable
class UsageReport {
  const UsageReport({
    required this.windowStart,
    required this.windowEnd,
    required this.sessions,
    required this.totals,
  });

  final DateTime windowStart;

  /// End of the reported span: the earlier of the requested end and "now".
  final DateTime windowEnd;

  /// Sessions in the order they happened.
  final List<UsageSession> sessions;

  /// One entry per app, longest total first.
  final List<AppUsageTotal> totals;

  Duration get totalDuration =>
      totals.fold(Duration.zero, (sum, t) => sum + t.total);

  bool get isEmpty => sessions.isEmpty;
}
