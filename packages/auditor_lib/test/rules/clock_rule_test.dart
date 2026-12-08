// The rule: the system clock is read only through `package:clock`, so every
// test can set the time. Paths are relative to the package folder, which is
// the working directory of `flutter test`.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const List<String> _roots = ['lib', '../auditor_core/lib', '../../app/lib'];

/// Generated code, not written by hand.
final String _skipped = p.normalize('lib/l10n/gen');

final RegExp _systemClock = RegExp(r'DateTime\s*\.\s*(now|timestamp)\s*\(');

/// [source] with every comment replaced by spaces. Line breaks stay where
/// they are, so line numbers still match. String literals are kept, and a
/// `//` or `/*` inside one does not start a comment.
String stripComments(String source) {
  final out = StringBuffer();
  var i = 0;
  var blockDepth = 0;
  String? quote; // the delimiter of the string being read: ', ", ''' or """
  var raw = false;

  bool at(String token) => source.startsWith(token, i);

  void blank(int length) {
    for (var k = 0; k < length; k++) {
      out.write(source[i + k] == '\n' ? '\n' : ' ');
    }
    i += length;
  }

  void keep(int length) {
    out.write(source.substring(i, i + length));
    i += length;
  }

  while (i < source.length) {
    if (blockDepth > 0) {
      if (at('/*')) {
        blockDepth++;
        blank(2);
      } else if (at('*/')) {
        blockDepth--;
        blank(2);
      } else {
        blank(1);
      }
    } else if (quote != null) {
      if (!raw && source[i] == r'\' && i + 1 < source.length) {
        keep(2);
      } else if (at(quote)) {
        final length = quote.length;
        quote = null;
        keep(length);
      } else {
        keep(1);
      }
    } else if (at('//')) {
      final end = source.indexOf('\n', i);
      blank((end == -1 ? source.length : end) - i);
    } else if (at('/*')) {
      blockDepth = 1;
      blank(2);
    } else {
      raw = at('r"') || at("r'");
      final start = raw ? i + 1 : i;
      for (final delimiter in ['"""', "'''", '"', "'"]) {
        if (source.startsWith(delimiter, start)) {
          quote = delimiter;
          break;
        }
      }
      if (quote != null) {
        keep(start - i + quote.length);
      } else {
        raw = false;
        keep(1);
      }
    }
  }
  return out.toString();
}

/// `file:line` of every read of the system clock under [roots].
List<String> findSystemClockReads(List<String> roots) {
  final found = <String>[];
  for (final root in roots) {
    final files =
        Directory(root)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .where((f) => !p.isWithin(_skipped, p.normalize(f.path)))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final lines = stripComments(file.readAsStringSync()).split('\n');
      for (var n = 0; n < lines.length; n++) {
        if (_systemClock.hasMatch(lines[n])) {
          found.add('${p.normalize(file.path)}:${n + 1}: ${lines[n].trim()}');
        }
      }
    }
  }
  return found;
}

void main() {
  group('stripComments', () {
    test('removes line, doc and nested block comments, keeps line breaks', () {
      const source =
          'a(); // DateTime.now()\n'
          '/// DateTime.now() in a doc comment\n'
          '/* one /* two */ DateTime.now() */ b();\n'
          '/*\n DateTime.now()\n*/ c();';
      final stripped = stripComments(source);
      expect(_systemClock.hasMatch(stripped), isFalse);
      expect(stripped.split('\n'), hasLength(source.split('\n').length));
      expect(stripped, contains('a();'));
      expect(stripped, contains('b();'));
      expect(stripped, contains('c();'));
    });

    test('keeps code after a string that looks like a comment', () {
      const source =
          "final u = 'http://x'; final t = DateTime.now();\n"
          'final s = "/* not a comment"; DateTime.timestamp();\n'
          r"final r = r'\'; DateTime.now();";
      final lines = stripComments(source).split('\n');
      expect(lines.every(_systemClock.hasMatch), isTrue, reason: '$lines');
    });
  });

  test('the folders exist and hold code', () {
    for (final root in _roots) {
      expect(Directory(root).existsSync(), isTrue, reason: root);
    }
    final count = Directory('lib')
        .listSync(recursive: true)
        .where((e) => e.path.endsWith('.dart'))
        .length;
    expect(count, greaterThan(20));
  });

  test('no code reads the system clock except through package:clock', () {
    expect(
      findSystemClockReads(_roots),
      isEmpty,
      reason: 'use clockProvider, or a Clock passed in, instead',
    );
  });
}
