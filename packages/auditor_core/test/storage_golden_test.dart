import 'package:auditor_core/auditor_core.dart';
import 'package:test/test.dart';

import 'golden_support.dart';

CaptureRecord _record(int ms, {required int bytes}) => CaptureRecord(
  takenAt: DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
  width: 500,
  height: 1000,
  quality: 65,
  scalePercent: 50,
  format: ImageFormat.webp,
  byteSize: bytes,
);

void main() {
  final golden = readGolden('storage_vectors.json');

  for (final c in casesOf(golden, 'cases')) {
    test('storage: ${c['name']}', () {
      final estimate = estimateStorage(
        intervalSeconds: c['intervalSeconds']! as int,
        bytesPerCapture: c['bytesPerCapture']! as int,
        activeHoursPerDay: (c['activeHoursPerDay']! as num).toDouble(),
        retentionDays: c['retentionDays']! as int,
        capBytes: c['capBytes'] as int?,
      );
      expect(
        estimate.capturesPerDay,
        closeTo(c['capturesPerDay']! as num, 1e-9),
      );
      expect(estimate.bytesPerDay, c['bytesPerDay']);
      expect(estimate.bytesPerWeek, (c['bytesPerDay']! as int) * 7);
      expect(estimate.steadyStateBytes, c['steadyStateBytes']);
      expect(estimate.exceedsCap, c['exceedsCap']);
      expect(estimate.expectedBytes, c['expectedBytes']);
    });
  }

  test('days that fit under a binding cap', () {
    final tight = estimateStorage(
      intervalSeconds: 5,
      bytesPerCapture: 92160,
      activeHoursPerDay: 4,
      retentionDays: 7,
      capBytes: ByteUnits.gib,
    );
    expect(tight.daysThatFitUnderCap, closeTo(4.045, 0.001));

    final roomy = estimateStorage(
      intervalSeconds: 60,
      bytesPerCapture: 92160,
      activeHoursPerDay: 4,
      retentionDays: 7,
      capBytes: ByteUnits.gib,
    );
    expect(roomy.daysThatFitUnderCap, isNull);
  });

  group('bytes per capture', () {
    test('the starting guess is near the three profiles of the design', () {
      // (quality, scale) -> KiB in the design document, on 1080 x 2400.
      const profiles = {(80, 100): 220, (65, 60): 90, (50, 50): 45};
      profiles.forEach((settings, designKib) {
        final guess = estimateBytesPerCapture(
          quality: settings.$1,
          scalePercent: settings.$2,
        );
        final ratio = guess / (designKib * ByteUnits.kib);
        expect(ratio, inInclusiveRange(1 / 1.3, 1.3), reason: '$settings');
      });
    });

    test('smaller scale and lower quality both cost less', () {
      int at(int quality, int scale) =>
          estimateBytesPerCapture(quality: quality, scalePercent: scale);
      expect(at(65, 50), lessThan(at(65, 100)));
      expect(at(40, 60), lessThan(at(80, 60)));
      // Half the side is a quarter of the pixels.
      expect(at(65, 50) / at(65, 100), closeTo(0.25, 0.001));
    });

    test('no captures: no calibration', () {
      expect(Calibration.fromRecords(const []), isNull);
    });

    test('with unchanged settings the estimate is what captures weigh', () {
      final calibration = Calibration.fromRecords([
        _record(1, bytes: 30000),
        _record(2, bytes: 50000),
      ])!;
      expect(calibration.sampleCount, 2);
      // 500 x 1000 stored at 50 % is a 1000 x 2000 screen.
      expect(calibration.sourcePixels, 2000000);
      expect(
        estimateBytesPerCapture(
          quality: 65,
          scalePercent: 50,
          calibration: calibration,
        ),
        closeTo(40000, 1),
      );
    });

    test('calibration carries over to other settings', () {
      final calibration = Calibration.fromRecords([_record(1, bytes: 40000)])!;
      expect(
        estimateBytesPerCapture(
          quality: 65,
          scalePercent: 100,
          calibration: calibration,
        ),
        closeTo(160000, 2),
      );
    });

    test('only the newest samples count', () {
      final calibration = Calibration.fromRecords([
        _record(1, bytes: 1000000),
        _record(2, bytes: 40000),
        _record(3, bytes: 40000),
      ], maxSamples: 2)!;
      expect(calibration.sampleCount, 2);
      expect(
        estimateBytesPerCapture(
          quality: 65,
          scalePercent: 50,
          calibration: calibration,
        ),
        closeTo(40000, 1),
      );
    });
  });
}
