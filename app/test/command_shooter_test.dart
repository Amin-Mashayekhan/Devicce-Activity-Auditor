// The Linux/macOS screenshot-tool runner, tested with a fake process so it
// runs on every platform.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:auditor_lib/auditor_lib.dart';
import 'package:device_auditor/src/platform/desktop/desktop_frame_grabber.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

const _config = CaptureConfig(quality: 60, scalePercent: 50);

Uint8List _png() {
  final picture = img.Image(width: 40, height: 20);
  return img.encodePng(picture);
}

/// A process that does nothing by itself: the test decides when it exits.
class _FakeProcess implements Process {
  final Completer<int> _exit = Completer<int>();
  final List<ProcessSignal> signals = [];

  /// The signals that make it exit.
  Set<ProcessSignal> diesOn = {ProcessSignal.sigterm, ProcessSignal.sigkill};
  final StreamController<List<int>> out = StreamController<List<int>>();

  void exit(int code) {
    if (_exit.isCompleted) return;
    _exit.complete(code);
    unawaited(out.close());
  }

  @override
  Future<int> get exitCode => _exit.future;

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    signals.add(signal);
    if (diesOn.contains(signal)) exit(-9);
    return true;
  }

  @override
  Stream<List<int>> get stdout => out.stream;

  @override
  Stream<List<int>> get stderr => const Stream<List<int>>.empty();

  @override
  IOSink get stdin => throw UnimplementedError();

  @override
  int get pid => 1;
}

void main() {
  late Directory base;
  late Directory scratch;

  setUp(() async {
    base = await Directory.systemTemp.createTemp('daa_shooter_');
    scratch = Directory(p.join(base.path, 'grab'));
  });

  tearDown(() async {
    if (base.existsSync()) await base.delete(recursive: true);
  });

  List<File> leftovers() => scratch.existsSync()
      ? scratch.listSync().whereType<File>().toList()
      : <File>[];

  test('a success reads the file and then deletes it', () async {
    File? written;
    final shooter = CommandShooter(
      'tool',
      const [],
      scratch,
      toFile: (path) => [path],
      start: (exe, args) async {
        written = File(args.single)..writeAsBytesSync(_png());
        return _FakeProcess()..exit(0);
      },
    );

    final frame = await shooter.shoot(_config);

    expect(frame.width, 20);
    expect(frame.height, 10);
    expect(written!.existsSync(), isFalse);
    expect(leftovers(), isEmpty);
  });

  test('a tool that fails leaves no file behind', () async {
    final shooter = CommandShooter(
      'tool',
      const [],
      scratch,
      toFile: (path) => [path],
      start: (exe, args) async {
        File(args.single).writeAsBytesSync([1, 2, 3]);
        return _FakeProcess()..exit(2);
      },
    );

    await expectLater(shooter.shoot(_config), throwsStateError);
    expect(leftovers(), isEmpty);
  });

  test('a timeout kills the tool and leaves no file behind', () async {
    final process = _FakeProcess();
    final shooter = CommandShooter(
      'tool',
      const [],
      scratch,
      toFile: (path) => [path],
      timeout: const Duration(milliseconds: 50),
      start: (exe, args) async {
        // The tool has begun writing its picture.
        File(args.single).writeAsBytesSync(_png());
        return process;
      },
    );

    await expectLater(shooter.shoot(_config), throwsA(isA<TimeoutException>()));

    expect(process.signals, [ProcessSignal.sigterm]);
    expect(leftovers(), isEmpty);
  });

  test('a tool that ignores the first kill is killed harder', () async {
    final process = _FakeProcess()..diesOn = {ProcessSignal.sigkill};
    final shooter = CommandShooter(
      'tool',
      const [],
      scratch,
      toFile: (path) => [path],
      timeout: const Duration(milliseconds: 50),
      killGrace: const Duration(milliseconds: 50),
      start: (exe, args) async => process,
    );

    await expectLater(shooter.shoot(_config), throwsA(isA<TimeoutException>()));

    expect(process.signals, [ProcessSignal.sigterm, ProcessSignal.sigkill]);
    expect(await process.exitCode, -9);
  }, skip: Platform.isWindows ? 'Windows has one kind of kill' : null);

  test('a tool that prints its picture is read from its output', () async {
    final process = _FakeProcess();
    final shooter = CommandShooter(
      'tool',
      const ['-'],
      scratch,
      start: (exe, args) async {
        process.out.add(_png());
        process.exit(0);
        return process;
      },
    );

    final frame = await shooter.shoot(_config);

    expect(frame.width, 20);
  });
}
