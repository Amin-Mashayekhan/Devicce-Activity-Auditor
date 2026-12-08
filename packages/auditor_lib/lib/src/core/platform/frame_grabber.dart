import 'dart:typed_data';

import 'package:auditor_core/auditor_core.dart';

/// One encoded screenshot, before it is stored.
class GrabbedFrame {
  const GrabbedFrame({
    required this.bytes,
    required this.width,
    required this.height,
    required this.format,
  });

  final Uint8List bytes;
  final int width;
  final int height;
  final ImageFormat format;
}

enum FrameGrabProblem {
  /// The user refused consent.
  denied,

  /// No way to capture the screen exists here (no tool installed, or the
  /// browser lacks the feature).
  unsupported,

  /// A single frame failed. The next one may work.
  failed,
}

class FrameGrabException implements Exception {
  const FrameGrabException(this.problem, [this.detail]);

  final FrameGrabProblem problem;
  final String? detail;

  @override
  String toString() => 'FrameGrabException(${problem.name}, $detail)';
}

/// The part of screen capture that differs per platform, for the platforms
/// where the app itself runs the session (desktop and browser): get consent,
/// produce an encoded frame, let go.
///
/// The session logic (timing, storing, stopping) lives in one place,
/// `LocalCaptureService`, and is tested against a fake of this interface.
abstract interface class FrameGrabber {
  /// Gets ready to grab, asking for consent where the platform has a consent
  /// step. Throws [FrameGrabException].
  Future<void> open();

  /// Takes one frame, scaled and encoded as [config] says.
  /// Throws [FrameGrabException].
  Future<GrabbedFrame> grab(CaptureConfig config);

  /// Releases whatever [open] took. Safe to call twice.
  Future<void> close();

  /// Fires when the source went away by itself, for example when the user
  /// pressed the browser's "Stop sharing" button.
  Stream<void> get ended;
}
