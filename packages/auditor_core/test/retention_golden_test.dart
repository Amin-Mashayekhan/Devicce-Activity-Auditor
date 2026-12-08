import 'package:auditor_core/auditor_core.dart';
import 'package:test/test.dart';

import 'golden_support.dart';

CaptureRecord _record(int ms, {int bytes = 10}) => CaptureRecord(
  takenAt: DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
  width: 10,
  height: 10,
  quality: 50,
  scalePercent: 100,
  format: ImageFormat.webp,
  byteSize: bytes,
);

void main() {
  final golden = readGolden('retention_vectors.json');

  for (final c in casesOf(golden, 'cases')) {
    test('retention: ${c['name']}', () {
      final records = <CaptureRecord>[];
      for (final name in (c['files']! as List).cast<String>()) {
        final record = CaptureFileName.tryParse(name);
        if (record != null) records.add(record);
      }

      final plan = planRetention(
        now: DateTime.fromMillisecondsSinceEpoch(
          c['nowMs']! as int,
          isUtc: true,
        ),
        policy: RetentionPolicy(
          maxAge: Duration(milliseconds: c['maxAgeMs']! as int),
          maxTotalBytes: c['maxTotalBytes'] as int?,
        ),
        records: records,
      );

      expect(
        plan.idsToDelete.toList()..sort(),
        (c['delete']! as List).cast<String>().toList()..sort(),
      );
      expect(plan.keptCount, records.length - plan.deletions.length);
      expect(
        plan.keptBytes + plan.freedBytes,
        records.fold<int>(0, (sum, r) => sum + r.byteSize),
      );
    });
  }

  test('the plan lists deletions oldest first and is repeatable', () {
    final records = [_record(3000), _record(1000), _record(2000)];
    final now = DateTime.fromMillisecondsSinceEpoch(10000, isUtc: true);
    const policy = RetentionPolicy(maxAge: Duration(seconds: 1));

    final first = planRetention(now: now, policy: policy, records: records);
    final second = planRetention(now: now, policy: policy, records: records);

    expect(first.deletions.map((d) => d.id), [
      'cap1_1000_10x10_q50_s100_b10.webp',
      'cap1_2000_10x10_q50_s100_b10.webp',
      'cap1_3000_10x10_q50_s100_b10.webp',
    ]);
    expect(
      first.deletions.every((d) => d.reason == DeletionReason.expired),
      isTrue,
    );
    expect(second.idsToDelete, first.idsToDelete);
  });

  test('deletions for size are marked as such', () {
    final plan = planRetention(
      now: DateTime.fromMillisecondsSinceEpoch(5000, isUtc: true),
      policy: const RetentionPolicy(
        maxAge: Duration(days: 1),
        maxTotalBytes: 10,
      ),
      records: [_record(1000), _record(2000)],
    );
    expect(plan.deletions.single.reason, DeletionReason.overCap);
    expect(plan.deletions.single.id, 'cap1_1000_10x10_q50_s100_b10.webp');
    expect(plan.keptBytes, 10);
  });

  test('a time zone on the input does not change the outcome', () {
    final taken = DateTime.utc(2027, 3, 28, 0, 30);
    final record = _record(taken.millisecondsSinceEpoch);
    const policy = RetentionPolicy(maxAge: Duration(days: 1));
    final edge = taken.add(const Duration(days: 1));

    expect(
      planRetention(now: edge, policy: policy, records: [record]).isEmpty,
      isTrue,
    );
    expect(
      planRetention(
        now: edge.toLocal(),
        policy: policy,
        records: [record],
      ).isEmpty,
      isTrue,
    );
    expect(
      planRetention(
        now: edge.add(const Duration(milliseconds: 1)).toLocal(),
        policy: policy,
        records: [record],
      ).idsToDelete,
      [record.id],
    );
  });
}
