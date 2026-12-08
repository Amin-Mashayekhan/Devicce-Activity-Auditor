import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:auditor_lib/auditor_lib.dart';
import 'package:device_auditor/src/platform/desktop/frame_codec.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

/// Takes pictures of the main screen on Windows, Linux and macOS.
///
/// Flutter has no screenshot API for the desktop. On Windows the picture is
/// taken by the app's own native part; on macOS by `screencapture`; on Linux
/// by whichever of the common screenshot tools is installed. If there is
/// none, [open] says so and nothing is captured.
///
/// Capture runs only while the app's window is open: one picture is asked
/// for at a time, by this process.
class DesktopFrameGrabber implements FrameGrabber {
  DesktopFrameGrabber({required this.scratch, this._log});

  /// A private folder for the tools that can only write to a file. A picture
  /// stays there for the moment between being written and being read.
  final Directory scratch;
  final AppLog? _log;
  _Shooter? _shooter;

  /// Removes pictures a crash left in [scratch]. Called at start-up.
  Future<void> removeLeftovers() async {
    try {
      if (scratch.existsSync()) await scratch.delete(recursive: true);
    } on FileSystemException {
      // Tried again at the next start.
    }
  }

  @override
  Future<void> open() async {
    if (_shooter != null) return;
    final shooter = Platform.isWindows
        ? _WindowsShooter()
        : await CommandShooter.find(scratch);
    if (shooter == null) {
      throw const FrameGrabException(
        FrameGrabProblem.unsupported,
        'no screenshot tool found',
      );
    }
    try {
      await shooter.start();
    } on Object catch (e) {
      throw FrameGrabException(FrameGrabProblem.unsupported, '$e');
    }
    _log?.info('capture', 'screenshot tool: ${shooter.name}');
    _shooter = shooter;
  }

  @override
  Future<GrabbedFrame> grab(CaptureConfig config) async {
    final shooter = _shooter;
    if (shooter == null) {
      throw const FrameGrabException(FrameGrabProblem.failed, 'not open');
    }
    try {
      final frame = await shooter.shoot(config);
      return GrabbedFrame(
        bytes: frame.bytes,
        width: frame.width,
        height: frame.height,
        format: ImageFormat.jpeg,
      );
    } on FrameGrabException {
      rethrow;
    } on Object catch (e) {
      throw FrameGrabException(FrameGrabProblem.failed, '$e');
    }
  }

  @override
  Future<void> close() async {
    final shooter = _shooter;
    _shooter = null;
    await shooter?.stop();
  }

  /// The system never takes the screen away from a desktop tool.
  @override
  Stream<void> get ended => const Stream<void>.empty();
}

abstract class _Shooter {
  String get name;

  Future<void> start();

  Future<EncodedFrame> shoot(CaptureConfig config);

  Future<void> stop();
}

/// Windows: the app's own native part reads the screen with the system's
/// graphics API, scales and encodes it, and hands the JPEG back. The picture
/// never touches the disk unencrypted. See `windows/runner/screen_grabber.cpp`.
class _WindowsShooter implements _Shooter {
  static const MethodChannel _channel = MethodChannel('device_auditor/desktop');
  static const Duration _shotTimeout = Duration(seconds: 10);

  @override
  String get name => 'windows runner';

  @override
  Future<void> start() async {
    // Fails when the native part is not there, so that the session does not
    // start instead of starting and capturing nothing.
    if (await _channel.invokeMethod<bool>('available') != true) {
      throw StateError('the native screen reader did not answer');
    }
  }

  @override
  Future<EncodedFrame> shoot(CaptureConfig config) async {
    final answer = await _channel
        .invokeMapMethod<String, Object?>('grab', {
          'scalePercent': config.scalePercent,
          'quality': config.quality,
        })
        .timeout(_shotTimeout);
    final bytes = answer?['bytes'];
    final width = answer?['width'];
    final height = answer?['height'];
    if (bytes is! Uint8List ||
        bytes.isEmpty ||
        width is! int ||
        height is! int) {
      throw StateError('no picture in the answer');
    }
    return EncodedFrame(bytes, width, height);
  }

  @override
  Future<void> stop() async {}
}

/// Starts a process. Replaceable in tests.
typedef ProcessStarter = Future<Process> Function(
  String executable,
  List<String> arguments,
);

/// Linux and macOS: a screenshot tool is run once per picture. Tools that
/// can write the picture to their output are read from there; the others
/// write a file in the app's private folder, which is read and deleted at
/// once. The picture is then scaled and encoded in a background isolate.
///
/// Public only so that a test can reach it; the rest of the app uses it
/// through [DesktopFrameGrabber].
@visibleForTesting
class CommandShooter implements _Shooter {
  /// Runs the tool [name] with [_arguments]. A tool that can only write a
  /// file gets its arguments from [toFile] instead.
  CommandShooter(
    this.name,
    this._arguments,
    this._scratch, {
    this.toFile,
    this.timeout = const Duration(seconds: 15),
    this.killGrace = const Duration(seconds: 2),
    ProcessStarter start = Process.start,
  }) : _startProcess = start;

  @override
  final String name;
  final List<String> _arguments;
  final Directory _scratch;
  final ProcessStarter _startProcess;

  /// For tools that only write files: builds the arguments from the path.
  final List<String> Function(String path)? toFile;

  /// How long one run may take before the tool is killed.
  final Duration timeout;

  /// How long a killed tool gets to exit before it is killed harder.
  final Duration killGrace;

  static Future<CommandShooter?> find(Directory scratch) async {
    final candidates = <CommandShooter>[
      if (Platform.isMacOS)
        CommandShooter(
          'screencapture',
          const [],
          scratch,
          toFile: (path) => ['-x', '-t', 'png', path],
        )
      else ...[
        if (Platform.environment['XDG_SESSION_TYPE'] == 'wayland')
          CommandShooter('grim', const ['-t', 'png', '-'], scratch),
        CommandShooter('maim', const ['-u'], scratch),
        CommandShooter('import', const [
          '-silent',
          '-window',
          'root',
          'png:-',
        ], scratch),
        CommandShooter(
          'scrot',
          const [],
          scratch,
          toFile: (path) => ['-o', path],
        ),
        CommandShooter(
          'gnome-screenshot',
          const [],
          scratch,
          toFile: (path) => ['-f', path],
        ),
        CommandShooter(
          'spectacle',
          const [],
          scratch,
          toFile: (path) => ['-b', '-n', '-f', '-o', path],
        ),
      ],
    ];
    for (final candidate in candidates) {
      try {
        final found = await Process.run('which', [candidate.name]);
        if (found.exitCode == 0) return candidate;
      } on ProcessException {
        return null;
      }
    }
    return null;
  }

  @override
  Future<void> start() async {}

  @override
  Future<EncodedFrame> shoot(CaptureConfig config) async {
    final Uint8List png;
    final build = toFile;
    if (build == null) {
      png = await _run(_arguments, readOutput: true);
    } else {
      await _scratch.create(recursive: true);
      final file = File(p.join(_scratch.path, 'frame.png'));
      try {
        await _run(build(file.path), readOutput: false);
        png = await file.readAsBytes();
      } finally {
        // The picture is not encrypted: it must not outlive this call, on
        // success, on failure or on a timeout.
        _deleteQuietly(file);
      }
    }
    final quality = config.quality;
    final scale = config.scalePercent;
    return await Isolate.run(() => encodePngAsJpeg(png, quality, scale));
  }

  /// Runs the tool once and returns what it wrote to its output (when
  /// [readOutput] is set). Kills the tool if it takes longer than [timeout],
  /// so that it cannot write a picture later, when nobody deletes it.
  Future<Uint8List> _run(
    List<String> arguments, {
    required bool readOutput,
  }) async {
    final process = await _startProcess(name, arguments);
    // The pipes must be read, or a tool that writes much blocks on them.
    final output = <int>[];
    final stdoutDone = process.stdout.forEach(output.addAll).catchError((_) {});
    final stderrDone = process.stderr.drain<void>().catchError((_) {});
    final int code;
    try {
      code = await process.exitCode.timeout(timeout);
    } on TimeoutException {
      await _kill(process);
      rethrow;
    }
    // The pipes close with the tool; do not wait long for a stray child
    // that keeps them open.
    await Future.wait([stdoutDone, stderrDone])
        .timeout(killGrace, onTimeout: () => const []);
    if (code != 0) throw StateError('$name exited with $code');
    return readOutput ? Uint8List.fromList(output) : Uint8List(0);
  }

  /// Stops a tool that ran too long and waits, for a bounded time, until it
  /// is gone.
  Future<void> _kill(Process process) async {
    process.kill();
    try {
      await process.exitCode.timeout(killGrace);
      return;
    } on TimeoutException {
      // It ignored the polite request.
    }
    // Windows has only one kind of kill; there is nothing harder to try.
    if (Platform.isWindows) return;
    process.kill(ProcessSignal.sigkill);
    try {
      await process.exitCode.timeout(killGrace);
    } on TimeoutException {
      // Nothing more can be done; the file is still deleted by the caller.
    }
  }

  void _deleteQuietly(File file) {
    try {
      if (file.existsSync()) file.deleteSync();
    } on FileSystemException {
      // Removed at the next start-up by removeLeftovers.
    }
  }

  @override
  Future<void> stop() async {}
}
