import 'dart:io';

import 'package:auditor_lib/src/core/platform/document_store.dart';
import 'package:clock/clock.dart';
import 'package:path/path.dart' as p;

/// Documents as files in one folder.
///
/// A write goes to a temporary file, is flushed to the disk, and is then
/// renamed over the target: the target is always a whole old file or a whole
/// new one. The writes of one document are chained, so two of them never
/// touch the same file at the same moment (on Windows the second rename would
/// be refused), and a write that fails does not block the one after it.
class FileDocumentStore implements DocumentStore {
  FileDocumentStore(this.directory, {this._clock = const Clock()});

  final Directory directory;
  final Clock _clock;
  final Map<String, Future<void>> _lastWrite = {};

  File _file(String name) => File(p.join(directory.path, name));

  @override
  Future<String?> read(String name) async {
    await _lastWrite[name]?.catchError((Object _) {});
    final file = _file(name);
    if (!file.existsSync()) return null;
    return await file.readAsString();
  }

  @override
  Future<void> write(String name, String contents) {
    final previous = _lastWrite[name] ?? Future<void>.value();
    final next = previous
        .catchError((Object _) {})
        .then((_) => _writeNow(name, contents));
    _lastWrite[name] = next;
    return next;
  }

  Future<void> _writeNow(String name, String contents) async {
    await directory.create(recursive: true);
    final target = _file(name);
    final temporary = File('${target.path}.tmp');
    try {
      await temporary.writeAsString(contents, flush: true);
      await temporary.rename(target.path);
    } on Object {
      if (temporary.existsSync()) {
        try {
          temporary.deleteSync();
        } on FileSystemException {
          // Leaving a temporary file behind is harmless; the next write
          // overwrites it.
        }
      }
      rethrow;
    }
  }

  @override
  Future<String?> quarantine(String name) async {
    await _lastWrite[name]?.catchError((Object _) {});
    final file = _file(name);
    if (!file.existsSync()) return null;
    final stamp = _clock.now().toUtc().millisecondsSinceEpoch;
    final keptAs = '$name.damaged-$stamp';
    try {
      await file.rename(_file(keptAs).path);
      return keptAs;
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<void> delete(String name) async {
    await _lastWrite[name]?.catchError((Object _) {});
    final file = _file(name);
    if (file.existsSync()) await file.delete();
  }
}
