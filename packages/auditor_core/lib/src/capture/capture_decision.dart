/// What to do at one tick of a capture session.
enum CaptureVerdict {
  /// Take a frame now.
  capture,

  /// The interval since the last frame has not passed yet.
  notDue,

  /// The screen is off: a frame would be black and would only cost storage.
  screenOff,

  /// The device shows its lock screen: there is nothing of the session to
  /// record, and the lock screen can show notification text.
  deviceLocked,
}

/// Decides whether a frame should be taken at [now].
///
/// A [lastCaptureAt] in the future means the clock was set back since that
/// frame. The session then captures at once rather than waiting out a gap of
/// unknown length; a frame too many is harmless, a silent hole in the record
/// is not.
CaptureVerdict decideCapture({
  required DateTime now,
  required DateTime? lastCaptureAt,
  required Duration interval,
  required bool screenInteractive,
  bool deviceLocked = false,
}) {
  if (!screenInteractive) return CaptureVerdict.screenOff;
  if (deviceLocked) return CaptureVerdict.deviceLocked;
  if (lastCaptureAt == null) return CaptureVerdict.capture;
  if (lastCaptureAt.isAfter(now)) return CaptureVerdict.capture;
  final elapsed = now.difference(lastCaptureAt);
  return elapsed >= interval ? CaptureVerdict.capture : CaptureVerdict.notDue;
}
