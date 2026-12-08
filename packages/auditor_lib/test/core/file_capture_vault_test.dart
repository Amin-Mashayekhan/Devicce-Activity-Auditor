// Real files in a temporary folder, so real time: no fake_async here.

import 'dart:io';
import 'dart:typed_data';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/crypto/vault_cipher.dart';
import 'package:auditor_lib/src/core/platform/capture_vault.dart';
import 'package:auditor_lib/src/core/storage/file_capture_vault.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/unit_harness.dart';

Matcher _readFails(CaptureReadProblem problem) => throwsA(
  isA<CaptureReadException>().having((e) => e.problem, 'problem', problem),
);

Matcher _writeFails(CaptureWriteProblem problem) => throwsA(
  isA<CaptureWriteException>().having((e) => e.problem, 'problem', problem),
);

bool _contains(List<int> haystack, List<int> needle) {
  outer:
  for (var i = 0; i + needle.length <= haystack.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}

/// Layout overhead of the cipher: magic, nonce, tag.
const int _envelope = 4 + 12 + 16;

void main() {
  late Directory base;
  late Directory folder;
  late VaultKeyHolder keys;
  late FileCaptureVault vault;

  // Plain bytes with a recognisable run in the middle.
  final marker = 'PLAINTEXT-MARKER-0123456789'.codeUnits;
  final image = Uint8List.fromList([
    ...List.generate(200, (i) => i),
    ...marker,
    ...List.generate(200, (i) => 255 - i),
  ]);

  setUp(() async {
    base = await Directory.systemTemp.createTemp('daa_vault_');
    folder = Directory(p.join(base.path, 'captures'));
    keys = VaultKeyHolder()..set(List.filled(32, 3));
    vault = FileCaptureVault(
      directory: folder,
      cipher: AesGcmVaultCipher(keys),
    );
  });

  tearDown(() async {
    if (base.existsSync()) await base.delete(recursive: true);
  });

  Future<CaptureRecord> put({DateTime? at, Uint8List? bytes}) => vault.put(
    takenAt: at ?? t0,
    width: 600,
    height: 1200,
    quality: 65,
    scalePercent: 60,
    format: ImageFormat.webp,
    imageBytes: bytes ?? image,
  );

  List<String> namesIn(Directory d) =>
      d.listSync().map((e) => p.basename(e.path)).toList()..sort();

  test('a stored capture is listed under its file name', () async {
    final record = await put();
    final listed = await vault.list();
    expect(listed, [record]);
    expect(namesIn(folder), [record.id]);
    expect(record.takenAt, t0);
    expect(record.width, 600);
    expect(record.format, ImageFormat.webp);
  });

  test('byteSize is the size on disk, envelope included', () async {
    // CaptureRecord.byteSize: "Size on disk in bytes, including the
    // encryption envelope."
    final record = await put();
    final onDisk = File(p.join(folder.path, record.id)).lengthSync();
    expect(record.byteSize, onDisk);
    expect(record.byteSize, image.length + _envelope);
    expect((await vault.list()).single.byteSize, onDisk);
  });

  test('read gives back the original image bytes', () async {
    final record = await put();
    expect(await vault.read(record.id), image);
  });

  test('the file on disk does not contain the image in the clear', () async {
    final record = await put();
    final onDisk = File(p.join(folder.path, record.id)).readAsBytesSync();
    expect(_contains(onDisk, marker), isFalse);
    expect(_contains(image, marker), isTrue, reason: 'the check itself works');
  });

  test('files that are not capture names are not listed', () async {
    final record = await put();
    await folder.create(recursive: true);
    for (final name in [
      'notes.txt',
      'cap1_broken.webp',
      '${record.id}.tmp',
      'cap1_1_0x10_q50_s50_b10.webp', // zero width
      'cap1_1_10x10_q50_s50_b10.gif', // unknown format
    ]) {
      File(p.join(folder.path, name)).writeAsStringSync('x');
    }
    Directory(p.join(folder.path, 'sub')).createSync();
    expect(await vault.list(), [record]);
  });

  test('removeLeftovers deletes temporary files and nothing else', () async {
    final record = await put();
    // What an interrupted put of the next frame would have left.
    final temporary = '${CaptureFileName.format(record)}.tmp';
    for (final name in ['half.tmp', temporary, 'notes.txt']) {
      File(p.join(folder.path, name)).writeAsStringSync('x');
    }
    await vault.removeLeftovers();
    expect(namesIn(folder), [record.id, 'notes.txt']..sort());
  });

  test(
    'removeLeftovers on a folder that does not exist does nothing',
    () async {
      await vault.removeLeftovers();
      expect(folder.existsSync(), isFalse);
    },
  );

  test('read of an id that is not stored says missing', () async {
    await put();
    final other = CaptureRecord(
      takenAt: t0.add(const Duration(seconds: 1)),
      width: 1,
      height: 1,
      quality: 50,
      scalePercent: 50,
      format: ImageFormat.jpeg,
      byteSize: 1,
    );
    await expectLater(
      vault.read(other.id),
      _readFails(CaptureReadProblem.missing),
    );
  });

  test(
    'an id that is not a capture name never reaches outside the folder',
    () async {
      final record = await put();
      // A real, readable capture placed one folder up, and a plain file.
      final outsideCapture = File(p.join(base.path, record.id))
        ..writeAsBytesSync(
          File(p.join(folder.path, record.id)).readAsBytesSync(),
        );
      final outsidePlain = File(p.join(base.path, 'x'))
        ..writeAsStringSync('keep');

      for (final id in [
        '../x',
        '../${record.id}',
        '..${Platform.pathSeparator}${record.id}',
        p.join(base.path, record.id),
        '',
      ]) {
        await expectLater(
          vault.read(id),
          _readFails(CaptureReadProblem.missing),
          reason: id,
        );
      }
      await vault.delete(['../x', '../${record.id}', p.join(base.path, 'x')]);
      expect(outsideCapture.existsSync(), isTrue);
      expect(outsidePlain.readAsStringSync(), 'keep');
      expect(namesIn(folder), [record.id]);
    },
  );

  test('a file damaged on disk reads as damaged', () async {
    final record = await put();
    final file = File(p.join(folder.path, record.id));
    final bytes = file.readAsBytesSync();
    bytes[bytes.length ~/ 2] ^= 0xFF;
    file.writeAsBytesSync(bytes);
    await expectLater(
      vault.read(record.id),
      _readFails(CaptureReadProblem.damaged),
    );
  });

  test('without the key, read says locked and put says locked', () async {
    final record = await put();
    keys.clear();
    await expectLater(
      vault.read(record.id),
      _readFails(CaptureReadProblem.locked),
    );
    await expectLater(
      put(at: t0.add(const Duration(minutes: 1))),
      _writeFails(CaptureWriteProblem.locked),
    );
    // Nothing was written by the refused put.
    expect(namesIn(folder), [record.id]);
  });

  test('put and delete announce themselves on changes', () async {
    var changes = 0;
    final subscription = vault.changes.listen((_) => changes++);
    addTearDown(subscription.cancel);

    final a = await put();
    final b = await put(at: t0.add(const Duration(seconds: 30)));
    await pumpEventQueue();
    expect(changes, 2);

    await vault.delete([a.id, b.id]);
    await pumpEventQueue();
    expect(changes, 3);
    expect(namesIn(folder), isEmpty);
    expect(await vault.list(), isEmpty);

    // Deleting what is not there changes nothing and says nothing.
    await vault.delete([a.id, 'notes.txt']);
    await pumpEventQueue();
    expect(changes, 3);
  });

  test('list of a folder that does not exist yet is empty', () async {
    expect(folder.existsSync(), isFalse);
    expect(await vault.list(), isEmpty);
  });

  test('the first put creates the folder', () async {
    await put();
    expect(folder.existsSync(), isTrue);
  });
}
