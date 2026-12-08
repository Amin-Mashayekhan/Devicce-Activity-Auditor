import 'dart:convert';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/platform/document_store.dart';
import 'package:auditor_lib/src/core/platform/fakes/memory_document_store.dart';
import 'package:auditor_lib/src/features/settings/data/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/unit_harness.dart';

/// A store whose reads fail, like a folder the app may not open.
class _UnreadableStore extends MemoryDocumentStore {
  @override
  Future<String?> read(String name) async =>
      throw StateError('permission denied');
}

/// A store whose first read fails, like a file a virus scanner holds for a
/// moment.
class _FlakyStore extends MemoryDocumentStore {
  _FlakyStore(super.initial);

  bool _failed = false;

  @override
  Future<String?> read(String name) async {
    if (!_failed) {
      _failed = true;
      throw StateError('busy');
    }
    return await super.read(name);
  }
}

void main() {
  const name = DocumentNames.settings;

  test('no file gives the defaults and writes nothing', () async {
    final store = MemoryDocumentStore();
    final loaded = await SettingsRepository(store).load();
    expect(loaded.settings, const AuditSettings());
    expect(loaded.damagedFileKeptAs, isNull);
    expect(store.writeLog, isEmpty);
    expect(store.documents, isEmpty);
  });

  test(
    'a file that cannot be read gives the defaults and is left alone',
    () async {
      final store = _UnreadableStore()..documents[name] = '{}';
      final loaded = await SettingsRepository(store).load();
      expect(loaded.settings, const AuditSettings());
      expect(loaded.damagedFileKeptAs, isNull);
      expect(store.documents.keys, [name]);
    },
  );

  test('non-default settings survive save and load', () async {
    final store = MemoryDocumentStore();
    final settings = AuditSettings(
      intervalSeconds: 10,
      quality: 80,
      scalePercent: 50,
      retentionDays: 14,
      storageCapBytes: 512 * ByteUnits.mib,
      activeHoursPerDay: 6.5,
      autoLockSeconds: 300,
      biometricUnlock: true,
      language: AppLanguage.persian,
      themeMode: AppThemeMode.dark,
      disclosureAcceptedAt: t0,
    );
    final repository = SettingsRepository(store);
    await repository.save(settings);
    expect(store.writeLog, [name]);
    final stored = jsonDecode(store.documents[name]!) as Map;
    expect(stored['schemaVersion'], AuditSettings.currentSchemaVersion);

    final loaded = await SettingsRepository(store).load();
    expect(loaded.settings, settings);
    expect(loaded.damagedFileKeptAs, isNull);
  });

  for (final (label, text) in [
    ('not JSON', '{"quality": 80'),
    ('a JSON list', '[1, 2, 3]'),
    ('a JSON string', '"settings"'),
    ('empty', ''),
  ]) {
    test('a file that is $label gives the defaults and is set aside', () async {
      final store = MemoryDocumentStore({name: text});
      final loaded = await SettingsRepository(store).load();
      expect(loaded.settings, const AuditSettings());
      final keptAs = loaded.damagedFileKeptAs;
      expect(keptAs, isNotNull);
      expect(keptAs, startsWith('$name.damaged-'));
      // Kept, not overwritten: the user's data can still be recovered.
      expect(store.documents[keptAs], text);
      expect(store.documents.containsKey(name), isFalse);
      expect(store.writeLog, isEmpty);
    });
  }

  test('bad fields fall back one by one; good ones and unknown keys are kept or ignored', () async {
    final store = MemoryDocumentStore({
      name: jsonEncode({
        'schemaVersion': 1,
        'intervalSeconds': 1, // below the minimum
        'quality': '80', // wrong type
        'scalePercent': 50, // fine
        'retentionDays': 1000, // above the maximum
        'storageCapBytes': 1.5, // wrong type
        'activeHoursPerDay': 3, // an int is a fine number of hours
        'autoLockSeconds': -5, // below the minimum
        'biometricUnlock': 'yes', // only true is true
        'language': 'klingon', // unknown name
        'themeMode': 'dark', // fine
        'disclosureAcceptedAtMs': 'yesterday', // wrong type
        'addedByAFutureVersion': {'x': 1},
      }),
    });
    final loaded = await SettingsRepository(store).load();
    expect(
      loaded.settings,
      const AuditSettings(
        scalePercent: 50,
        activeHoursPerDay: 3,
        themeMode: AppThemeMode.dark,
      ),
    );
    // One bad field is not a damaged file.
    expect(loaded.damagedFileKeptAs, isNull);
    expect(store.documents.keys, [name]);
    expect(store.writeLog, isEmpty);
  });

  test('values exactly at the limits are kept', () async {
    final store = MemoryDocumentStore({
      name: jsonEncode({
        'intervalSeconds': CaptureLimits.minIntervalSeconds,
        'quality': CaptureLimits.maxQuality,
        'scalePercent': CaptureLimits.minScalePercent,
        'retentionDays': SettingsLimits.maxRetentionDays,
        'storageCapBytes': SettingsLimits.minCapBytes,
        'activeHoursPerDay': SettingsLimits.maxActiveHours,
        'autoLockSeconds': 0,
      }),
    });
    final loaded = await SettingsRepository(store).load();
    expect(
      loaded.settings,
      const AuditSettings(
        intervalSeconds: CaptureLimits.minIntervalSeconds,
        quality: CaptureLimits.maxQuality,
        scalePercent: CaptureLimits.minScalePercent,
        retentionDays: SettingsLimits.maxRetentionDays,
        storageCapBytes: SettingsLimits.minCapBytes,
        activeHoursPerDay: SettingsLimits.maxActiveHours,
        autoLockSeconds: 0,
      ),
    );
  });

  test('an empty JSON object is a valid file of defaults', () async {
    final store = MemoryDocumentStore({name: '{}'});
    final loaded = await SettingsRepository(store).load();
    expect(loaded.settings, const AuditSettings());
    expect(loaded.damagedFileKeptAs, isNull);
  });

  test('a file that cannot be read gives the defaults, marked, and is left '
      'alone', () async {
    final store = MemoryDocumentStore({name: '{"retentionDays": 3}'})
      ..failingReads.add(name);
    final loaded = await SettingsRepository(store).load();
    expect(loaded.unreadable, isTrue);
    expect(loaded.inDoubt, isTrue);
    expect(loaded.settings, const AuditSettings());
    expect(store.documents[name], '{"retentionDays": 3}');
    expect(store.writeLog, isEmpty);
  });

  test('a read that fails once is tried again', () async {
    final store = _FlakyStore({name: '{"retentionDays": 3}'});
    final loaded = await SettingsRepository(store).load();
    expect(loaded.inDoubt, isFalse);
    expect(loaded.settings.retentionDays, 3);
  });

  test('the retention hold is written, seen and released', () async {
    final store = MemoryDocumentStore();
    final repository = SettingsRepository(store);
    expect(await repository.isRetentionHeld(), isFalse);
    await repository.holdRetention();
    expect(await repository.isRetentionHeld(), isTrue);
    await repository.releaseRetention();
    expect(await repository.isRetentionHeld(), isFalse);

    // A marker that cannot be read counts as a hold.
    store.documents[DocumentNames.retentionHold] = '{}';
    store.failingReads.add(DocumentNames.retentionHold);
    expect(await repository.isRetentionHeld(), isTrue);
  });
}
