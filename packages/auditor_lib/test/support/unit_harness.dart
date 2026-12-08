// Shared helpers of the non-widget tests. The widget tests have their own
// `harness.dart` next to this file.

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// `Override` is not part of the main riverpod export.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

/// The instant most tests start at. A UTC value, like everything stored.
final DateTime t0 = DateTime.utc(2027, 1, 15, 8);

/// A clock the test moves by hand.
class MutableClock {
  MutableClock([DateTime? start]) : now = start ?? t0;

  DateTime now;

  Clock get clock => Clock(() => now);

  void advance(Duration by) => now = now.add(by);
}

/// A clock that follows the fake time of [async], starting at [start].
Clock fakeTimeClock(FakeAsync async, [DateTime? start]) {
  final origin = start ?? t0;
  return Clock(() => origin.add(async.elapsed));
}

/// A container with [overrides] that is disposed after the test.
///
/// Riverpod's automatic retry of failing providers is switched off: it would
/// leave timers behind and turn one error into several attempts.
ProviderContainer makeContainer([List<Override> overrides = const []]) {
  final container = ProviderContainer(
    overrides: overrides,
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  return container;
}
