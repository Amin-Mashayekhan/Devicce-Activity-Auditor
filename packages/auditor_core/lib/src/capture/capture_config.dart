import 'package:meta/meta.dart';

/// Bounds and defaults of the capture settings, in one place.
///
/// The lower interval bound exists because a shorter interval fills storage
/// at more than half a gigabyte a day on a phone and costs battery for no
/// extra audit value. The defaults are the "balanced" profile the owner chose
/// in the design phase (30 s, quality 65, 60 % scale).
abstract final class CaptureLimits {
  static const int minIntervalSeconds = 5;
  static const int maxIntervalSeconds = 3600;
  static const int defaultIntervalSeconds = 30;

  /// The intervals offered as one-tap choices; any value within the bounds can
  /// still be entered.
  static const List<int> intervalPresets = [5, 10, 30, 60, 300];

  static const int minQuality = 10;
  static const int maxQuality = 95;
  static const int defaultQuality = 65;

  static const int minScalePercent = 25;
  static const int maxScalePercent = 100;
  static const int defaultScalePercent = 60;
}

/// What a capture session needs to know to take one frame after another.
@immutable
class CaptureConfig {
  const CaptureConfig({
    this.intervalSeconds = CaptureLimits.defaultIntervalSeconds,
    this.quality = CaptureLimits.defaultQuality,
    this.scalePercent = CaptureLimits.defaultScalePercent,
  });

  /// Builds a config from untrusted numbers, pulling each into its bounds.
  factory CaptureConfig.clamped({
    required int intervalSeconds,
    required int quality,
    required int scalePercent,
  }) => CaptureConfig(
    intervalSeconds: intervalSeconds.clamp(
      CaptureLimits.minIntervalSeconds,
      CaptureLimits.maxIntervalSeconds,
    ),
    quality: quality.clamp(CaptureLimits.minQuality, CaptureLimits.maxQuality),
    scalePercent: scalePercent.clamp(
      CaptureLimits.minScalePercent,
      CaptureLimits.maxScalePercent,
    ),
  );

  final int intervalSeconds;
  final int quality;
  final int scalePercent;

  Duration get interval => Duration(seconds: intervalSeconds);

  /// The stored size of a screen of [sourceWidth] x [sourceHeight] pixels.
  /// Never smaller than one pixel a side.
  ({int width, int height}) scaledSize(int sourceWidth, int sourceHeight) {
    int scale(int side) {
      final scaled = (side * scalePercent / 100).round();
      return scaled < 1 ? 1 : scaled;
    }

    return (width: scale(sourceWidth), height: scale(sourceHeight));
  }

  @override
  bool operator ==(Object other) =>
      other is CaptureConfig &&
      other.intervalSeconds == intervalSeconds &&
      other.quality == quality &&
      other.scalePercent == scalePercent;

  @override
  int get hashCode => Object.hash(intervalSeconds, quality, scalePercent);

  @override
  String toString() =>
      'CaptureConfig(every ${intervalSeconds}s, q$quality, $scalePercent%)';
}
