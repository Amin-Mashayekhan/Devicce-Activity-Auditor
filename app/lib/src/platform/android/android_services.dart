import 'dart:async';
import 'dart:io';

import 'package:auditor_lib/auditor_lib.dart';
import 'package:auditor_lib/io.dart';
import 'package:flutter/services.dart';

/// The two channels to the native side of the Android app.
///
/// Each class below turns one of the app's interfaces into calls on these
/// channels and turns the answers back into the app's own types. No rule
/// lives here: what to capture and what to delete is decided by the pure
/// core on the Dart side and by its tested twin on the Kotlin side.
class AndroidBridge {
  AndroidBridge({
    this._methods = const MethodChannel('device_auditor/native'),
    this._events = const EventChannel('device_auditor/events'),
  });

  final MethodChannel _methods;
  final EventChannel _events;
  Stream<Map<Object?, Object?>>? _stream;

  Future<T?> call<T>(String method, [Object? arguments]) =>
      _methods.invokeMethod<T>(method, arguments);

  Future<Map<Object?, Object?>?> callForMap(
    String method, [
    Object? arguments,
  ]) => _methods.invokeMapMethod<Object?, Object?>(method, arguments);

  /// Everything the native side reports: status changes of the capture
  /// session and changes of the stored captures. One subscription to the
  /// platform, shared by all listeners.
  Stream<Map<Object?, Object?>> get events => _stream ??= _events
      .receiveBroadcastStream()
      .where((event) => event is Map)
      .cast<Map<Object?, Object?>>()
      .asBroadcastStream();
}

DateTime? _instant(Object? millis) => millis is int
    ? DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true)
    : null;

/// Reads the status the native side sends. Anything it does not understand
/// reads as "not running", never as "running".
CaptureStatus captureStatusFromNative(Map<Object?, Object?>? map) {
  if (map == null) return CaptureStatus.idle;
  final phase = switch (map['phase']) {
    'running' => CapturePhase.running,
    'starting' => CapturePhase.starting,
    _ => CapturePhase.idle,
  };
  final reason = switch (map['stopReason']) {
    'user' => CaptureStopReason.user,
    'system' => CaptureStopReason.system,
    'storageFull' => CaptureStopReason.storageFull,
    'error' => CaptureStopReason.error,
    _ => null,
  };
  final stopAt = _instant(map['stopAtMs']);
  final count = map['capturedCount'];
  final detail = map['stopDetail'];
  return CaptureStatus(
    phase: phase,
    startedAt: _instant(map['startedAtMs']),
    capturedCount: count is int ? count : 0,
    lastCaptureAt: _instant(map['lastCaptureAtMs']),
    lastStop: reason == null || stopAt == null
        ? null
        : CaptureStop(
            reason: reason,
            at: stopAt,
            detail: detail is String ? detail : null,
          ),
  );
}

Map<String, Object?> _configMap(CaptureConfig config) => {
  'intervalSeconds': config.intervalSeconds,
  'quality': config.quality,
  'scalePercent': config.scalePercent,
};

/// The capture session on Android: a foreground service on the native side.
/// This class asks it to start and stop and repeats what it reports.
class AndroidCaptureService implements ScreenCaptureService {
  AndroidCaptureService(this._bridge, {this._log});

  final AndroidBridge _bridge;
  final AppLog? _log;
  final StreamController<CaptureStatus> _changes =
      StreamController<CaptureStatus>.broadcast();
  CaptureStatus _status = CaptureStatus.idle;

  /// Reads the current status and starts listening. Called once at start-up,
  /// before the first frame, so the home screen opens with the truth.
  Future<void> connect() async {
    _bridge.events.listen((event) {
      if (event['type'] == 'status') _set(captureStatusFromNative(event));
    });
    try {
      _set(captureStatusFromNative(await _bridge.callForMap('captureStatus')));
    } on PlatformException catch (e) {
      _log?.warning('capture', 'status not read: ${e.code}');
    }
  }

  void _set(CaptureStatus status) {
    final previous = _status;
    _status = status;
    _changes.add(status);
    final stop = status.lastStop;
    if (stop != null && stop != previous.lastStop) {
      _log?.info(
        'capture',
        'session ended: ${stop.reason.name} ${stop.detail ?? ''}',
      );
    }
  }

  @override
  CaptureStatus get status => _status;

  @override
  Stream<CaptureStatus> get statusChanges => _changes.stream;

  @override
  Future<CaptureStartOutcome> start(CaptureConfig config) async {
    try {
      final answer = await _bridge.call<String>(
        'captureStart',
        _configMap(config),
      );
      return switch (answer) {
        'started' => CaptureStartOutcome.started,
        'consentDenied' => CaptureStartOutcome.consentDenied,
        _ => CaptureStartOutcome.failed,
      };
    } on PlatformException catch (e) {
      _log?.warning('capture', 'start failed: ${e.code} ${e.message}');
      return CaptureStartOutcome.failed;
    }
  }

  @override
  Future<void> updateConfig(CaptureConfig config) =>
      _bridge.call<void>('captureUpdate', _configMap(config));

  @override
  Future<void> stop() => _bridge.call<void>('captureStop');

  @override
  Future<void> acknowledgeStop() => _bridge.call<void>('captureAcknowledge');
}

/// Opens captures with the key that lives on the native side.
///
/// On Android the capture service seals each frame itself, with a key
/// protected by the Android Keystore, so that it can go on storing while the
/// app's lock screen is up. Dart never seals a capture here and never sees
/// the key; it hands sealed bytes over and gets the picture back.
class KeystoreVaultCipher implements VaultCipher {
  KeystoreVaultCipher(this._bridge);

  final AndroidBridge _bridge;

  @override
  Future<Uint8List> seal(Uint8List plain) =>
      throw UnsupportedError('captures are sealed by the capture service');

  @override
  Future<Uint8List> open(Uint8List sealed) async {
    try {
      final plain = await _bridge.call<Uint8List>('vaultOpen', sealed);
      if (plain == null) throw const DamagedEnvelopeException('no answer');
      return plain;
    } on PlatformException catch (e) {
      throw DamagedEnvelopeException('${e.code} ${e.message ?? ''}');
    }
  }
}

/// The stored captures on Android: the same folder of named files as on the
/// desktop, read with the native key, and changed from two sides: by this
/// app and by the native capture service and retention pass.
class AndroidCaptureVault implements CaptureVault {
  AndroidCaptureVault({required Directory directory, required this._bridge})
    : _files = FileCaptureVault(
        directory: directory,
        cipher: KeystoreVaultCipher(_bridge),
      );

  final AndroidBridge _bridge;
  final FileCaptureVault _files;
  Stream<void>? _changes;

  @override
  Future<List<CaptureRecord>> list() => _files.list();

  @override
  Future<Uint8List> read(String id) => _files.read(id);

  @override
  Future<void> delete(Iterable<String> ids) => _files.delete(ids);

  @override
  Stream<void> get changes => _changes ??= _merged().asBroadcastStream();

  Stream<void> _merged() {
    late final StreamController<void> controller;
    final subscriptions = <StreamSubscription<void>>[];
    controller = StreamController<void>(
      onListen: () {
        subscriptions
          ..add(_files.changes.listen(controller.add))
          ..add(
            _bridge.events
                .where((event) => event['type'] == 'vault')
                .listen((_) => controller.add(null)),
          );
      },
      onCancel: () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      },
    );
    return controller.stream;
  }
}

/// Retention on Android. Every pass runs on the native side, also the ones
/// this app asks for, so there is one implementation of deletion on the
/// device; it is pinned to the same reference cases as the Dart rule.
class AndroidRetentionService implements RetentionService {
  AndroidRetentionService(this._bridge);

  final AndroidBridge _bridge;

  Map<String, Object?> _policyMap(RetentionPolicy policy) => {
    'maxAgeMs': policy.maxAge.inMilliseconds,
    'maxTotalBytes': policy.maxTotalBytes,
  };

  @override
  Future<void> configure(RetentionPolicy policy) =>
      _bridge.call<void>('retentionConfigure', _policyMap(policy));

  @override
  Future<SweepOutcome> sweep(RetentionPolicy policy) async {
    final answer = await _bridge.callForMap(
      'retentionSweep',
      _policyMap(policy),
    );
    final deleted = answer?['deleted'];
    final freed = answer?['freedBytes'];
    if (deleted is! int || deleted == 0) return SweepOutcome.nothing;
    return SweepOutcome(
      deletedCount: deleted,
      freedBytes: freed is int ? freed : 0,
    );
  }
}

/// Turns the native side's list of usage events into the core's events. An
/// entry it does not understand is skipped.
UsageLog usageLogFromNative(Map<Object?, Object?>? answer) {
  final events = <UsageEvent>[];
  final raw = answer?['events'];
  if (raw is List) {
    for (final entry in raw) {
      if (entry is! List || entry.length < 3) continue;
      final at = _instant(entry[1]);
      final type = switch (entry[0]) {
        'foreground' => UsageEventType.foreground,
        'background' => UsageEventType.background,
        'screenOff' => UsageEventType.screenOff,
        'screenOn' => UsageEventType.screenOn,
        'shutdown' => UsageEventType.shutdown,
        'startup' => UsageEventType.startup,
        _ => null,
      };
      if (at == null || type == null) continue;
      final app = entry[2];
      events.add(
        UsageEvent(type: type, at: at, appId: app is String ? app : null),
      );
    }
  }
  final labels = <String, String>{};
  final rawLabels = answer?['labels'];
  if (rawLabels is Map) {
    for (final entry in rawLabels.entries) {
      final key = entry.key;
      final value = entry.value;
      if (key is String && value is String) labels[key] = value;
    }
  }
  return UsageLog(events: events, labels: labels);
}

class AndroidUsageSource implements UsageSource {
  AndroidUsageSource(this._bridge);

  final AndroidBridge _bridge;

  @override
  Future<UsageAccess> access() async =>
      await _bridge.call<String>('usageAccess') == 'granted'
      ? UsageAccess.granted
      : UsageAccess.denied;

  @override
  Future<void> openAccessSettings() => _bridge.call<void>('usageOpenSettings');

  @override
  Future<UsageLog> query({
    required DateTime start,
    required DateTime end,
  }) async => usageLogFromNative(
    await _bridge.callForMap('usageQuery', {
      'startMs': start.millisecondsSinceEpoch,
      'endMs': end.millisecondsSinceEpoch,
    }),
  );
}

/// The fingerprint check of the system, shown by the native side with the
/// prompt that is part of Android.
class AndroidBiometricGate implements BiometricGate {
  AndroidBiometricGate(this._bridge, {this._log});

  final AndroidBridge _bridge;
  final AppLog? _log;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _bridge.call<bool>('biometricAvailable') ?? false;
    } on PlatformException catch (e) {
      _log?.warning('biometric', 'availability not known: ${e.code}');
      return false;
    }
  }

  @override
  Future<BiometricOutcome> authenticate(String reason) async {
    try {
      final answer = await _bridge.call<String>('biometricAsk', {
        'title': reason,
      });
      return switch (answer) {
        'success' => BiometricOutcome.success,
        'unavailable' => BiometricOutcome.unavailable,
        _ => BiometricOutcome.failed,
      };
    } on PlatformException catch (e) {
      _log?.info('biometric', 'not completed: ${e.code}');
      return BiometricOutcome.failed;
    }
  }
}
