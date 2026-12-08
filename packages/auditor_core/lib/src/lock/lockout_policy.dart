import 'package:meta/meta.dart';

/// What the app remembers about wrong passcode attempts. It is saved, so that
/// closing and reopening the app does not hand out a fresh set of tries.
@immutable
class LockoutState {
  const LockoutState({this.failedAttempts = 0, this.lastFailureAt});

  factory LockoutState.fromJson(Map<String, Object?> json) {
    final attempts = json['failedAttempts'];
    final last = json['lastFailureAtMs'];
    return LockoutState(
      failedAttempts: attempts is int && attempts > 0 ? attempts : 0,
      lastFailureAt: last is int
          ? DateTime.fromMillisecondsSinceEpoch(last, isUtc: true)
          : null,
    );
  }

  static const LockoutState clear = LockoutState();

  /// Wrong attempts in a row since the last success.
  final int failedAttempts;

  /// UTC instant of the latest wrong attempt.
  final DateTime? lastFailureAt;

  Map<String, Object?> toJson() => {
    'failedAttempts': failedAttempts,
    if (lastFailureAt != null)
      'lastFailureAtMs': lastFailureAt!.millisecondsSinceEpoch,
  };

  @override
  bool operator ==(Object other) =>
      other is LockoutState &&
      other.failedAttempts == failedAttempts &&
      other.lastFailureAt == lastFailureAt;

  @override
  int get hashCode => Object.hash(failedAttempts, lastFailureAt);
}

/// Slows down guessing: a few free tries, then a wait that grows with every
/// further wrong attempt.
///
/// The data is never wiped by wrong attempts. A wipe would let anyone who
/// picks up the device destroy the owner's record by typing nonsense.
abstract final class LockoutPolicy {
  /// Wrong attempts allowed before any wait is imposed.
  static const int freeAttempts = 4;

  /// Wait after the fifth, sixth, ... wrong attempt. The last entry applies
  /// to every attempt beyond the list.
  static const List<Duration> delays = [
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
    Duration(hours: 1),
  ];

  /// The wait that follows the [failedAttempts]-th wrong attempt in a row.
  static Duration delayAfter(int failedAttempts) {
    if (failedAttempts <= freeAttempts) return Duration.zero;
    final index = failedAttempts - freeAttempts - 1;
    return delays[index < delays.length ? index : delays.length - 1];
  }

  static LockoutState onFailure(LockoutState state, DateTime now) =>
      LockoutState(
        failedAttempts: state.failedAttempts + 1,
        lastFailureAt: now.toUtc(),
      );

  /// The state to go on counting from at [now].
  ///
  /// If [now] is before the last failure, the clock was set back since. The
  /// wait then starts again from [now]: moving the clock must not be a way
  /// around the wait, and it must not make the wait endless either. The
  /// caller stores the answer, so that the wait counts down from here.
  static LockoutState reanchored(LockoutState state, DateTime now) {
    final last = state.lastFailureAt;
    final nowUtc = now.toUtc();
    if (last == null || !nowUtc.isBefore(last)) return state;
    return LockoutState(
      failedAttempts: state.failedAttempts,
      lastFailureAt: nowUtc,
    );
  }

  /// How long the user must still wait at [now] before the next attempt.
  ///
  /// A [now] before the last failure gives the full wait; see [reanchored]
  /// for how the wait is made to count down from there.
  static Duration remaining(LockoutState state, DateTime now) {
    final last = state.lastFailureAt;
    if (last == null) return Duration.zero;
    final delay = delayAfter(state.failedAttempts);
    if (delay == Duration.zero) return Duration.zero;
    final nowUtc = now.toUtc();
    if (nowUtc.isBefore(last)) return delay;
    final left = delay - nowUtc.difference(last);
    return left.isNegative ? Duration.zero : left;
  }

  /// Free tries left before the first wait. Zero once waits have begun.
  static int freeAttemptsLeft(LockoutState state) {
    final left = freeAttempts - state.failedAttempts;
    return left < 0 ? 0 : left;
  }
}
