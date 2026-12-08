import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/crypto/vault_cipher.dart';
import 'package:auditor_lib/src/core/platform/capture_vault.dart';
import 'package:path/path.dart' as p;

/// Captures as encrypted files in one folder of the app's private storage.
///
/// Each capture is one file whose name is its whole record. A capture is
/// written once: sealed in memory, written to `<name>.tmp`, flushed, renamed.
/// It is never opened for writing again, so there is exactly one writer per
/// file and a reader or the retention pass can only ever meet a complete
/// file. Temporary files do not match the capture name pattern, so listing
/// and retention never see a frame that is still being written.
class FileCaptureVault implements WritableCaptureVault {
  FileCaptureVault({required this.directory, required this._cipher});

  static const String _temporarySuffix = '.tmp';

  /// Operating-system codes for "no space left": ENOSPC on Linux and macOS,
  /// ERROR_HANDLE_DISK_FULL and ERROR_DISK_FULL on Windows.
  static const Set<int> _diskFullCodes = {28, 39, 112};

  final Directory directory;
  final VaultCipher _cipher;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  File _file(String name) => File(p.join(directory.path, name));

  /// Removes what an interrupted write left behind. Called once at start-up,
  /// before any session can be writing.
  Future<void> removeLeftovers() async {
    if (!directory.existsSync()) return;
    await for (final entity in directory.list()) {
      if (entity is File && entity.path.endsWith(_temporarySuffix)) {
        try {
          await entity.delete();
        } on FileSystemException {
          // It will be tried again at the next start.
        }
      }
    }
  }

  @override
  Future<List<CaptureRecord>> list() async {
    if (!directory.existsSync()) return [];
    final records = <CaptureRecord>[];
    await for (final entity in directory.list()) {
      final record = CaptureFileName.tryParse(p.basename(entity.path));
      if (record != null) records.add(record);
    }
    return records;
  }

  @override
  Future<Uint8List> read(String id) async {
    // An id is only ever a capture name. Refusing anything else also keeps a
    // crafted id from reaching outside the folder.
    if (CaptureFileName.tryParse(id) == null) {
      throw const CaptureReadException(CaptureReadProblem.missing);
    }
    final Uint8List sealed;
    try {
      sealed = await _file(id).readAsBytes();
    } on FileSystemException catch (e) {
      throw CaptureReadException(CaptureReadProblem.missing, e.message);
    }
    try {
      return await _cipher.open(sealed);
    } on VaultLockedException {
      throw const CaptureReadException(CaptureReadProblem.locked);
    } on DamagedEnvelopeException catch (e) {
      throw CaptureReadException(CaptureReadProblem.damaged, e.detail);
    }
  }

  @override
  Future<void> delete(Iterable<String> ids) async {
    var removed = false;
    for (final id in ids.toList()) {
      if (CaptureFileName.tryParse(id) == null) continue;
      try {
        await _file(id).delete();
        removed = true;
      } on FileSystemException {
        // Already gone, which is what was asked for.
      }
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
    final Uint8List sealed;
    try {
      sealed = await _cipher.seal(imageBytes);
    } on VaultLockedException {
      throw const CaptureWriteException(CaptureWriteProblem.locked);
    }
    final record = CaptureRecord(
      takenAt: takenAt,
      width: width,
      height: height,
      quality: quality,
      scalePercent: scalePercent,
      format: format,
      byteSize: sealed.length,
    );
    final target = _file(record.id);
    final temporary = File('${target.path}$_temporarySuffix');
    try {
      await directory.create(recursive: true);
      await temporary.writeAsBytes(sealed, flush: true);
      await temporary.rename(target.path);
    } on FileSystemException catch (e) {
      try {
        if (temporary.existsSync()) temporary.deleteSync();
      } on FileSystemException {
        // removeLeftovers clears it at the next start.
      }
      throw CaptureWriteException(
        _diskFullCodes.contains(e.osError?.errorCode)
            ? CaptureWriteProblem.storageFull
            : CaptureWriteProblem.failed,
        e.message,
      );
    }
    _changes.add(null);
    return record;
  }
}
