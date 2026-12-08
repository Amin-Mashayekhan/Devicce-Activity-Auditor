import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/platform/fakes/fake_services.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/platform/system_services.dart';
import 'package:auditor_lib/src/features/usage/application/usage_providers.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/unit_harness.dart';

/// The fake usage source, with a record of every query.
class _CountingUsageSource implements UsageSource {
  _CountingUsageSource(this.inner);

  final FakeUsageSource inner;
  final List<({DateTime start, DateTime end})> queries = [];

  @override
  Future<UsageAccess> access() => inner.access();

  @override
  Future<void> openAccessSettings() => inner.openAccessSettings();

  @override
  Future<UsageLog> query({required DateTime start, required DateTime end}) {
    queries.add((start: start, end: end));
    return inner.query(start: start, end: end);
  }
}

UsageEvent _event(UsageEventType type, Duration before, String app) =>
    UsageEvent(type: type, at: t0.subtract(before), appId: app);

void main() {
  late FakeUsageSource fake;
  late _CountingUsageSource source;

  setUp(() {
    fake = FakeUsageSource(
      log: UsageLog(
        events: [
          // Inside the last day: one hour of the browser.
          _event(UsageEventType.foreground, const Duration(hours: 2), 'web'),
          _event(UsageEventType.background, const Duration(hours: 1), 'web'),
          // Only inside the last two days: half an hour of the reader.
          _event(UsageEventType.foreground, const Duration(hours: 30), 'book'),
          _event(
            UsageEventType.background,
            const Duration(hours: 29, minutes: 30),
            'book',
          ),
        ],
        labels: {'web': 'Browser'},
      ),
    );
    source = _CountingUsageSource(fake);
  });

  ProviderContainer start() {
    final c = makeContainer([
      usageSourceProvider.overrideWithValue(source),
      clockProvider.overrideWithValue(Clock.fixed(t0)),
      // The view is auto-disposed; keep it while the test looks at it.
    ])..listen(usageViewProvider, (_, _) {});
    return c;
  }

  for (final access in [UsageAccess.denied, UsageAccess.unsupported]) {
    test(
      'with access ${access.name} there is no report and no query',
      () async {
        fake.currentAccess = access;
        final view = await start().read(usageViewProvider.future);
        expect(view.access, access);
        expect(view.report, isNull);
        expect(source.queries, isEmpty);
      },
    );
  }

  test('with access the report covers the last day', () async {
    final view = await start().read(usageViewProvider.future);
    expect(view.access, UsageAccess.granted);
    // The log is read from before the window, to find an app already open.
    expect(source.queries, [
      (
        start: t0.subtract(const Duration(hours: 24) + usageLookBehind),
        end: t0,
      ),
    ]);
    final report = view.report!;
    expect(report.windowStart, t0.subtract(const Duration(hours: 24)));
    expect(report.windowEnd, t0);
    expect(report.totals.map((t) => (t.appId, t.total)), [
      ('web', const Duration(hours: 1)),
    ]);
    expect(view.labelFor('web'), 'Browser');
    expect(view.labelFor('book'), 'book');
  });

  test('choosing two days widens the report', () async {
    final c = start();
    await c.read(usageViewProvider.future);
    c.read(usageWindowProvider.notifier).choose(UsageWindow.twoDays);
    final view = await c.read(usageViewProvider.future);
    expect(source.queries, hasLength(2));
    expect(
      source.queries.last.start,
      t0.subtract(const Duration(hours: 48) + usageLookBehind),
    );
    final report = view.report!;
    expect(report.windowStart, t0.subtract(const Duration(hours: 48)));
    expect(report.totals.map((t) => (t.appId, t.total)), [
      ('web', const Duration(hours: 1)),
      ('book', const Duration(minutes: 30)),
    ]);
  });

  test('a failing query surfaces as an error', () async {
    fake.failNextQueryWith = StateError('log unavailable');
    final c = start();
    await expectLater(c.read(usageViewProvider.future), throwsStateError);
    final state = c.read(usageViewProvider);
    expect(state, isA<AsyncError<UsageView>>());
    expect(state.error, isA<StateError>());
  });
}
