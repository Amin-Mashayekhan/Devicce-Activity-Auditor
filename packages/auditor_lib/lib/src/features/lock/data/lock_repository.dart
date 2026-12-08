import 'dart:convert';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/platform/document_store.dart';
import 'package:auditor_lib/src/features/lock/domain/passcode_book.dart';

/// What the lock needs from disk at start-up.
class LoadedLock {
  const LoadedLock({
    required this.book,
    required this.lockout,
    this.damagedFileKeptAs,
    this.unreadable = false,
    this.capturesWithoutPasscode = false,
  });

  final PasscodeBook book;
  final LockoutState lockout;

  /// Set when the passcode file could not be understood and was set aside.
  final String? damagedFileKeptAs;

  /// The passcode file could not be read at all, even after a few tries.
  /// That is not a first run: [book] is empty only because it is unknown.
  final bool unreadable;

  /// There is no passcode file, yet the vault holds captures: the file was
  /// lost. Set by `loadLock`, which asks the vault.
  final bool capturesWithoutPasscode;

  LoadedLock withCapturesWithoutPasscode() => LoadedLock(
    book: book,
    lockout: lockout,
    damagedFileKeptAs: damagedFileKeptAs,
    unreadable: unreadable,
    capturesWithoutPasscode: true,
  );
}

/// Reads and writes the two documents of the lock. The only code that does.
///
/// The passcode slots are what the user chose and must never be lost. The
/// count of wrong attempts is only remembered: it lives in the "remembered"
/// document, which can be thrown away without losing anything the user set.
class LockRepository {
  LockRepository(this._documents);

  static const String _lockoutKey = 'lockout';

  final DocumentStore _documents;

  /// Never throws.
  Future<LoadedLock> load() async {
    final lockout = await _loadLockout();
    final read = await _documents.readPatiently(DocumentNames.passcodes);
    if (read.failed) {
      return LoadedLock(
        book: PasscodeBook.empty,
        lockout: lockout,
        unreadable: true,
      );
    }
    String? keptAs;
    var book = PasscodeBook.empty;
    final text = read.text;
    if (text != null) {
      final parsed = PasscodeBook.fromJson(_decode(text));
      if (parsed == null) {
        keptAs = await _documents.quarantine(DocumentNames.passcodes);
      } else {
        book = parsed;
      }
    }
    return LoadedLock(book: book, lockout: lockout, damagedFileKeptAs: keptAs);
  }

  /// The count of wrong attempts. Only remembered: when it cannot be read,
  /// the app starts with a clear count.
  Future<LockoutState> _loadLockout() async {
    final remembered = _decode(await _readOrNull(DocumentNames.remembered));
    if (remembered is Map) {
      final stored = remembered[_lockoutKey];
      if (stored is Map) {
        return LockoutState.fromJson(stored.cast<String, Object?>());
      }
    }
    return LockoutState.clear;
  }

  Future<void> saveBook(PasscodeBook book) =>
      _documents.write(DocumentNames.passcodes, jsonEncode(book.toJson()));

  Future<void> deleteBook() => _documents.delete(DocumentNames.passcodes);

  Future<void> saveLockout(LockoutState lockout) => _documents.write(
    DocumentNames.remembered,
    jsonEncode({_lockoutKey: lockout.toJson()}),
  );

  Future<String?> _readOrNull(String name) async {
    try {
      return await _documents.read(name);
    } on Object {
      return null;
    }
  }

  static Object? _decode(String? text) {
    if (text == null) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}
