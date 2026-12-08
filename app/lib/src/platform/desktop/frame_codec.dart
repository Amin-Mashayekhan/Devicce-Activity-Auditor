import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// A screenshot made ready for storing.
class EncodedFrame {
  const EncodedFrame(this.bytes, this.width, this.height);

  final Uint8List bytes;
  final int width;
  final int height;
}

/// Thrown when the bytes a screenshot tool produced are not a picture.
class FrameCodecException implements Exception {
  const FrameCodecException(this.message);

  final String message;

  @override
  String toString() => 'FrameCodecException: $message';
}

/// Turns the PNG a screenshot tool wrote into the JPEG that is stored: made
/// smaller by [scalePercent] and compressed with [quality].
///
/// It is a top-level function of plain values so it can run in a background
/// isolate; decoding a full-screen PNG takes long enough to be felt on the
/// thread that draws the app.
EncodedFrame encodePngAsJpeg(Uint8List png, int quality, int scalePercent) {
  final source = img.decodePng(png);
  if (source == null) throw const FrameCodecException('not a PNG picture');
  int scale(int side) {
    final scaled = (side * scalePercent / 100).round();
    return scaled < 1 ? 1 : scaled;
  }

  final width = scale(source.width);
  final height = scale(source.height);
  final sized = width == source.width && height == source.height
      ? source
      : img.copyResize(
          source,
          width: width,
          height: height,
          interpolation: img.Interpolation.average,
        );
  return EncodedFrame(img.encodeJpg(sized, quality: quality), width, height);
}
