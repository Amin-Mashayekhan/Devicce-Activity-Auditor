// The library's version constant and the runner's pubspec must not drift
// apart. The path is relative to the package folder, which is the working
// directory of `flutter test`.

import 'dart:io';

import 'package:auditor_lib/src/app/app_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'appVersion is the version of the app pubspec without its build number',
    () {
      final pubspec = File('../../app/pubspec.yaml').readAsStringSync();
      final match = RegExp(
        r'''^version:\s*['"]?([^\s'"#]+)''',
        multiLine: true,
      ).firstMatch(pubspec);
      expect(match, isNotNull, reason: 'no version: line in app/pubspec.yaml');
      final version = match!.group(1)!.split('+').first;
      expect(version, matches(RegExp(r'^\d+\.\d+\.\d+')));
      expect(appVersion, version);
    },
  );
}
