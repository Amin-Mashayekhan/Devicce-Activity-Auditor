import 'dart:async';
import 'dart:typed_data';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/crypto/vault_cipher.dart';
import 'package:auditor_lib/src/core/platform/capture_vault.dart';
import 'package:auditor_lib/src/core/platform/document_store.dart';
import 'package:clock/clock.dart';
import 'package:idb_shim/idb.dart';

/// The app's storage in a browser: one IndexedDB database with two object
/// stores, the small documents and the captures.
///
/// It has the same shape as the folder used elsewhere: a capture is one
/// entry whose key is its name, and the name is the whole record. Listing
/// reads keys only, never the pictures.
class AuditorIdb {
  AuditorIdb._(this._database);

  static const String databaseName = 'device_auditor';

  /// Raise it when a store is added or changed, and add the step to [open].
  static const int version = 1;

  static const String documentsStore = 'documents';
  static const String capturesStore = 'captures';

  final Database _database;

  static Future<AuditorIdb> open(IdbFactory factory) async {
    final database = await factory.open(
      databaseName,
      version: version,
      onUpgradeNeeded: (event) {
        final db = event.database;
        if (event.oldVersion < 1) {
          db
            ..createObjectStore(documentsStore)
            ..createObjectStore(capturesStore);
        }
      },
    );
    return AuditorIdb._(database);
  }

  Future<T> _run<T>(
    String store,
    String mode,
    Future<T> Function(ObjectStore store) body,
  ) async {
    final transaction = _database.transaction(store, mode);
    final result = await body(transaction.objectStore(store));
    await transaction.completed;
    return result;
  }
}

class IdbDocumentStore implements DocumentStore {
  IdbDocumentStore(this._idb, {this._clock = const Clock()});

  final AuditorIdb _idb;
  final Clock _clock;

  static const String _store = AuditorIdb.documentsStore;

  @override
  Future<String?> read(String name) async {
    final value = await _idb._run(
      _store,
      idbModeReadOnly,
      (s) => s.getObject(name),
    );
    return value is String ? value : null;
  }

  @override
  Future<void> write(String name, String contents) =>
      _idb._run(_store, idbModeReadWrite, (s) => s.put(contents, name));

  @override
  Future<String?> quarantine(String name) =>
      _idb._run(_store, idbModeReadWrite, (s) async {
        final value = await s.getObject(name);
        if (value == null) return null;
        final keptAs =
            '$name.damaged-${_clock.now().toUtc().millisecondsSinceEpoch}';
        await s.put(value, keptAs);
        await s.delete(name);
        return keptAs;
      });

  @override
  Future<void> delete(String name) =>
      _idb._run(_store, idbModeReadWrite, (s) => s.delete(name));
}

class IdbCaptureVault implements WritableCaptureVault {
  IdbCaptureVault(this._idb, this._cipher);

  final AuditorIdb _idb;
  final VaultCipher _cipher;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  static const String _store = AuditorIdb.capturesStore;

  @override
  Future<List<CaptureRecord>> list() async {
    final keys = await _idb._run(
      _store,
      idbModeReadOnly,
      (s) => s.getAllKeys(),
    );
    final records = <CaptureRecord>[];
    for (final key in keys) {
      if (key is! String) continue;
      final record = CaptureFileName.tryParse(key);
      if (record != null) records.add(record);
    }
    return records;
  }

  @override
  Future<Uint8List> read(String id) async {
    final value = await _idb._run(
      _store,
      idbModeReadOnly,
      (s) => s.getObject(id),
    );
    final Uint8List sealed;
    if (value is Uint8List) {
      sealed = value;
    } else if (value is List<int>) {
      sealed = Uint8List.fromList(value);
    } else {
      throw const CaptureReadException(CaptureReadProblem.missing);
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
    final doomed = ids.toList();
    if (doomed.isEmpty) return;
    await _idb._run(_store, idbModeReadWrite, (s) async {
      for (final id in doomed) {
        await s.delete(id);
      }
    });
    _changes.add(null);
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
    try {
      // One transaction: the capture is either stored whole or not at all.
      await _idb._run(
        _store,
        idbModeReadWrite,
        (s) => s.put(sealed, record.id),
      );
    } on Object catch (e) {
      final text = e.toString().toLowerCase();
      throw CaptureWriteException(
        text.contains('quota')
            ? CaptureWriteProblem.storageFull
            : CaptureWriteProblem.failed,
        e.toString(),
      );
    }
    _changes.add(null);
    return record;
  }
}
