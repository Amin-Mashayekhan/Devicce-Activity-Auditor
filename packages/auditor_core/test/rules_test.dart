import 'dart:convert';

import 'package:auditor_core/auditor_core.dart';
import 'package:test/test.dart';

void main() {
  final t0 = DateTime.utc(2027, 1, 15, 8);

  group('decideCapture', () {
    CaptureVerdict decide({
      DateTime? last,
      Duration since = Duration.zero,
      bool screenOn = true,
      bool locked = false,
    }) => decideCapture(
      now: t0.add(since),
      lastCaptureAt: last,
      interval: const Duration(seconds: 30),
      screenInteractive: screenOn,
      deviceLocked: locked,
    );

    test('the first frame is taken at once', () {
      expect(decide(), CaptureVerdict.capture);
    });

    test('not before the interval has passed, exactly when it has', () {
      expect(
        decide(last: t0, since: const Duration(seconds: 29, milliseconds: 999)),
        CaptureVerdict.notDue,
      );
      expect(
        decide(last: t0, since: const Duration(seconds: 30)),
        CaptureVerdict.capture,
      );
    });

    test('never with the screen off, even when due', () {
      expect(
        decide(last: t0, since: const Duration(hours: 1), screenOn: false),
        CaptureVerdict.screenOff,
      );
    });

    test('never on the lock screen', () {
      expect(decide(locked: true), CaptureVerdict.deviceLocked);
    });

    test('a clock set back does not stall the session', () {
      expect(
        decide(last: t0.add(const Duration(hours: 2))),
        CaptureVerdict.capture,
      );
    });
  });

  group('CaptureConfig', () {
    test('clamped pulls every value into its bounds', () {
      final low = CaptureConfig.clamped(
        intervalSeconds: 0,
        quality: 0,
        scalePercent: 0,
      );
      expect(low.intervalSeconds, CaptureLimits.minIntervalSeconds);
      expect(low.quality, CaptureLimits.minQuality);
      expect(low.scalePercent, CaptureLimits.minScalePercent);

      final high = CaptureConfig.clamped(
        intervalSeconds: 999999,
        quality: 999,
        scalePercent: 999,
      );
      expect(high.intervalSeconds, CaptureLimits.maxIntervalSeconds);
      expect(high.quality, CaptureLimits.maxQuality);
      expect(high.scalePercent, CaptureLimits.maxScalePercent);
    });

    test('scaled size rounds and never reaches zero', () {
      const config = CaptureConfig();
      expect(config.scaledSize(1080, 2400), (width: 648, height: 1440));
      expect(const CaptureConfig(scalePercent: 25).scaledSize(1, 1), (
        width: 1,
        height: 1,
      ));
    });
  });

  group('LockoutPolicy', () {
    LockoutState fail(int times) {
      var state = LockoutState.clear;
      for (var i = 0; i < times; i++) {
        state = LockoutPolicy.onFailure(state, t0);
      }
      return state;
    }

    test('the first tries cost no wait', () {
      for (var n = 0; n <= LockoutPolicy.freeAttempts; n++) {
        expect(LockoutPolicy.remaining(fail(n), t0), Duration.zero);
      }
      expect(LockoutPolicy.freeAttemptsLeft(fail(1)), 3);
      expect(LockoutPolicy.freeAttemptsLeft(fail(9)), 0);
    });

    test('then the wait grows and stops growing at the last step', () {
      expect(LockoutPolicy.remaining(fail(5), t0), const Duration(seconds: 30));
      expect(LockoutPolicy.remaining(fail(6), t0), const Duration(minutes: 1));
      expect(LockoutPolicy.remaining(fail(7), t0), const Duration(minutes: 5));
      expect(LockoutPolicy.remaining(fail(8), t0), const Duration(minutes: 15));
      expect(LockoutPolicy.remaining(fail(9), t0), const Duration(hours: 1));
      expect(LockoutPolicy.remaining(fail(50), t0), const Duration(hours: 1));
    });

    test('the wait runs down with the clock and ends', () {
      final state = fail(5);
      expect(
        LockoutPolicy.remaining(state, t0.add(const Duration(seconds: 10))),
        const Duration(seconds: 20),
      );
      expect(
        LockoutPolicy.remaining(state, t0.add(const Duration(seconds: 30))),
        Duration.zero,
      );
      expect(
        LockoutPolicy.remaining(state, t0.add(const Duration(days: 3))),
        Duration.zero,
      );
    });

    test('setting the clock back restarts the wait instead of ending it', () {
      expect(
        LockoutPolicy.remaining(fail(6), t0.subtract(const Duration(hours: 5))),
        const Duration(minutes: 1),
      );
    });

    test('after the clock was set back, the wait counts down from then', () {
      final state = fail(6);
      final setBack = t0.subtract(const Duration(hours: 5));
      final anchored = LockoutPolicy.reanchored(state, setBack);
      expect(anchored.failedAttempts, state.failedAttempts);
      expect(anchored.lastFailureAt, setBack.toUtc());
      expect(
        LockoutPolicy.remaining(
          anchored,
          setBack.add(const Duration(seconds: 40)),
        ),
        const Duration(seconds: 20),
      );
      expect(
        LockoutPolicy.remaining(
          anchored,
          setBack.add(const Duration(minutes: 1)),
        ),
        Duration.zero,
      );
    });

    test('a clock that did not go back leaves the state as it is', () {
      final state = fail(6);
      expect(LockoutPolicy.reanchored(state, t0), same(state));
      expect(
        LockoutPolicy.reanchored(state, t0.add(const Duration(hours: 1))),
        same(state),
      );
      expect(
        LockoutPolicy.reanchored(LockoutState.clear, t0),
        same(LockoutState.clear),
      );
    });

    test('state survives a save and a load', () {
      final state = fail(6);
      final loaded = LockoutState.fromJson(
        (jsonDecode(jsonEncode(state.toJson())) as Map).cast(),
      );
      expect(loaded, state);
      expect(LockoutState.fromJson(const {}), LockoutState.clear);
      expect(
        LockoutState.fromJson(const {'failedAttempts': -3}),
        LockoutState.clear,
      );
    });
  });

  group('PinRules', () {
    test('accepts 4 to 12 digits and nothing else', () {
      expect(PinRules.validate('1234'), isNull);
      expect(PinRules.validate('123456789012'), isNull);
      expect(PinRules.validate('123'), PinProblem.tooShort);
      expect(PinRules.validate('1234567890123'), PinProblem.tooLong);
      expect(PinRules.validate('12a4'), PinProblem.notDigits);
      expect(PinRules.validate('۱۲۳۴'), PinProblem.notDigits);
    });
  });

  group('PatternRules', () {
    test('needs four distinct dots of the grid', () {
      expect(PatternRules.validate([0, 1, 2, 5]), isNull);
      expect(PatternRules.validate([0, 1, 2]), PatternProblem.tooShort);
      expect(PatternRules.validate([0, 1, 2, 1]), PatternProblem.repeatedDot);
      expect(PatternRules.validate([0, 1, 2, 9]), PatternProblem.unknownDot);
    });

    test('order matters in the encoded form', () {
      expect(PatternRules.encode([0, 4, 8, 5]), '0-4-8-5');
      expect(
        PatternRules.encode([0, 4, 8, 5]),
        isNot(PatternRules.encode([5, 8, 4, 0])),
      );
    });

    test('the dot between two dots on a line', () {
      expect(PatternRules.dotBetween(0, 2), 1);
      expect(PatternRules.dotBetween(0, 8), 4);
      expect(PatternRules.dotBetween(2, 6), 4);
      expect(PatternRules.dotBetween(3, 5), 4);
      expect(PatternRules.dotBetween(0, 6), 3);
      expect(PatternRules.dotBetween(0, 1), isNull);
      expect(PatternRules.dotBetween(0, 5), isNull);
      expect(PatternRules.dotBetween(4, 4), isNull);
    });
  });

  group('AuditSettings', () {
    test('every field survives a save and a load', () {
      final settings = AuditSettings(
        intervalSeconds: 10,
        quality: 80,
        scalePercent: 100,
        retentionDays: 14,
        storageCapBytes: 5 * ByteUnits.gib,
        activeHoursPerDay: 6.5,
        autoLockSeconds: 0,
        biometricUnlock: true,
        language: AppLanguage.persian,
        themeMode: AppThemeMode.dark,
        disclosureAcceptedAt: t0,
      );
      final loaded = AuditSettings.fromJson(
        (jsonDecode(jsonEncode(settings.toJson())) as Map).cast(),
      );
      expect(loaded, settings);
      expect(loaded.toJson(), settings.toJson());
    });

    test('an empty document gives the defaults', () {
      expect(AuditSettings.fromJson(const {}), const AuditSettings());
    });

    test('out-of-range and wrongly typed values fall back one by one', () {
      final loaded = AuditSettings.fromJson(const {
        'intervalSeconds': 1,
        'quality': 'high',
        'scalePercent': 60.5,
        'retentionDays': 1000,
        'storageCapBytes': 5,
        'activeHoursPerDay': 99,
        'autoLockSeconds': -1,
        'biometricUnlock': 'yes',
        'language': 'klingon',
        'themeMode': 7,
        'disclosureAcceptedAtMs': 'never',
        'somethingFromTheFuture': {'a': 1},
      });
      expect(loaded, const AuditSettings());
    });

    test('a good value next to a bad one is kept', () {
      final loaded = AuditSettings.fromJson(const {
        'intervalSeconds': 60,
        'quality': 500,
      });
      expect(loaded.intervalSeconds, 60);
      expect(loaded.quality, CaptureLimits.defaultQuality);
    });

    test('the stored document names its version', () {
      expect(
        const AuditSettings().toJson()['schemaVersion'],
        AuditSettings.currentSchemaVersion,
      );
    });

    test('settings give the capture config and the retention policy', () {
      const settings = AuditSettings(
        retentionDays: 2,
        storageCapBytes: 12345678,
      );
      expect(settings.captureConfig, const CaptureConfig());
      expect(
        settings.retentionPolicy,
        const RetentionPolicy(
          maxAge: Duration(days: 2),
          maxTotalBytes: 12345678,
        ),
      );
    });
  });
}
