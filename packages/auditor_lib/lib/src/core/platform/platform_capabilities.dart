import 'package:meta/meta.dart';

/// How this platform captures the screen. The screens explain capture in the
/// words that fit the kind, and hide capture where there is none.
enum CaptureKind {
  none,

  /// Android: the system's screen projection, run by a foreground service.
  /// The system shows its own sign in the status bar and a notification, and
  /// the session goes on while this app is closed.
  systemProjection,

  /// Browser: the user picks a screen, window or tab to share. The browser
  /// shows its own sharing sign. It lasts while this tab is open.
  browserShare,

  /// Desktop: the app takes a screenshot of the main screen while its window
  /// is open. The window title shows that it is capturing.
  desktopGrab,
}

/// What exists on the platform the app runs on. Screens ask this, never
/// "which operating system is this", and hide what does not exist.
@immutable
class PlatformCapabilities {
  const PlatformCapabilities({
    required this.captureKind,
    required this.usageTimeline,
    required this.biometric,
    required this.deletesWhileClosed,
    this.patternUnlock = false,
    this.coverWhenInactive = false,
  });

  /// Android.
  static const PlatformCapabilities android = PlatformCapabilities(
    captureKind: CaptureKind.systemProjection,
    usageTimeline: true,
    biometric: true,
    deletesWhileClosed: true,
    patternUnlock: true,
    coverWhenInactive: true,
  );

  /// A browser tab.
  static const PlatformCapabilities browser = PlatformCapabilities(
    captureKind: CaptureKind.browserShare,
    usageTimeline: false,
    biometric: false,
    deletesWhileClosed: false,
  );

  /// Linux, macOS and Windows.
  static const PlatformCapabilities desktop = PlatformCapabilities(
    captureKind: CaptureKind.desktopGrab,
    usageTimeline: false,
    biometric: false,
    deletesWhileClosed: false,
  );

  final CaptureKind captureKind;

  /// Whether the system keeps a log of which app was in front.
  final bool usageTimeline;

  /// Whether a fingerprint can open the app. Only where captures are
  /// encrypted with a key the system keeps: elsewhere the key comes from the
  /// PIN, and a fingerprint cannot produce it.
  final bool biometric;

  /// Whether expired captures are deleted while the app is not running.
  final bool deletesWhileClosed;

  /// Whether a drawn pattern may be added as a second way in. Only where the
  /// passcode does not make the key that encrypts the captures: elsewhere a
  /// pattern, with far fewer possibilities than a long PIN, would be the
  /// weak point for anyone guessing on a copy of the files. A pattern made
  /// before this rule can still be used and removed.
  final bool patternUnlock;

  /// Whether the app covers its content while it is not in front, because
  /// the system shows a picture of it in the recent-apps list.
  final bool coverWhenInactive;

  bool get canCapture => captureKind != CaptureKind.none;
}
