import 'dart:typed_data';

import 'package:auditor_core/auditor_core.dart';

/// Why a capture could not be read.
enum CaptureReadProblem {
  /// It is no longer stored (deleted by retention since it was listed).
  missing,

  /// The key is not in memory: the app has not been unlocked in this run.
  locked,

  /// The stored bytes do not decrypt. They were damaged or written with
  /// another key.
  damaged,
}

class CaptureReadException implements Exception {
  const CaptureReadException(this.problem, [this.detail]);

  final CaptureReadProblem problem;
  final String? detail;

  @override
  String toString() => 'CaptureReadException(${problem.name}, $detail)';
}

/// Why a capture could not be stored.
enum CaptureWriteProblem { locked, storageFull, failed }

class CaptureWriteException implements Exception {
  const CaptureWriteException(this.problem, [this.detail]);

  final CaptureWriteProblem problem;
  final String? detail;

  @override
  String toString() => 'CaptureWriteException(${problem.name}, $detail)';
}

/// The stored captures, as the screens see them.
///
/// The vault owns the bytes on disk. It hands out decoded image bytes and
/// never a path, so nothing outside it can depend on where or how captures
/// are kept.
abstract interface class CaptureVault {
  /// Every stored capture, in no particular order.
  Future<List<CaptureRecord>> list();

  /// The image of capture [id], ready for an image decoder.
  ///
  /// Throws [CaptureReadException].
  Future<Uint8List> read(String id);

  /// Deletes the given captures. An id that is not stored is skipped.
  Future<void> delete(Iterable<String> ids);

  /// Fires after captures were added or removed, by this app or by the
  /// platform's own capture service.
  Stream<void> get changes;
}

/// A vault this app writes to itself. On Android the system service writes
/// the captures, so the vault there is read-only from Dart.
abstract interface class WritableCaptureVault implements CaptureVault {
  /// Stores one frame and returns its record.
  ///
  /// Throws [CaptureWriteException].
  Future<CaptureRecord> put({
    required DateTime takenAt,
    required int width,
    required int height,
    required int quality,
    required int scalePercent,
    required ImageFormat format,
    required Uint8List imageBytes,
  });
}
