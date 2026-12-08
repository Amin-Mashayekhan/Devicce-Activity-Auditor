import 'package:auditor_core/src/capture/capture_record.dart';
import 'package:meta/meta.dart';

/// Byte units used by the estimate and by the storage cap. Binary units, to
/// match what the system's storage screen shows.
abstract final class ByteUnits {
  static const int kib = 1024;
  static const int mib = 1024 * kib;
  static const int gib = 1024 * mib;
}

/// The starting guess for how many bytes one stored pixel costs at a given
/// encoder quality.
///
/// It is only a starting guess. The size of a screenshot depends far more on
/// what is on the screen (still text is small, video and games are large) than
/// on any setting, so as soon as real captures exist the estimate is scaled by
/// what they actually weigh (see [Calibration]). The line below was fitted to
/// the three profiles of the design document (about 220 KiB at quality 80 and
/// full size, 90 KiB at 65 and 60 %, 45 KiB at 50 and 50 %, on a 1080 x 2400
/// screen); it is within a factor of 1.3 of each.
abstract final class CompressionModel {
  static const double _base = 0.03;
  static const double _perQualityPoint = 0.0009;

  /// The screen assumed until a first capture tells the real size.
  static const int assumedSourcePixels = 1080 * 2400;

  static double bytesPerPixel(int quality) =>
      _base + _perQualityPoint * quality;
}

/// What real captures say about this device: how big its screen is and how
/// its content compresses compared with [CompressionModel].
@immutable
class Calibration {
  const Calibration({
    required this.sourcePixels,
    required this.ratio,
    required this.sampleCount,
  });

  /// Measures the most recent captures. Returns null when there are none.
  ///
  /// Only the newest [maxSamples] are used, so the estimate follows a change
  /// in how the device is used, and the work stays bounded however many
  /// captures are stored.
  static Calibration? fromRecords(
    Iterable<CaptureRecord> records, {
    int maxSamples = 50,
  }) {
    final newest = records.toList()
      ..sort((a, b) => b.takenAt.compareTo(a.takenAt));
    if (newest.isEmpty) return null;
    final samples = newest.take(maxSamples).toList();

    var ratioSum = 0.0;
    for (final sample in samples) {
      final measured = sample.byteSize / sample.pixels;
      ratioSum += measured / CompressionModel.bytesPerPixel(sample.quality);
    }

    final latest = samples.first;
    final linear = latest.scalePercent / 100;
    return Calibration(
      sourcePixels: (latest.pixels / (linear * linear)).round(),
      ratio: ratioSum / samples.length,
      sampleCount: samples.length,
    );
  }

  /// Pixels of the screen at 100 % scale.
  final int sourcePixels;

  /// Measured bytes per pixel divided by what [CompressionModel] predicts.
  final double ratio;

  final int sampleCount;
}

/// Predicted size of one capture with the given settings.
int estimateBytesPerCapture({
  required int quality,
  required int scalePercent,
  Calibration? calibration,
}) {
  final sourcePixels =
      calibration?.sourcePixels ?? CompressionModel.assumedSourcePixels;
  final linear = scalePercent / 100;
  final pixels = sourcePixels * linear * linear;
  final bytes =
      pixels *
      CompressionModel.bytesPerPixel(quality) *
      (calibration?.ratio ?? 1);
  return bytes.round();
}

@immutable
class StorageEstimate {
  const StorageEstimate({
    required this.capturesPerDay,
    required this.bytesPerDay,
    required this.steadyStateBytes,
    required this.capBytes,
  });

  final double capturesPerDay;
  final int bytesPerDay;

  /// Bytes in use once the retention window is full, before the cap.
  final int steadyStateBytes;

  /// The storage cap the estimate was made against, or null.
  final int? capBytes;

  int get bytesPerWeek => bytesPerDay * 7;

  /// True when the retention window would need more room than the cap gives.
  /// Captures are then deleted for size before they reach their full age.
  bool get exceedsCap => capBytes != null && steadyStateBytes > capBytes!;

  /// Bytes actually in use in the long run: the lesser of the two bounds.
  int get expectedBytes => exceedsCap ? capBytes! : steadyStateBytes;

  /// How many days of captures fit under the cap, when it is the cap that
  /// binds. Null when the full retention window fits.
  double? get daysThatFitUnderCap =>
      exceedsCap && bytesPerDay > 0 ? capBytes! / bytesPerDay : null;
}

/// How much storage a choice of settings uses.
///
/// `capturesPerDay = activeHoursPerDay * 3600 / intervalSeconds`, because a
/// frame is only taken while the screen is on. [activeHoursPerDay] is the
/// user's own assumption about their screen time and is shown next to the
/// result.
StorageEstimate estimateStorage({
  required int intervalSeconds,
  required int bytesPerCapture,
  required double activeHoursPerDay,
  required int retentionDays,
  int? capBytes,
}) {
  final capturesPerDay = activeHoursPerDay * 3600 / intervalSeconds;
  final bytesPerDay = (capturesPerDay * bytesPerCapture).round();
  return StorageEstimate(
    capturesPerDay: capturesPerDay,
    bytesPerDay: bytesPerDay,
    steadyStateBytes: bytesPerDay * retentionDays,
    capBytes: capBytes,
  );
}
