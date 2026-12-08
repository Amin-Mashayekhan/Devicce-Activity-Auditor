// The browser's storage, run against idb_shim's in-memory IndexedDB: the same
// code paths as in a browser, without one.

import 'dart:typed_data';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/idb.dart';
import 'package:auditor_lib/src/core/crypto/vault_cipher.dart';
import 'package:auditor_lib/src/core/platform/capture_vault.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_client_memory.dart';

import '../support/unit_harness.dart';

Matcher _readFails(CaptureReadProblem problem) => throwsA(
  isA<CaptureReadException>().having((e) => e.problem, 'problem', problem),
);

void main() {
  late IdbFactory factory;
  late AuditorIdb idb;
  late VaultKeyHolder keys;
  late IdbCaptureVault vault;

  final image = Uint8List.fromList(List.generate(300, (i) => i % 251));

  setUp(() async {
    factory = newIdbFactoryMemory();
    idb = await AuditorIdb.open(factory);
    keys = VaultKeyHolder()..set(List.filled(32, 5));
    vault = IdbCaptureVault(idb, AesGcmVaultCipher(keys));
  });

  Future<CaptureRecord> put({DateTime? at}) => vault.put(
    takenAt: at ?? t0,
    width: 800,
    height: 450,
    quality: 60,
    scalePercent: 50,
    format: ImageFormat.webp,
    imageBytes: image,
  );

  group('documents', () {
    test('a document that was never written reads as null', () async {
      expect(await IdbDocumentStore(idb).read('settings.json'), isNull);
    });

    test('write then read gives the text back, and write replaces', () async {
      final store = IdbDocumentStore(idb);
      await store.write('settings.json', '{"a":1}');
      expect(await store.read('settings.json'), '{"a":1}');
      await store.write('settings.json', '{"a":2}');
      expect(await store.read('settings.json'), '{"a":2}');
    });

    test('a document survives closing and reopening the database', () async {
      await IdbDocumentStore(idb).write('lock.json', 'kept');
      final again = await AuditorIdb.open(factory);
      expect(await IdbDocumentStore(again).read('lock.json'), 'kept');
    });

    test('delete removes the document, and is quiet when none', () async {
      final store = IdbDocumentStore(idb);
      await store.write('lock.json', 'x');
      await store.delete('lock.json');
      expect(await store.read('lock.json'), isNull);
      await store.delete('lock.json');
    });

    test('quarantine moves the document aside under a dated name', () async {
      final clock = MutableClock();
      final store = IdbDocumentStore(idb, clock: clock.clock);
      await store.write('settings.json', 'damaged text');
      final keptAs = await store.quarantine('settings.json');
      expect(keptAs, 'settings.json.damaged-${t0.millisecondsSinceEpoch}');
      expect(await store.read('settings.json'), isNull);
      expect(await store.read(keptAs!), 'damaged text');
    });

    test('quarantine of a document that is not there gives null', () async {
      expect(await IdbDocumentStore(idb).quarantine('settings.json'), isNull);
    });
  });

  group('captures', () {
    test('a stored capture is listed, and its name is its record', () async {
      final record = await put();
      expect(await vault.list(), [record]);
      expect(CaptureFileName.tryParse(record.id), record);
      expect(record.takenAt, t0);
      // Magic, nonce and tag around the picture.
      expect(record.byteSize, image.length + 4 + 12 + 16);
    });

    test('read gives back the picture', () async {
      final record = await put();
      expect(await vault.read(record.id), image);
    });

    test('captures survive reopening the database', () async {
      final record = await put();
      final again = IdbCaptureVault(
        await AuditorIdb.open(factory),
        AesGcmVaultCipher(keys),
      );
      expect(await again.list(), [record]);
      expect(await again.read(record.id), image);
    });

    test('a capture that is not there reads as missing', () async {
      await expectLater(
        vault.read('cap1_1_10x10_q50_s50_b10.webp'),
        _readFails(CaptureReadProblem.missing),
      );
    });

    test('without the key nothing is stored and nothing is read', () async {
      final record = await put();
      keys.clear();
      await expectLater(
        vault.read(record.id),
        _readFails(CaptureReadProblem.locked),
      );
      await expectLater(
        put(at: t0.add(const Duration(minutes: 1))),
        throwsA(
          isA<CaptureWriteException>().having(
            (e) => e.problem,
            'problem',
            CaptureWriteProblem.locked,
          ),
        ),
      );
      expect(await vault.list(), [record]);
    });

    test('a capture sealed with another key reads as damaged', () async {
      final record = await put();
      keys.set(List.filled(32, 9));
      await expectLater(
        vault.read(record.id),
        _readFails(CaptureReadProblem.damaged),
      );
    });

    test('delete removes only the named captures and reports once', () async {
      final first = await put();
      final second = await put(at: t0.add(const Duration(minutes: 1)));
      final third = await put(at: t0.add(const Duration(minutes: 2)));
      var changes = 0;
      final subscription = vault.changes.listen((_) => changes++);
      await vault.delete([first.id, third.id]);
      await pumpEventQueue();
      expect(await vault.list(), [second]);
      expect(changes, 1);
      await vault.delete(const []);
      await pumpEventQueue();
      expect(changes, 1, reason: 'nothing was deleted');
      await subscription.cancel();
    });

    test('every stored capture is reported as a change', () async {
      var changes = 0;
      final subscription = vault.changes.listen((_) => changes++);
      await put();
      await put(at: t0.add(const Duration(minutes: 1)));
      await pumpEventQueue();
      expect(changes, 2);
      await subscription.cancel();
    });

    test('entries whose key is not a capture name are not listed', () async {
      final record = await put();
      // Written the way a foreign or older version would have.
      final database = await factory.open(AuditorIdb.databaseName);
      final transaction = database.transaction(
        AuditorIdb.capturesStore,
        idbModeReadWrite,
      );
      await transaction
          .objectStore(AuditorIdb.capturesStore)
          .put(Uint8List(3), 'notes.txt');
      await transaction.completed;
      // Not closed: the in-memory factory shares one database between
      // connections, unlike a browser.
      expect(await vault.list(), [record]);
    });
  });
}
