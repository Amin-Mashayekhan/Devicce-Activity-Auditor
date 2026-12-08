import 'dart:typed_data';

import 'package:device_auditor/src/platform/desktop/frame_codec.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// A PNG of [width] x [height] with a left half and a right half of
/// different colours, so that a picture that came out blank is noticed.
Uint8List _png(int width, int height) {
  final picture = img.Image(width: width, height: height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      if (x < width ~/ 2) {
        picture.setPixelRgb(x, y, 200, 30, 30);
      } else {
        picture.setPixelRgb(x, y, 30, 30, 200);
      }
    }
  }
  return img.encodePng(picture);
}

void main() {
  test('the result is a JPEG of the scaled size', () {
    final frame = encodePngAsJpeg(_png(400, 200), 70, 50);
    expect(frame.width, 200);
    expect(frame.height, 100);
    // JPEG files start with FF D8.
    expect(frame.bytes.sublist(0, 2), [0xFF, 0xD8]);
    final decoded = img.decodeJpg(frame.bytes)!;
    expect(decoded.width, 200);
    expect(decoded.height, 100);
  });

  test('the picture is kept, not blanked', () {
    final frame = encodePngAsJpeg(_png(400, 200), 90, 50);
    final decoded = img.decodeJpg(frame.bytes)!;
    final left = decoded.getPixel(20, 50);
    final right = decoded.getPixel(180, 50);
    expect(left.r, greaterThan(150));
    expect(left.b, lessThan(90));
    expect(right.b, greaterThan(150));
    expect(right.r, lessThan(90));
  });

  test('at 100 percent the size is unchanged', () {
    final frame = encodePngAsJpeg(_png(321, 123), 70, 100);
    expect(frame.width, 321);
    expect(frame.height, 123);
  });

  test('a side never becomes zero', () {
    final frame = encodePngAsJpeg(_png(3, 1), 70, 10);
    expect(frame.width, 1);
    expect(frame.height, 1);
  });

  test('sizes round to the nearest pixel, like the name rule', () {
    // 333 * 0.5 = 166.5 -> 167; 111 * 0.5 = 55.5 -> 56.
    final frame = encodePngAsJpeg(_png(333, 111), 70, 50);
    expect(frame.width, 167);
    expect(frame.height, 56);
  });

  test('a lower quality gives a smaller file', () {
    final png = _png(400, 300);
    final high = encodePngAsJpeg(png, 95, 100).bytes.length;
    final low = encodePngAsJpeg(png, 30, 100).bytes.length;
    expect(low, lessThan(high));
  });

  test('bytes that are not a PNG are refused', () {
    expect(
      () => encodePngAsJpeg(Uint8List.fromList([1, 2, 3, 4]), 70, 50),
      throwsA(isA<FrameCodecException>()),
    );
  });
}
