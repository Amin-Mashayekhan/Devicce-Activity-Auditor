// Every translation must say everything the English text says, with the
// same placeholders, in its own letters and, for Arabic, with all the plural
// forms the language has. Read from the package folder, which is the working
// directory of `flutter test`.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Messages whose translation may be the same as the English text. Add a key
/// here only for text that has nothing to translate, and say why.
const Set<String> _sameInBothAllowed = {
  // "{width} × {height} · {size}": only placeholders and two symbols; the
  // numbers in it are formatted for the language before they arrive.
  'viewerInfo',
  // "GitHub": a brand name, written the same in every language.
  'projectContactGithub',
};

Map<String, String> _messages(String path) {
  final json =
      jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
  return {
    for (final entry in json.entries)
      if (!entry.key.startsWith('@')) entry.key: entry.value! as String,
  };
}

/// The argument names a message uses: `{name}`, and the `{name, plural, ...}`
/// or `{name, select, ...}` head, also inside the branches. Branch keys such
/// as `one`, `other` or `=0` and the text inside the branches are not names.
///
/// Throws a [FormatException] for a message whose braces do not form ICU
/// syntax, so a broken message fails here rather than in code generation.
Set<String> placeholdersOf(String message) {
  final names = <String>{};
  var i = 0;
  final identifier = RegExp(r'\s*([A-Za-z_][A-Za-z0-9_]*)\s*');
  final word = RegExp(r'\s*([^\s{},]+)\s*');

  Never fail(String why) => throw FormatException(why, message, i);

  void expectChar(String char) {
    if (i >= message.length || message[i] != char) fail('expected "$char"');
    i++;
  }

  late void Function() argument;

  // Text up to the end of the message, or up to the `}` closing a branch.
  void text({required bool inBranch}) {
    while (i < message.length) {
      final char = message[i];
      if (char == '}') {
        if (inBranch) return;
        fail('unmatched "}"');
      }
      if (char == '{') {
        i++;
        argument();
      } else {
        i++;
      }
    }
    if (inBranch) fail('unclosed branch');
  }

  argument = () {
    final name = identifier.matchAsPrefix(message, i);
    if (name == null) fail('expected an argument name');
    names.add(name.group(1)!);
    i = name.end;
    if (i < message.length && message[i] == '}') {
      i++;
      return;
    }
    expectChar(',');
    final type = word.matchAsPrefix(message, i);
    if (type == null) fail('expected an argument type');
    i = type.end;
    if (i < message.length && message[i] == '}') {
      i++; // e.g. {when, date}
      return;
    }
    expectChar(',');
    // Branches: `key{text}` until the closing brace.
    while (true) {
      final key = word.matchAsPrefix(message, i);
      if (key != null) i = key.end;
      if (i >= message.length) fail('unclosed argument');
      if (message[i] == '}') {
        if (key != null) fail('branch "${key.group(1)}" has no text');
        i++;
        return;
      }
      if (key == null) fail('expected a branch key');
      expectChar('{');
      text(inBranch: true);
      expectChar('}');
    }
  };

  text(inBranch: false);
  return names;
}

/// The translations, by language code. Each one is held to the English file.
const Map<String, String> _translations = {
  'ar': 'lib/l10n/app_ar.arb',
  'fa': 'lib/l10n/app_fa.arb',
};

/// Letters that belong to one of the two right-to-left languages and not to
/// the other: Persian yeh, keheh, gaf, peh, tcheh, jeh; Arabic yeh, kaf and
/// teh marbuta. Typing one language on the other's keyboard gives words that
/// look right, are spelled wrong, and break search and sorting.
final Map<String, RegExp> _foreignLetters = {
  'ar': RegExp('[یکگپچژ]'),
  'fa': RegExp('[يكة]'),
};

/// The branch keys of each plural argument of [message], by argument name.
Map<String, Set<String>> pluralBranchesOf(String message) {
  final result = <String, Set<String>>{};
  final head = RegExp(r'\{\s*([A-Za-z_]\w*)\s*,\s*plural\s*,');
  for (final match in head.allMatches(message)) {
    final branches = <String>{};
    var i = match.end;
    while (i < message.length) {
      while (i < message.length && message[i].trim().isEmpty) {
        i++;
      }
      if (i >= message.length || message[i] == '}') break;
      final open = message.indexOf('{', i);
      if (open < 0) break;
      branches.add(message.substring(i, open).trim());
      // Skip the branch's text, which may hold nested arguments.
      var depth = 0;
      i = open;
      do {
        if (message[i] == '{') depth++;
        if (message[i] == '}') depth--;
        i++;
      } while (depth > 0 && i < message.length);
    }
    result[match.group(1)!] = branches;
  }
  return result;
}

void main() {
  final english = _messages('lib/l10n/app_en.arb');
  final translations = {
    for (final MapEntry(:key, :value) in _translations.entries)
      key: _messages(value),
  };

  group('the placeholder reader', () {
    test('finds simple and plural arguments, not branch keys or words', () {
      expect(placeholdersOf('Hello'), <String>{});
      expect(placeholdersOf('{name} has {count} items'), {'name', 'count'});
      expect(
        placeholdersOf(
          '{count, plural, =0{none} one{one {thing}} other{{count} things}}',
        ),
        {'count', 'thing'},
      );
      expect(
        placeholdersOf('{who, select, male{he} female{she} other{they}}'),
        {'who'},
      );
      expect(placeholdersOf("The system's own record"), <String>{});
    });

    test('rejects broken messages', () {
      for (final broken in [
        '{count',
        'a } b',
        '{count, plural, one{x}',
        '{count, plural, one x}',
      ]) {
        expect(
          () => placeholdersOf(broken),
          throwsFormatException,
          reason: broken,
        );
      }
    });
    test('reads plural branches, also around nested arguments', () {
      expect(
        pluralBranchesOf(
          'x {count, plural, =0{none} one{one} other{{count} things}} y',
        ),
        {
          'count': {'=0', 'one', 'other'},
        },
      );
      expect(pluralBranchesOf('{name} only'), isEmpty);
    });
  });

  test('the English file has messages', () {
    expect(english.length, greaterThan(20));
  });

  for (final MapEntry(key: code, value: translated) in translations.entries) {
    group('$code:', () {
      test('the same message keys as English', () {
        final keys = english.keys.toSet();
        final theirs = translated.keys.toSet();
        expect(keys.difference(theirs), isEmpty, reason: 'missing in $code');
        expect(theirs.difference(keys), isEmpty, reason: 'only in $code');
      });

      test('every message uses the placeholders of the English one', () {
        final mismatches = <String>[];
        for (final key in english.keys) {
          final text = translated[key];
          if (text == null) continue;
          final Set<String> en;
          final Set<String> theirs;
          try {
            en = placeholdersOf(english[key]!);
            theirs = placeholdersOf(text);
          } on FormatException catch (e) {
            mismatches.add('$key: not valid ICU (${e.message})');
            continue;
          }
          if (!_sameSet(en, theirs)) {
            mismatches.add('$key: en $en, $code $theirs');
          }
        }
        expect(mismatches, isEmpty);
      });

      test('no message is empty or a copy of the English one', () {
        final problems = <String>[
          for (final entry in translated.entries)
            if (entry.value.trim().isEmpty)
              '${entry.key}: empty'
            else if (entry.value == english[entry.key] &&
                !_sameInBothAllowed.contains(entry.key))
              '${entry.key}: same as English',
        ];
        expect(problems, isEmpty);
      });

      test('no letter of the other right-to-left language', () {
        final pattern = _foreignLetters[code]!;
        final problems = [
          for (final entry in translated.entries)
            if (pattern.hasMatch(entry.value)) entry.key,
        ];
        expect(problems, isEmpty);
      });
    });
  }

  test('ar: every plural has the forms Arabic needs', () {
    // Arabic says one, two, a few (3 to 10) and many (11 to 99) differently;
    // a message with only "one" and "other" reads wrong for most numbers.
    const needed = {'one', 'two', 'few', 'many', 'other'};
    final problems = <String>[];
    for (final entry in translations['ar']!.entries) {
      for (final plural in pluralBranchesOf(entry.value).entries) {
        final missing = needed.difference(plural.value);
        if (missing.isNotEmpty) {
          problems.add('${entry.key} (${plural.key}): no $missing');
        }
      }
    }
    expect(problems, isEmpty);
  });
}

bool _sameSet(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);
