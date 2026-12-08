import 'dart:convert';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/platform/document_store.dart';

/// The settings as read at start-up, with what happened while reading them.
class LoadedSettings {
  const LoadedSettings(
    this.settings, {
    this.damagedFileKeptAs,
    this.unreadable = false,
  });

  final AuditSettings settings;

  /// Set when the stored file could not be understood. The file was moved to
  /// this name and kept; the app runs on defaults.
  final String? damagedFileKeptAs;

  /// Set when reading the file failed, even after a few tries. The file is
  /// left as it is; the app runs on defaults.
  final bool unreadable;

  /// Whether [settings] are only the defaults standing in for settings the
  /// user may have changed.
  bool get inDoubt => damagedFileKeptAs != null || unreadable;
}

/// Reads and writes the settings document. The only code that does.
class SettingsRepository {
  SettingsRepository(this._documents);

  final DocumentStore _documents;

  /// Never throws. A missing file gives the defaults; so does a file that is
  /// not JSON, and that file is set aside, not overwritten. A file that
  /// cannot be read gives the defaults too, marked as such.
  Future<LoadedSettings> load() async {
    final read = await _documents.readPatiently(DocumentNames.settings);
    if (read.failed) {
      return const LoadedSettings(AuditSettings(), unreadable: true);
    }
    final text = read.text;
    if (text == null) return const LoadedSettings(AuditSettings());

    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      decoded = null;
    }
    if (decoded is! Map) {
      final keptAs = await _documents.quarantine(DocumentNames.settings);
      return LoadedSettings(const AuditSettings(), damagedFileKeptAs: keptAs);
    }
    final json = AuditSettings.migrate(decoded.cast<String, Object?>());
    return LoadedSettings(AuditSettings.fromJson(json));
  }

  Future<void> save(AuditSettings settings) => _documents.write(
    DocumentNames.settings,
    const JsonEncoder.withIndent('  ').convert(settings.toJson()),
  );

  /// Whether deletion of old pictures is on hold because the settings were
  /// in doubt at an earlier start. A marker that cannot be read counts as a
  /// hold: keeping pictures a little longer is the safe mistake.
  Future<bool> isRetentionHeld() async {
    final read = await _documents.readPatiently(DocumentNames.retentionHold);
    return read.failed || read.text != null;
  }

  /// Puts deletion on hold. Written at start-up when the settings are in
  /// doubt, so the hold also outlives a restart. It is a marker, not a
  /// setting: it records a problem, not a choice.
  Future<void> holdRetention() =>
      _documents.write(DocumentNames.retentionHold, '{"held":true}');

  /// Ends the hold. Called when the user dismisses the notice about it.
  Future<void> releaseRetention() =>
      _documents.delete(DocumentNames.retentionHold);
}
