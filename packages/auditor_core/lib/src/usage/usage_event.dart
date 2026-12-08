import 'package:meta/meta.dart';

/// What happened, in the terms every platform can report.
enum UsageEventType {
  /// An app came to the front.
  foreground,

  /// An app left the front.
  background,

  /// The screen went off.
  screenOff,

  /// The screen came on.
  screenOn,

  /// The device is shutting down.
  shutdown,

  /// The device has started.
  startup,
}

/// One raw entry of the system's usage log.
@immutable
class UsageEvent {
  UsageEvent({required this.type, required DateTime at, this.appId})
    : at = at.toUtc();

  final UsageEventType type;

  /// UTC instant of the event.
  final DateTime at;

  /// The app the event is about (a package name on Android). Null for events
  /// about the device as a whole.
  final String? appId;

  @override
  String toString() => 'UsageEvent(${type.name}, $appId, $at)';
}
