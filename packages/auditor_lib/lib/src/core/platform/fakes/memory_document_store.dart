import 'package:auditor_lib/src/core/platform/document_store.dart';

/// Documents kept in memory. The default store, so tests and previews need no
/// set-up; also what a test uses to see exactly what would be on disk.
class MemoryDocumentStore implements DocumentStore {
  MemoryDocumentStore([Map<String, String>? initial])
    : documents = {...?initial};

  final Map<String, String> documents;

  /// Every write, in order, as `name` entries. Lets a test assert that a
  /// document was not rewritten.
  final List<String> writeLog = [];

  /// When set, the next write throws this and is then cleared: a full disk.
  Object? failNextWriteWith;

  /// Names whose reads throw, for as long as they are in this set: a file
  /// that exists but cannot be read.
  final Set<String> failingReads = {};

  int _quarantined = 0;

  @override
  Future<String?> read(String name) async {
    if (failingReads.contains(name)) {
      throw StateError('$name cannot be read');
    }
    return documents[name];
  }

  @override
  Future<void> write(String name, String contents) async {
    final failure = failNextWriteWith;
    if (failure != null) {
      failNextWriteWith = null;
      // A test double throws whatever the test asked for.
      // ignore: only_throw_errors
      throw failure;
    }
    documents[name] = contents;
    writeLog.add(name);
  }

  @override
  Future<String?> quarantine(String name) async {
    final contents = documents.remove(name);
    if (contents == null) return null;
    final kept = '$name.damaged-${++_quarantined}';
    documents[kept] = contents;
    return kept;
  }

  @override
  Future<void> delete(String name) async => documents.remove(name);
}
