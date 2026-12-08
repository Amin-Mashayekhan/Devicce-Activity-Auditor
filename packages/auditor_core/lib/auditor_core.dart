/// Pure rules of Ayna, the on-device activity record.
///
/// Nothing in this package reads a clock, touches a file, or knows about
/// Flutter. Every function takes the current instant as an argument, so the
/// whole package is tested with plain values.
library;

export 'src/capture/capture_config.dart';
export 'src/capture/capture_decision.dart';
export 'src/capture/capture_file_name.dart';
export 'src/capture/capture_record.dart';
export 'src/lock/lockout_policy.dart';
export 'src/lock/passcode_rules.dart';
export 'src/retention/retention_policy.dart';
export 'src/settings/audit_settings.dart';
export 'src/storage/storage_estimator.dart';
export 'src/usage/usage_event.dart';
export 'src/usage/usage_report.dart';
export 'src/usage/usage_session_builder.dart';
