import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/stamp_site.dart';

void main() {
  // The markup as the page has it: one line, no spaces between tags.
  String marked(String asset, String name) => [
    '<button class="btn dl" type="button" disabled aria-disabled="true" ',
    'data-asset="$asset">',
    '<span class="en">$name</span>',
    '<small class="soon"><span class="en">Coming soon</span></small>',
    '</button>',
  ].join();
  final button = marked('Ayna-android.apk', 'Android');
  final web = marked('web', 'Web');

  test('a file in the release becomes a link to its newest version', () {
    final out = stampSite(
      button,
      repository: 'owner/ayna',
      assets: {'Ayna-android.apk'},
    );
    expect(
      out,
      contains(
        'href="https://github.com/owner/ayna/releases/latest/download/'
        'Ayna-android.apk"',
      ),
    );
    expect(out, isNot(contains('Coming soon')));
    expect(out, isNot(contains('disabled')));
    expect(out, contains('<span class="en">Android</span>'));
    expect(out, contains('<span class="fa" lang="fa">دانلود</span>'));
  });

  test('a file the release does not have stays "coming soon"', () {
    final out = stampSite(button, repository: 'owner/ayna', assets: {});
    expect(out, button);
  });

  test('the web app is linked only when its path is given', () {
    expect(stampSite(web, repository: 'o/r', assets: {}), web);
    final out = stampSite(web, repository: 'o/r', assets: {}, webApp: 'app/');
    expect(out, contains('href="app/"'));
    expect(out, contains('Open in the browser'));
  });

  test('a repository that is not owner/name is refused', () {
    expect(
      () => stampSite(button, repository: 'x" onclick="y', assets: {}),
      throwsArgumentError,
    );
  });

  test('the real page has a marked button for every release file', () {
    // Read from the app folder, the working directory of `flutter test`.
    final page = File('../site/index.html').readAsStringSync();
    const files = [
      'Ayna-android.apk',
      'Ayna-windows-x64.zip',
      'Ayna-macos.zip',
      'Ayna-linux-x64.tar.gz',
      'web',
    ];
    for (final file in files) {
      expect(page, contains('data-asset="$file"'), reason: file);
    }
    final stamped = stampSite(
      page,
      repository: 'owner/ayna',
      assets: files.toSet(),
      webApp: 'app/',
    );
    expect(
      RegExp('<a class="btn dl"').allMatches(stamped).length,
      files.length,
    );
    expect(stamped, isNot(contains('class="soon"')));
  });
}
