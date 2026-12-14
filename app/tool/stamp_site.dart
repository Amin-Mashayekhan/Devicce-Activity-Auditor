// Turns the landing page's "Coming soon" download buttons into links, for
// the files the newest release really has. Run by the release workflow on
// the copy of `site/index.html` it deploys; the file in the repository keeps
// its buttons, so the page never links to a file that does not exist.
//
//   dart run app/tool/stamp_site.dart public/index.html \
//       --repository owner/name --assets Ayna-android.apk,Ayna-macos.zip \
//       --web-app app/
//
// A button is marked in the page as
//   <button class="btn dl" ... data-asset="Ayna-android.apk">NAME<small
//   class="soon">COMING SOON</small></button>
// and becomes
//   <a class="btn dl" href="https://github.com/.../latest/download/...">NAME
//   <small>DOWNLOAD</small></a>
// `data-asset="web"` is the web app, linked to the `--web-app` path.

import 'dart:io';

/// The words on a button that has become a link, in the page's languages.
const Map<String, String> _download = {
  'en': 'Download',
  'ar': 'تنزيل',
  'fa': 'دانلود',
};
const Map<String, String> _open = {
  'en': 'Open in the browser',
  'ar': 'افتحه في المتصفح',
  'fa': 'باز کردن در مرورگر',
};

final RegExp _button = RegExp(
  r'<button class="btn dl"[^>]*\bdata-asset="([^"]+)"[^>]*>'
  '(.*?)<small class="soon">.*?</small></button>',
  dotAll: true,
);

/// [html] with a link for every marked button whose file is in [assets]
/// (or, for the web app, when [webApp] is given). Other buttons stay as
/// they are.
String stampSite(
  String html, {
  required String repository,
  required Set<String> assets,
  String? webApp,
}) {
  if (!RegExp(r'^[\w.-]+/[\w.-]+$').hasMatch(repository)) {
    throw ArgumentError.value(repository, 'repository', 'not owner/name');
  }
  return html.replaceAllMapped(_button, (match) {
    final asset = match.group(1)!;
    final name = match.group(2)!;
    final String href;
    final Map<String, String> words;
    if (asset == 'web') {
      if (webApp == null) return match.group(0)!;
      href = webApp;
      words = _open;
    } else {
      if (!assets.contains(asset)) return match.group(0)!;
      href =
          'https://github.com/$repository/releases/latest/download/'
          '${Uri.encodeComponent(asset)}';
      words = _download;
    }
    final label = words.entries
        .map(
          (e) => e.key == 'en'
              ? '<span class="en">${e.value}</span>'
              : '<span class="${e.key}" lang="${e.key}">${e.value}</span>',
        )
        .join();
    return '<a class="btn dl" href="$href">$name<small>$label</small></a>';
  });
}

void main(List<String> args) {
  String? option(String name) {
    final i = args.indexOf('--$name');
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final repository = option('repository');
  if (args.isEmpty || args.first.startsWith('--') || repository == null) {
    stderr.writeln(
      'usage: stamp_site.dart <index.html> --repository owner/name '
      '[--assets a,b] [--web-app path]',
    );
    exitCode = 64;
    return;
  }
  final file = File(args.first);
  final assets = (option('assets') ?? '')
      .split(',')
      .map((a) => a.trim())
      .where((a) => a.isNotEmpty)
      .toSet();
  final before = file.readAsStringSync();
  final after = stampSite(
    before,
    repository: repository,
    assets: assets,
    webApp: option('web-app'),
  );
  file.writeAsStringSync(after);
  final links = RegExp('<a class="btn dl"').allMatches(after).length;
  stdout.writeln('${file.path}: $links download links');
}
