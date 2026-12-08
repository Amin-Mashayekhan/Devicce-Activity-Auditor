// Draws the Ayna logo and writes every icon the platforms need, plus the
// vector files in `brand/`. The logo exists only as the geometry below, so
// every size on every platform comes from one source.
//
//   cd app && dart run tool/make_brand_assets.dart
//
// Run it again after changing the geometry or the colours; it overwrites the
// generated files and nothing else.

import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

/// Brand colours. Kept in step with `docs/brand/brand-guide.md` and the
/// app's theme seed (`AppTheme`).
const int teal = 0xFF1F6F6B;
const int paper = 0xFFF7F3EA;
const int coral = 0xFFFF7A59;
const int white = 0xFFFFFFFF;

// ---------------------------------------------------------------- geometry
// Everything is in a 1024 x 1024 design space.

/// The rounded square of the full icon.
const double tileInset = 0;
const double tileRadius = 228;

/// The mirror: a ring.
const double ringX = 476;
const double ringY = 548;
const double ringOuter = 290;
const double ringThickness = 62;

/// The glare on the glass: two short strokes, parallel, upper left.
const List<(double, double, double, double)> glare = [
  (345, 551, 479, 417),
  (319, 455, 383, 391),
];
const double glareRadius = 20;

/// The record light: what makes the mirror a visible recorder. It sits
/// outside the ring, so the two never touch.
const double dotX = 760;
const double dotY = 264;
const double dotRadius = 72;

/// The centre and size of the mark alone (ring, glare and dot), for placing
/// it on canvases of other shapes.
const double markCentreX = 509;
const double markCentreY = 515;
const double markSize = 650;

// ---------------------------------------------------------------- drawing

/// A shape as a signed distance in design units: negative inside.
typedef Shape = double Function(double x, double y);

double _circle(double x, double y, double cx, double cy, double r) =>
    math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)) - r;

double _ring(double x, double y) {
  const mid = ringOuter - ringThickness / 2;
  return _circle(x, y, ringX, ringY, mid).abs() - ringThickness / 2;
}

double _segment(
  double x,
  double y,
  (double, double, double, double) s,
  double r,
) {
  final (ax, ay, bx, by) = s;
  final dx = bx - ax;
  final dy = by - ay;
  final t = (((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)).clamp(
    0.0,
    1.0,
  );
  final px = ax + t * dx - x;
  final py = ay + t * dy - y;
  return math.sqrt(px * px + py * py) - r;
}

double _glare(double x, double y) =>
    glare.map((s) => _segment(x, y, s, glareRadius)).reduce(math.min);

double _dot(double x, double y) => _circle(x, y, dotX, dotY, dotRadius);

double _roundedSquare(double x, double y, double inset, double radius) {
  final half = (1024 - 2 * inset) / 2;
  final qx = (x - 512).abs() - (half - radius);
  final qy = (y - 512).abs() - (half - radius);
  final outside = math.sqrt(
    math.pow(math.max(qx, 0), 2) + math.pow(math.max(qy, 0), 2),
  );
  return outside + math.min(math.max(qx, qy), 0) - radius;
}

/// One layer: a shape and its colour.
class Layer {
  const Layer(this.shape, this.argb);
  final Shape shape;
  final int argb;
}

/// How a canvas maps onto the design space.
class Placement {
  const Placement(this.scale, this.offsetX, this.offsetY);

  /// The whole 1024 design space fills the canvas.
  factory Placement.full(int size) => Placement(size / 1024, 0, 0);

  /// The mark alone, [fraction] of the canvas wide, centred.
  factory Placement.mark(int size, double fraction) {
    final scale = size * fraction / markSize;
    return Placement(
      scale,
      size / 2 - markCentreX * scale,
      size / 2 - markCentreY * scale,
    );
  }

  final double scale;
  final double offsetX;
  final double offsetY;
}

/// Paints [layers] in order, each anti-aliased over about one pixel.
img.Image render(int size, Placement at, List<Layer> layers) {
  final out = img.Image(width: size, height: size, numChannels: 4);
  final pixel = 1 / at.scale;
  for (var py = 0; py < size; py++) {
    for (var px = 0; px < size; px++) {
      final x = (px + 0.5 - at.offsetX) / at.scale;
      final y = (py + 0.5 - at.offsetY) / at.scale;
      var r = 0.0;
      var g = 0.0;
      var b = 0.0;
      var a = 0.0;
      for (final layer in layers) {
        final coverage = (0.5 - layer.shape(x, y) / pixel).clamp(0.0, 1.0);
        if (coverage == 0) continue;
        final la = coverage * ((layer.argb >> 24) & 0xFF) / 255;
        final lr = ((layer.argb >> 16) & 0xFF) / 255;
        final lg = ((layer.argb >> 8) & 0xFF) / 255;
        final lb = (layer.argb & 0xFF) / 255;
        // "Over", with premultiplied colour.
        r = lr * la + r * (1 - la);
        g = lg * la + g * (1 - la);
        b = lb * la + b * (1 - la);
        a = la + a * (1 - la);
      }
      if (a == 0) continue;
      out.setPixelRgba(
        px,
        py,
        (r / a * 255).round(),
        (g / a * 255).round(),
        (b / a * 255).round(),
        (a * 255).round(),
      );
    }
  }
  return out;
}

List<Layer> _mark({int ring = paper, int dot = coral}) => [
  Layer(_ring, ring),
  Layer(_glare, ring),
  Layer(_dot, dot),
];

/// The full icon: the mark on the teal rounded square.
img.Image fullIcon(int size, {double inset = tileInset}) => render(
  size,
  Placement.full(size),
  [Layer((x, y) => _roundedSquare(x, y, inset, tileRadius), teal), ..._mark()],
);

/// The mark on a full teal square, for shapes the system cuts itself.
img.Image fullBleed(int size, double markFraction) {
  final at = Placement.mark(size, markFraction);
  final edge = 1024 / at.scale;
  return render(size, at, [Layer((x, y) => -edge, teal), ..._mark()]);
}

/// The mark alone on transparent ground.
img.Image markOnly(int size, double fraction, {bool monochrome = false}) =>
    render(
      size,
      Placement.mark(size, fraction),
      monochrome ? _mark(ring: white, dot: white) : _mark(),
    );

// ---------------------------------------------------------------- vectors

String _hex(int argb) =>
    '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

String _markSvgBody({String ring = '', String dot = ''}) {
  final ringColour = ring.isEmpty ? _hex(paper) : ring;
  final dotColour = dot.isEmpty ? _hex(coral) : dot;
  const mid = ringOuter - ringThickness / 2;
  final strokes = glare
      .map(
        (s) =>
            '<line x1="${s.$1}" y1="${s.$2}" x2="${s.$3}" y2="${s.$4}" '
            'stroke="$ringColour" stroke-width="${glareRadius * 2}" '
            'stroke-linecap="round"/>',
      )
      .join('\n  ');
  return '''
  <circle cx="$ringX" cy="$ringY" r="$mid" fill="none" stroke="$ringColour" stroke-width="$ringThickness"/>
  $strokes
  <circle cx="$dotX" cy="$dotY" r="$dotRadius" fill="$dotColour"/>''';
}

String iconSvg() =>
    '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" role="img" aria-label="Ayna">
  <rect width="1024" height="1024" rx="$tileRadius" fill="${_hex(teal)}"/>
${_markSvgBody()}
</svg>
''';

String markSvg({String ring = '', String dot = ''}) {
  const half = markSize / 2 + 8;
  const x = markCentreX - half;
  const y = markCentreY - half;
  return '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="$x $y ${half * 2} ${half * 2}" role="img" aria-label="Ayna">
${_markSvgBody(ring: ring, dot: dot)}
</svg>
''';
}

/// The Android status-bar icon: the same mark as one white silhouette.
String statusBarVector() {
  // 24 x 24 dp, from the design space, keeping the mark's proportions.
  const s = 22 / markSize;
  double sx(double v) => 12 + (v - markCentreX) * s;
  double sy(double v) => 12 + (v - markCentreY) * s;
  String f(double v) => v.toStringAsFixed(2);
  const outer = ringOuter * s;
  const inner = (ringOuter - ringThickness) * s;
  String circlePath(double cx, double cy, double r) =>
      'M${f(cx - r)},${f(cy)}'
      ' a${f(r)},${f(r)} 0,1 0,${f(2 * r)},0'
      ' a${f(r)},${f(r)} 0,1 0,${f(-2 * r)},0z';
  final ring =
      circlePath(sx(ringX), sy(ringY), outer) +
      circlePath(sx(ringX), sy(ringY), inner);
  final dot = circlePath(sx(dotX), sy(dotY), dotRadius * s);
  final lines = glare
      .map((g) {
        return '<path android:strokeColor="#FFFFFFFF" '
            'android:strokeWidth="${f(glareRadius * 2 * s)}" '
            'android:strokeLineCap="round" '
            'android:pathData="M${f(sx(g.$1))},${f(sy(g.$2))}'
            'L${f(sx(g.$3))},${f(sy(g.$4))}"/>';
      })
      .join('\n    ');
  return '''
<?xml version="1.0" encoding="utf-8"?>
<!-- Generated by app/tool/make_brand_assets.dart. The Ayna mark as the
     status-bar icon of the capture notification: one white silhouette. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path android:fillColor="#FFFFFFFF" android:fillType="evenOdd"
        android:pathData="$ring"/>
    <path android:fillColor="#FFFFFFFF" android:pathData="$dot"/>
    $lines
</vector>
''';
}

// ---------------------------------------------------------------- output

void _png(String path, img.Image image) {
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(img.encodePng(image));
  stdout.writeln('wrote $path');
}

void _text(String path, String text) {
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(text);
  stdout.writeln('wrote $path');
}

void main() {
  final app = Directory.current.path;
  if (!File(p.join(app, 'pubspec.yaml')).existsSync() ||
      !Directory(p.join(app, 'android')).existsSync()) {
    stderr.writeln('Run this from the app folder.');
    exitCode = 64;
    return;
  }
  final brand = p.join(app, '..', 'brand');

  // Brand files.
  _text(p.join(brand, 'ayna-icon.svg'), iconSvg());
  _text(p.join(brand, 'ayna-mark.svg'), markSvg());
  _text(
    p.join(brand, 'ayna-mark-mono-dark.svg'),
    markSvg(ring: '#0E2F2D', dot: '#0E2F2D'),
  );
  _text(
    p.join(brand, 'ayna-mark-mono-light.svg'),
    markSvg(ring: '#FFFFFF', dot: '#FFFFFF'),
  );
  _png(p.join(brand, 'ayna-icon-1024.png'), fullIcon(1024));
  _png(p.join(brand, 'ayna-mark-1024.png'), markOnly(1024, 0.9));
  // Google Play asks for a 512 x 512 icon without its own rounding.
  _png(p.join(brand, 'store', 'play-icon-512.png'), fullBleed(512, 0.62));

  // Android. minSdk 29, so the adaptive icon is what launchers show; the
  // plain icons remain for anything that asks for them.
  final res = p.join(app, 'android', 'app', 'src', 'main', 'res');
  const densities = {
    'mdpi': 1.0,
    'hdpi': 1.5,
    'xhdpi': 2.0,
    'xxhdpi': 3.0,
    'xxxhdpi': 4.0,
  };
  densities.forEach((name, factor) {
    final dir = p.join(res, 'mipmap-$name');
    _png(p.join(dir, 'ic_launcher.png'), fullIcon((48 * factor).round()));
    // 108 dp layers; the mark keeps inside the 66 dp safe circle.
    final layer = (108 * factor).round();
    _png(p.join(dir, 'ic_launcher_foreground.png'), markOnly(layer, 0.54));
    _png(
      p.join(dir, 'ic_launcher_monochrome.png'),
      markOnly(layer, 0.54, monochrome: true),
    );
  });
  _text(p.join(res, 'mipmap-anydpi-v26', 'ic_launcher.xml'), '''
<?xml version="1.0" encoding="utf-8"?>
<!-- Generated by app/tool/make_brand_assets.dart. -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
''');
  _text(p.join(res, 'values', 'ic_launcher_background.xml'), '''
<?xml version="1.0" encoding="utf-8"?>
<!-- Generated by app/tool/make_brand_assets.dart. -->
<resources>
    <color name="ic_launcher_background">${_hex(teal)}</color>
</resources>
''');
  _text(p.join(res, 'drawable', 'ic_stat_capture.xml'), statusBarVector());

  // Web.
  final web = p.join(app, 'web');
  _png(p.join(web, 'favicon.png'), fullIcon(64));
  _png(p.join(web, 'icons', 'Icon-192.png'), fullIcon(192));
  _png(p.join(web, 'icons', 'Icon-512.png'), fullIcon(512));
  // Maskable: the system may cut to a circle, so the mark stays in the
  // central 80 %.
  _png(p.join(web, 'icons', 'Icon-maskable-192.png'), fullBleed(192, 0.5));
  _png(p.join(web, 'icons', 'Icon-maskable-512.png'), fullBleed(512, 0.5));

  // macOS: the icon body sits inside a margin, as the system's icons do.
  final mac = p.join(
    app,
    'macos',
    'Runner',
    'Assets.xcassets',
    'AppIcon.appiconset',
  );
  for (final size in [16, 32, 64, 128, 256, 512, 1024]) {
    _png(p.join(mac, 'app_icon_$size.png'), fullIcon(size, inset: 100));
  }

  // Windows.
  final ico = img.IcoEncoder().encodeImages([
    for (final size in [16, 24, 32, 48, 64, 128, 256]) fullIcon(size),
  ]);
  final icoPath = p.join(app, 'windows', 'runner', 'resources', 'app_icon.ico');
  File(icoPath).writeAsBytesSync(ico);
  stdout.writeln('wrote $icoPath');

  // Linux: the runner loads this file as the window icon.
  _png(
    p.join(app, 'linux', 'runner', 'resources', 'app_icon.png'),
    fullIcon(256),
  );
}
