import 'package:auditor_core/src/usage/usage_event.dart';
import 'package:auditor_core/src/usage/usage_report.dart';

/// Two sessions of the same app this close together are one session. Moving
/// from one screen of an app to another is logged by the system as "left"
/// followed at once by "came to front", and the user did not leave the app.
const Duration defaultSessionMergeGap = Duration(seconds: 2);

/// Turns the raw usage log into sessions and per-app totals for the span
/// [windowStart]..[windowEnd].
///
/// [events] may be unsorted and may start before the window; events from
/// before it are what tells which app was already in front when the window
/// opened. [now] ends a session that is still open; nothing is invented past
/// it.
///
/// The rules, each of which has a case in `seed/golden/usage_vectors.json`:
///
/// - One app is in front at a time. An app coming to the front ends the
///   session of the one before it.
/// - "Left the front" ends the session only of the app that is in front. One
///   that arrives late, after another app has already come forward, is
///   ignored.
/// - Screen off and shutdown end the open session.
/// - A start-up while a session is still open means the device lost power
///   without logging it. The session ends at the last event seen before the
///   start-up, which is the last moment the device is known to have been on.
/// - If the very first app event is "left the front", that app was in front
///   since before the log began: its session starts at [windowStart].
/// - A session is cut to the window. A gap in the log stays a gap.
UsageReport buildUsageReport({
  required Iterable<UsageEvent> events,
  required DateTime windowStart,
  required DateTime windowEnd,
  required DateTime now,
  Duration mergeGap = defaultSessionMergeGap,
}) {
  final start = windowStart.toUtc();
  final requestedEnd = windowEnd.toUtc();
  final nowUtc = now.toUtc();
  final end = nowUtc.isBefore(requestedEnd) ? nowUtc : requestedEnd;

  final sorted = events.where((e) => !e.at.isAfter(end)).toList()
    ..sort((a, b) => a.at.compareTo(b.at));

  final raw = <UsageSession>[];
  String? currentApp;
  DateTime? currentStart;
  DateTime? lastEventAt;
  var seenAppEvent = false;

  void close(DateTime at) {
    final app = currentApp;
    final from = currentStart;
    if (app != null && from != null) {
      raw.add(UsageSession(appId: app, start: from, end: at));
    }
    currentApp = null;
    currentStart = null;
  }

  for (final event in sorted) {
    switch (event.type) {
      case UsageEventType.foreground:
        final app = event.appId;
        if (app == null) break;
        seenAppEvent = true;
        if (currentApp == app) break;
        close(event.at);
        currentApp = app;
        currentStart = event.at;
      case UsageEventType.background:
        final app = event.appId;
        if (app == null) break;
        if (currentApp == app) {
          close(event.at);
        } else if (!seenAppEvent && currentApp == null) {
          raw.add(UsageSession(appId: app, start: start, end: event.at));
        }
        seenAppEvent = true;
      case UsageEventType.screenOff:
      case UsageEventType.shutdown:
        close(event.at);
      case UsageEventType.startup:
        close(lastEventAt ?? event.at);
      case UsageEventType.screenOn:
        break;
    }
    lastEventAt = event.at;
  }

  final stillOpen = currentApp != null;
  close(end);

  final clipped = <UsageSession>[];
  for (var i = 0; i < raw.length; i++) {
    final session = raw[i];
    final from = session.start.isBefore(start) ? start : session.start;
    final to = session.end.isAfter(end) ? end : session.end;
    if (!to.isAfter(from)) continue;
    clipped.add(
      UsageSession(
        appId: session.appId,
        start: from,
        end: to,
        ongoing: stillOpen && i == raw.length - 1,
      ),
    );
  }

  final merged = <UsageSession>[];
  for (final session in clipped) {
    final previous = merged.isEmpty ? null : merged.last;
    if (previous != null &&
        previous.appId == session.appId &&
        session.start.difference(previous.end) <= mergeGap) {
      merged[merged.length - 1] = UsageSession(
        appId: previous.appId,
        start: previous.start,
        end: session.end,
        ongoing: session.ongoing,
      );
    } else {
      merged.add(session);
    }
  }

  final byApp = <String, List<UsageSession>>{};
  for (final session in merged) {
    byApp.putIfAbsent(session.appId, () => []).add(session);
  }
  final totals =
      [
        for (final entry in byApp.entries)
          AppUsageTotal(
            appId: entry.key,
            total: entry.value.fold(
              Duration.zero,
              (sum, s) => sum + s.duration,
            ),
            sessionCount: entry.value.length,
            lastUsed: entry.value.last.end,
          ),
      ]..sort((a, b) {
        final byTotal = b.total.compareTo(a.total);
        return byTotal != 0 ? byTotal : a.appId.compareTo(b.appId);
      });

  return UsageReport(
    windowStart: start,
    windowEnd: end,
    sessions: List.unmodifiable(merged),
    totals: List.unmodifiable(totals),
  );
}
