// Runs one of the tests in integration_test/ inside the real app on a device
// and reports whether it passed.
//
//   dart run tool/e2e.dart windows integration_test/app_flow_test.dart
//   dart run tool/e2e.dart emulator-5554 integration_test/app_flow_test.dart
//
// It starts `flutter run` with the test as the entry point, waits for the
// test's verdict in the output, closes the app and exits with 0 or 1.
//
// Why not `flutter test -d`: that needs the integration_test package, whose
// Android part would then be built into every debug build of the app. This
// way the app has no test code or test library in it.
//
// This is a developer tool, so it prints.
// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> arguments) async {
  if (arguments.length < 2) {
    stderr.writeln('usage: dart run tool/e2e.dart <device> <test file>');
    exit(64);
  }
  final device = arguments[0];
  final test = arguments[1];
  const limit = Duration(minutes: 20);

  final process = await Process.start('flutter', [
    'run',
    '-d',
    device,
    '-t',
    test,
  ], runInShell: true);

  final verdict = Completer<bool>();
  void read(Stream<List<int>> stream) {
    stream
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen((line) {
          print(line);
          if (verdict.isCompleted) return;
          if (line.contains('All tests passed!')) verdict.complete(true);
          if (line.contains('Some tests failed') ||
              line.contains('Gradle task') && line.contains('failed') ||
              line.contains('Error launching application') ||
              line.contains('Build process failed')) {
            verdict.complete(false);
          }
        });
  }

  read(process.stdout);
  read(process.stderr);
  unawaited(
    process.exitCode.then((code) {
      if (!verdict.isCompleted) {
        print('flutter run ended with $code before the test gave a verdict');
        verdict.complete(false);
      }
    }),
  );

  final passed = await verdict.future.timeout(
    limit,
    onTimeout: () {
      print('no verdict after ${limit.inMinutes} minutes');
      return false;
    },
  );

  // Ask flutter run to close the app; make sure it is gone either way.
  try {
    process.stdin.writeln('q');
    await process.stdin.flush();
  } on Object {
    // Already gone.
  }
  await process.exitCode.timeout(
    const Duration(seconds: 20),
    onTimeout: () {
      process.kill();
      return -1;
    },
  );
  print(
    passed ? 'E2E PASSED: $test on $device' : 'E2E FAILED: $test on $device',
  );
  exit(passed ? 0 : 1);
}
