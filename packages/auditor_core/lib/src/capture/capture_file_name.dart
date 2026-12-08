import 'package:auditor_core/src/capture/capture_record.dart';

/// The stored name of a capture:
/// `cap1_<utcMillis>_<w>x<h>_q<quality>_s<scale>_b<bytes>.<ext>`.
///
/// The name is the whole record. A store lists its captures by reading names
/// only: it opens no file, asks for no file size and keeps no index that could
/// fall out of step. The byte count can sit in the name because a capture is
/// written once, in one atomic step, and never changed afterwards.
///
/// The `1` is the version of this naming scheme. The Android service (Kotlin)
/// writes names in the same shape; the shared cases in
/// `seed/golden/capture_names.json` keep the two sides in step.
///
/// A name that does not match exactly is not a capture: the temporary file of
/// an unfinished write, and anything a later version might add, is skipped by
/// [tryParse] instead of being guessed at.
abstract final class CaptureFileName {
  static const String prefix = 'cap1_';

  static final RegExp _pattern = RegExp(
    r'^cap1_(\d{1,15})_(\d{1,5})x(\d{1,5})_q(\d{1,3})_s(\d{1,3})_b(\d{1,12})\.([a-z0-9]{1,5})$',
  );

  static String format(CaptureRecord record) =>
      '$prefix${record.takenAt.millisecondsSinceEpoch}'
      '_${record.width}x${record.height}'
      '_q${record.quality}'
      '_s${record.scalePercent}'
      '_b${record.byteSize}'
      '.${record.format.extension}';

  /// The record a stored name describes, or null when [name] is not a capture.
  static CaptureRecord? tryParse(String name) {
    final match = _pattern.firstMatch(name);
    if (match == null) return null;
    final format = ImageFormat.fromExtension(match.group(7)!);
    if (format == null) return null;
    final width = int.parse(match.group(2)!);
    final height = int.parse(match.group(3)!);
    final quality = int.parse(match.group(4)!);
    final scale = int.parse(match.group(5)!);
    if (width == 0 || height == 0) return null;
    if (quality < 1 || quality > 100 || scale < 1 || scale > 100) return null;
    return CaptureRecord(
      takenAt: DateTime.fromMillisecondsSinceEpoch(
        int.parse(match.group(1)!),
        isUtc: true,
      ),
      width: width,
      height: height,
      quality: quality,
      scalePercent: scale,
      format: format,
      byteSize: int.parse(match.group(6)!),
    );
  }
}
