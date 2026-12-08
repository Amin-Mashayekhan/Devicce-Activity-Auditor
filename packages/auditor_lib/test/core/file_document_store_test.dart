// Real files in a temporary folder, so real time: no fake_async here.

import 'dart:io';

import 'package:auditor_lib/src/core/storage/file_document_store.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  final stampedAt = DateTime.utc(2027, 1, 15, 8, 30, 15, 250);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('daa_documents_');
  });

  tearDown(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  FileDocumentStore store() =>
      FileDocumentStore(dir, clock: Clock.fixed(stampedAt));

  List<String> namesOnDisk() =>
      dir.listSync().map((e) => p.basename(e.path)).toList()..sort();

  test('a document that was never written reads as null', () async {
    expect(await store().read('settings.json'), isNull);
  });

  test('write then read gives the text back', () async {
    final documents = store();
    await documents.write('settings.json', '{"a": 1}');
    expect(await documents.read('settings.json'), '{"a": 1}');
    // Another instance on the same folder sees it: it is on disk.
    expect(await store().read('settings.json'), '{"a": 1}');
  });

  test('a second write replaces the first', () async {
    final documents = store();
    await documents.write('settings.json', 'first, and longer than the second');
    await documents.write('settings.json', 'second');
    expect(await documents.read('settings.json'), 'second');
  });

  test('a write leaves no temporary file behind', () async {
    final documents = store();
    await documents.write('settings.json', 'x');
    await documents.write('settings.json', 'y');
    expect(namesOnDisk(), ['settings.json']);
  });

  test('the folder is created by the first write', () async {
    final nested = Directory(p.join(dir.path, 'a', 'b'));
    final documents = FileDocumentStore(nested);
    await documents.write('state.json', 'z');
    expect(File(p.join(nested.path, 'state.json')).readAsStringSync(), 'z');
  });

  test('writes started together run in order and the last one wins', () async {
    final documents = store();
    final writes = [
      for (var i = 0; i < 25; i++) documents.write('settings.json', 'v$i'),
    ];
    // A read waits for the writes that were asked for before it.
    final read = documents.read('settings.json');
    await Future.wait(writes);
    expect(await read, 'v24');
    expect(await documents.read('settings.json'), 'v24');
    expect(namesOnDisk(), ['settings.json']);
  });

  test('a failed write is reported and does not block the next one', () async {
    final documents = store();
    // A folder where the temporary file must go makes the write fail.
    final blocker = Directory(p.join(dir.path, 'settings.json.tmp'))
      ..createSync();
    final first = documents.write('settings.json', 'lost');
    // Runs before the store's own chain moves on to the second write.
    final firstFailed = first.then<bool>(
      (_) => false,
      onError: (Object _) {
        blocker.deleteSync();
        return true;
      },
    );
    final second = documents.write('settings.json', 'kept');
    expect(await firstFailed, isTrue);
    await second;
    expect(await documents.read('settings.json'), 'kept');
  });

  test('quarantine moves the file to <name>.damaged-<utcMillis>', () async {
    final documents = store();
    await documents.write('settings.json', 'not json');
    final keptAs = await documents.quarantine('settings.json');
    expect(keptAs, 'settings.json.damaged-${stampedAt.millisecondsSinceEpoch}');
    expect(File(p.join(dir.path, keptAs)).readAsStringSync(), 'not json');
    expect(await documents.read('settings.json'), isNull);
    expect(namesOnDisk(), [keptAs]);
  });

  test('quarantine stamps the injected clock, not the system clock', () async {
    final local = DateTime(2030, 6, 1, 12);
    final documents = FileDocumentStore(dir, clock: Clock.fixed(local));
    await documents.write('passcodes.json', '?');
    expect(
      await documents.quarantine('passcodes.json'),
      'passcodes.json.damaged-${local.toUtc().millisecondsSinceEpoch}',
    );
  });

  test('quarantine of a missing document gives null', () async {
    expect(await store().quarantine('settings.json'), isNull);
    expect(namesOnDisk(), isEmpty);
  });

  test('delete removes the document; deleting a missing one is fine', () async {
    final documents = store();
    await documents.write('state.json', 'x');
    await documents.delete('state.json');
    expect(await documents.read('state.json'), isNull);
    expect(namesOnDisk(), isEmpty);
    await documents.delete('state.json');
  });
}
