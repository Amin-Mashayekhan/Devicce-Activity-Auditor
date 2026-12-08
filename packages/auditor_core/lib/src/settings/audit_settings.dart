import 'package:auditor_core/src/capture/capture_config.dart';
import 'package:auditor_core/src/retention/retention_policy.dart';
import 'package:auditor_core/src/storage/storage_estimator.dart';
import 'package:meta/meta.dart';

/// Language of the interface. `system` follows the device.
enum AppLanguage {
  system(null),
  english('en'),
  arabic('ar'),
  persian('fa');

  AppLanguage(this.code);

  /// Language code, or null for [system].
  final String? code;
}

enum AppThemeMode { system, light, dark }

/// Bounds and defaults of the settings that are not about a single frame.
abstract final class SettingsLimits {
  static const int minRetentionDays = 1;
  static const int maxRetentionDays = 90;
  static const int defaultRetentionDays = 7;

  static const List<int> retentionPresets = [1, 2, 7, 14, 30];

  /// Storage caps offered, in bytes. The default is the one the owner chose
  /// in the design phase.
  static const List<int> capPresets = [
    256 * ByteUnits.mib,
    512 * ByteUnits.mib,
    ByteUnits.gib,
    2 * ByteUnits.gib,
    5 * ByteUnits.gib,
    10 * ByteUnits.gib,
  ];
  static const int defaultCapBytes = 2 * ByteUnits.gib;
  static const int minCapBytes = 64 * ByteUnits.mib;
  static const int maxCapBytes = 64 * ByteUnits.gib;

  static const double minActiveHours = 0.5;
  static const double maxActiveHours = 24;
  static const double defaultActiveHours = 4;

  /// Seconds the app may stay in the background before it locks itself.
  /// Zero locks at once.
  static const List<int> autoLockPresets = [0, 30, 60, 300];
  static const int defaultAutoLockSeconds = 30;
  static const int maxAutoLockSeconds = 3600;
}

/// Everything the user has chosen. Immutable: a change is a new copy made by
/// [copyWith], and only the settings controller of the app library makes one.
///
/// The stored form carries [currentSchemaVersion]. Reading is lenient: a
/// missing or out-of-range value falls back to its default and an unknown key
/// is ignored, so a file written by a newer or an older version still opens.
@immutable
class AuditSettings {
  const AuditSettings({
    this.intervalSeconds = CaptureLimits.defaultIntervalSeconds,
    this.quality = CaptureLimits.defaultQuality,
    this.scalePercent = CaptureLimits.defaultScalePercent,
    this.retentionDays = SettingsLimits.defaultRetentionDays,
    this.storageCapBytes = SettingsLimits.defaultCapBytes,
    this.activeHoursPerDay = SettingsLimits.defaultActiveHours,
    this.autoLockSeconds = SettingsLimits.defaultAutoLockSeconds,
    this.biometricUnlock = false,
    this.language = AppLanguage.system,
    this.themeMode = AppThemeMode.system,
    this.disclosureAcceptedAt,
  });

  factory AuditSettings.fromJson(Map<String, Object?> json) {
    const defaults = AuditSettings();

    int intIn(String key, int min, int max, int fallback) {
      final value = json[key];
      return value is int && value >= min && value <= max ? value : fallback;
    }

    final hours = json['activeHoursPerDay'];
    final accepted = json['disclosureAcceptedAtMs'];

    return AuditSettings(
      intervalSeconds: intIn(
        'intervalSeconds',
        CaptureLimits.minIntervalSeconds,
        CaptureLimits.maxIntervalSeconds,
        defaults.intervalSeconds,
      ),
      quality: intIn(
        'quality',
        CaptureLimits.minQuality,
        CaptureLimits.maxQuality,
        defaults.quality,
      ),
      scalePercent: intIn(
        'scalePercent',
        CaptureLimits.minScalePercent,
        CaptureLimits.maxScalePercent,
        defaults.scalePercent,
      ),
      retentionDays: intIn(
        'retentionDays',
        SettingsLimits.minRetentionDays,
        SettingsLimits.maxRetentionDays,
        defaults.retentionDays,
      ),
      storageCapBytes: intIn(
        'storageCapBytes',
        SettingsLimits.minCapBytes,
        SettingsLimits.maxCapBytes,
        defaults.storageCapBytes,
      ),
      activeHoursPerDay:
          hours is num &&
              hours >= SettingsLimits.minActiveHours &&
              hours <= SettingsLimits.maxActiveHours
          ? hours.toDouble()
          : defaults.activeHoursPerDay,
      autoLockSeconds: intIn(
        'autoLockSeconds',
        0,
        SettingsLimits.maxAutoLockSeconds,
        defaults.autoLockSeconds,
      ),
      biometricUnlock: json['biometricUnlock'] == true,
      language: _byName(
        AppLanguage.values,
        json['language'],
        defaults.language,
      ),
      themeMode: _byName(
        AppThemeMode.values,
        json['themeMode'],
        defaults.themeMode,
      ),
      disclosureAcceptedAt: accepted is int
          ? DateTime.fromMillisecondsSinceEpoch(accepted, isUtc: true)
          : null,
    );
  }

  /// Version of the stored layout. Raise it when a key changes meaning or is
  /// renamed, add a step to [migrate], and keep a file of the old version as
  /// a test fixture.
  static const int currentSchemaVersion = 1;

  /// Brings a stored document of any earlier version to the current layout.
  /// Version 1 is the first, so there is nothing to change yet.
  static Map<String, Object?> migrate(Map<String, Object?> json) => json;

  final int intervalSeconds;
  final int quality;
  final int scalePercent;
  final int retentionDays;
  final int storageCapBytes;

  /// The user's own guess of daily screen-on time. Used only by the storage
  /// estimate.
  final double activeHoursPerDay;

  final int autoLockSeconds;

  /// Whether the fingerprint may open the app, where the device has one. The
  /// PIN always remains.
  final bool biometricUnlock;

  final AppLanguage language;
  final AppThemeMode themeMode;

  /// When the user confirmed the screen that says what the app records. Null
  /// until then; nothing is captured before it is set.
  final DateTime? disclosureAcceptedAt;

  CaptureConfig get captureConfig => CaptureConfig(
    intervalSeconds: intervalSeconds,
    quality: quality,
    scalePercent: scalePercent,
  );

  RetentionPolicy get retentionPolicy => RetentionPolicy(
    maxAge: Duration(days: retentionDays),
    maxTotalBytes: storageCapBytes,
  );

  AuditSettings copyWith({
    int? intervalSeconds,
    int? quality,
    int? scalePercent,
    int? retentionDays,
    int? storageCapBytes,
    double? activeHoursPerDay,
    int? autoLockSeconds,
    bool? biometricUnlock,
    AppLanguage? language,
    AppThemeMode? themeMode,
    DateTime? disclosureAcceptedAt,
  }) => AuditSettings(
    intervalSeconds: intervalSeconds ?? this.intervalSeconds,
    quality: quality ?? this.quality,
    scalePercent: scalePercent ?? this.scalePercent,
    retentionDays: retentionDays ?? this.retentionDays,
    storageCapBytes: storageCapBytes ?? this.storageCapBytes,
    activeHoursPerDay: activeHoursPerDay ?? this.activeHoursPerDay,
    autoLockSeconds: autoLockSeconds ?? this.autoLockSeconds,
    biometricUnlock: biometricUnlock ?? this.biometricUnlock,
    language: language ?? this.language,
    themeMode: themeMode ?? this.themeMode,
    disclosureAcceptedAt: disclosureAcceptedAt ?? this.disclosureAcceptedAt,
  );

  Map<String, Object?> toJson() => {
    'schemaVersion': currentSchemaVersion,
    'intervalSeconds': intervalSeconds,
    'quality': quality,
    'scalePercent': scalePercent,
    'retentionDays': retentionDays,
    'storageCapBytes': storageCapBytes,
    'activeHoursPerDay': activeHoursPerDay,
    'autoLockSeconds': autoLockSeconds,
    'biometricUnlock': biometricUnlock,
    'language': language.name,
    'themeMode': themeMode.name,
    if (disclosureAcceptedAt != null)
      'disclosureAcceptedAtMs': disclosureAcceptedAt!.millisecondsSinceEpoch,
  };

  @override
  bool operator ==(Object other) =>
      other is AuditSettings &&
      other.intervalSeconds == intervalSeconds &&
      other.quality == quality &&
      other.scalePercent == scalePercent &&
      other.retentionDays == retentionDays &&
      other.storageCapBytes == storageCapBytes &&
      other.activeHoursPerDay == activeHoursPerDay &&
      other.autoLockSeconds == autoLockSeconds &&
      other.biometricUnlock == biometricUnlock &&
      other.language == language &&
      other.themeMode == themeMode &&
      other.disclosureAcceptedAt == disclosureAcceptedAt;

  @override
  int get hashCode => Object.hash(
    intervalSeconds,
    quality,
    scalePercent,
    retentionDays,
    storageCapBytes,
    activeHoursPerDay,
    autoLockSeconds,
    biometricUnlock,
    language,
    themeMode,
    disclosureAcceptedAt,
  );
}

T _byName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  return fallback;
}
