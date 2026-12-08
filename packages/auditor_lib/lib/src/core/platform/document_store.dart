/// Small named text documents that the app saves: the settings, the passcode
/// slots, and what the app merely remembers.
///
/// An implementation must:
///
/// - write atomically, so a reader sees the old text or the new text and never
///   half of either, also after a crash in the middle of a write;
/// - run the writes of one document one after another, in the order they were
///   asked for, and not let a failed write block the next one.
abstract interface class DocumentStore {
  /// The text of [name], or null when it was never written.
  Future<String?> read(String name);

  Future<void> write(String name, String contents);

  /// Moves a document that cannot be understood out of the way and keeps it,
  /// so the user's data can still be recovered by hand. Returns the name it
  /// was kept under, or null when there was nothing to move.
  Future<String?> quarantine(String name);

  Future<void> delete(String name);
}

/// Names of the documents. They are part of what an installed copy has on
/// disk, so a name is never reused for something else.
abstract final class DocumentNames {
  /// What the user chose.
  static const String settings = 'settings.json';

  /// The passcode slots. Losing this document loses access to every capture
  /// that was encrypted with its key.
  static const String passcodes = 'passcodes.json';

  /// What the app remembers and could rebuild or do without.
  static const String remembered = 'state.json';

  /// Present while deletion of old pictures is on hold, because the settings
  /// could not be read at a start. Removed when the user dismisses the
  /// notice about it.
  static const String retentionHold = 'retention_hold.json';
}

/// What [PatientRead.readPatiently] found: the text (null when the document
/// was never written), or that every try failed.
typedef DocumentRead = ({String? text, bool failed});

/// Reading that tells "never written" apart from "could not be read".
extension PatientRead on DocumentStore {
  /// Reads [name], trying again a few times when reading throws: a file can
  /// be held for a moment by another program, such as a virus scanner or a
  /// backup. Never throws.
  Future<DocumentRead> readPatiently(String name, {int attempts = 3}) async {
    for (var attempt = 1; ; attempt++) {
      try {
        return (text: await read(name), failed: false);
      } on Object {
        if (attempt >= attempts) return (text: null, failed: true);
        await Future<void>.delayed(Duration(milliseconds: 100 * attempt));
      }
    }
  }
}
