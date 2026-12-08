import 'dart:collection';

import 'package:clock/clock.dart';

enum LogLevel { info, warning }

class LogEntry {
  const LogEntry(this.at, this.level, this.topic, this.message);

  final DateTime at;
  final LogLevel level;
  final String topic;
  final String message;

  @override
  String toString() =>
      '${at.toUtc().toIso8601String()} ${level.name} [$topic] $message';
}

/// A short in-memory record of things someone could act on: a session that
/// stopped, a frame that failed, a file that was set aside.
///
/// It is bounded, so it cannot grow with the time the app runs. It holds no
/// screenshots, no app names and no passcodes: only what happened to the app
/// itself. That makes its text safe to copy into a bug report.
class AppLog {
  AppLog({this._clock = const Clock(), this.capacity = 200});

  final Clock _clock;
  final int capacity;
  final Queue<LogEntry> _entries = Queue<LogEntry>();

  List<LogEntry> get entries => List.unmodifiable(_entries);

  void info(String topic, String message) =>
      _add(LogLevel.info, topic, message);

  void warning(String topic, String message) =>
      _add(LogLevel.warning, topic, message);

  void _add(LogLevel level, String topic, String message) {
    _entries.addLast(LogEntry(_clock.now(), level, topic, message));
    while (_entries.length > capacity) {
      _entries.removeFirst();
    }
  }

  String dump() => _entries.join('\n');
}
