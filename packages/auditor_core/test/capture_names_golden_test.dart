import 'package:auditor_core/auditor_core.dart';
import 'package:test/test.dart';

import 'golden_support.dart';

void main() {
  final golden = readGolden('capture_names.json');

  for (final c in casesOf(golden, 'valid')) {
    final name = c['name']! as String;
    test('name parses and formats back: $name', () {
      final record = CaptureFileName.tryParse(name)!;
      expect(record.takenAt.millisecondsSinceEpoch, c['takenAtMs']);
      expect(record.takenAt.isUtc, isTrue);
      expect(record.width, c['width']);
      expect(record.height, c['height']);
      expect(record.quality, c['quality']);
      expect(record.scalePercent, c['scalePercent']);
      expect(record.format.extension, c['extension']);
      expect(record.byteSize, c['bytes']);
      expect(record.id, name);
    });
  }

  for (final name in (golden['invalid']! as List).cast<String>()) {
    test('not a capture name: "$name"', () {
      expect(CaptureFileName.tryParse(name), isNull);
    });
  }

  test('a local-time instant is stored as UTC', () {
    final local = DateTime.fromMillisecondsSinceEpoch(1800000000000);
    final record = CaptureRecord(
      takenAt: local,
      width: 2,
      height: 3,
      quality: 50,
      scalePercent: 100,
      format: ImageFormat.jpeg,
      byteSize: 1,
    );
    expect(record.takenAt.isUtc, isTrue);
    expect(record.id, 'cap1_1800000000000_2x3_q50_s100_b1.jpg');
  });
}
