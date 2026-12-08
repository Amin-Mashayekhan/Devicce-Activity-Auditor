import 'package:auditor_core/src/capture/capture_file_name.dart';
import 'package:meta/meta.dart';

/// How the pixels of a capture are encoded. Each platform writes the format
/// its own encoder does best, so the format is a fact of each capture and not
/// a global setting.
enum ImageFormat {
  webp('webp'),
  jpeg('jpg'),
  png('png');

  ImageFormat(this.extension);

  /// File extension, without the dot.
  final String extension;

  static ImageFormat? fromExtension(String extension) {
    for (final format in values) {
      if (format.extension == extension) return format;
    }
    return null;
  }
}

/// One stored screenshot, described without its pixels.
///
/// Everything here is carried by the capture's stored name (see
/// [CaptureFileName]), so a store can list its captures without opening or
/// decrypting any of them, and there is no second index to keep in step with
/// the files.
@immutable
class CaptureRecord {
  CaptureRecord({
    required DateTime takenAt,
    required this.width,
    required this.height,
    required this.quality,
    required this.scalePercent,
    required this.format,
    required this.byteSize,
  }) : takenAt = takenAt.toUtc();

  /// The instant the frame was taken, always UTC. Retention is decided on this
  /// value, never on the file's modification time, so copying or touching a
  /// file cannot change how long it lives.
  final DateTime takenAt;

  /// Stored size in pixels (after scaling).
  final int width;
  final int height;

  /// Encoder quality the frame was written with (1-100).
  final int quality;

  /// Linear scale applied to the screen before encoding (25-100).
  final int scalePercent;

  final ImageFormat format;

  /// Size on disk in bytes, including the encryption envelope.
  final int byteSize;

  /// The stored name, which is also the identifier of the capture.
  String get id => CaptureFileName.format(this);

  int get pixels => width * height;

  @override
  bool operator ==(Object other) =>
      other is CaptureRecord &&
      other.takenAt == takenAt &&
      other.width == width &&
      other.height == height &&
      other.quality == quality &&
      other.scalePercent == scalePercent &&
      other.format == format &&
      other.byteSize == byteSize;

  @override
  int get hashCode => Object.hash(
    takenAt,
    width,
    height,
    quality,
    scalePercent,
    format,
    byteSize,
  );

  @override
  String toString() => 'CaptureRecord($id, $byteSize B)';
}
