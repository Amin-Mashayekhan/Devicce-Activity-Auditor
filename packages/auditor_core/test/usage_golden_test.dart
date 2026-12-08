import 'package:auditor_core/auditor_core.dart';
import 'package:test/test.dart';

import 'golden_support.dart';

void main() {
  final golden = readGolden('usage_vectors.json');
  final startMs = golden['windowStartMs']! as int;
  final lengthMs = golden['windowLengthMs']! as int;

  DateTime at(int offsetMs) =>
      DateTime.fromMillisecondsSinceEpoch(startMs + offsetMs, isUtc: true);

  for (final c in casesOf(golden, 'cases')) {
    test('usage: ${c['name']}', () {
      final events = [
        for (final e in (c['events']! as List).cast<Map<Object?, Object?>>())
          UsageEvent(
            type: UsageEventType.values.byName(e['type']! as String),
            at: at(e['t']! as int),
            appId: e['app'] as String?,
          ),
      ];

      final report = buildUsageReport(
        events: events,
        windowStart: at(0),
        windowEnd: at(lengthMs),
        now: at(c['nowOffsetMs']! as int),
      );

      expect(report.sessions, [
        for (final s in (c['sessions']! as List).cast<Map<Object?, Object?>>())
          UsageSession(
            appId: s['app']! as String,
            start: at(s['start']! as int),
            end: at(s['end']! as int),
            ongoing: s['ongoing']! as bool,
          ),
      ]);

      expect([
        for (final t in report.totals)
          {
            'app': t.appId,
            'totalMs': t.total.inMilliseconds,
            'sessions': t.sessionCount,
          },
      ], c['totals']);
    });
  }

  test('the report never reaches past now', () {
    final report = buildUsageReport(
      events: [
        UsageEvent(type: UsageEventType.foreground, at: at(0), appId: 'a'),
      ],
      windowStart: at(0),
      windowEnd: at(lengthMs),
      now: at(1000),
    );
    expect(report.windowEnd, at(1000));
    expect(report.totalDuration, const Duration(seconds: 1));
    expect(report.totals.single.lastUsed, at(1000));
  });
}
