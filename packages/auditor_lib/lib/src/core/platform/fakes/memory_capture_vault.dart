import 'dart:async';
import 'dart:typed_data';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/platform/capture_vault.dart';

/// Captures kept in memory, unencrypted. The default vault for tests.
class MemoryCaptureVault implements WritableCaptureVault {
  final Map<String, ({CaptureRecord record, Uint8List bytes})> _items = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// When set, the next [put] throws this and is then cleared.
  CaptureWriteException? failNextPutWith;

  /// When set, every [read] throws this.
  CaptureReadException? failReadsWith;

  int get length => _items.length;

  /// Adds a capture directly, as the platform's own service would.
  CaptureRecord seed({
    required DateTime takenAt,
    int byteSize = 1000,
    int width = 100,
    int height = 200,
    int quality = 65,
    int scalePercent = 60,
    ImageFormat format = ImageFormat.webp,
    Uint8List? bytes,
  }) {
    final record = CaptureRecord(
      takenAt: takenAt,
      width: width,
      height: height,
      quality: quality,
      scalePercent: scalePercent,
      format: format,
      byteSize: byteSize,
    );
    _items[record.id] = (record: record, bytes: bytes ?? Uint8List(0));
    _changes.add(null);
    return record;
  }

  @override
  Future<List<CaptureRecord>> list() async => [
    for (final item in _items.values) item.record,
  ];

  @override
  Future<Uint8List> read(String id) async {
    final failure = failReadsWith;
    if (failure != null) throw failure;
    final item = _items[id];
    if (item == null) {
      throw const CaptureReadException(CaptureReadProblem.missing);
    }
    return item.bytes;
  }

  @override
  Future<void> delete(Iterable<String> ids) async {
    var removed = false;
    for (final id in ids.toList()) {
      removed = _items.remove(id) != null || removed;
    }
    if (removed) _changes.add(null);
  }

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<CaptureRecord> put({
    required DateTime takenAt,
    required int width,
    required int height,
    required int quality,
    required int scalePercent,
    required ImageFormat format,
    required Uint8List imageBytes,
  }) async {
    final failure = failNextPutWith;
    if (failure != null) {
      failNextPutWith = null;
      throw failure;
    }
    final record = CaptureRecord(
      takenAt: takenAt,
      width: width,
      height: height,
      quality: quality,
      scalePercent: scalePercent,
      format: format,
      byteSize: imageBytes.length,
    );
    _items[record.id] = (record: record, bytes: imageBytes);
    _changes.add(null);
    return record;
  }
}
