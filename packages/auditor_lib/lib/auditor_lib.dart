/// The Ayna application library: what a runner needs to
/// start the app on its platform.
///
/// A runner builds a `PlatformServices` bundle from the implementations of
/// its platform and calls `runAuditor`. Everything in this library compiles
/// for every target; file and process code is in `io.dart`, browser storage
/// in `idb.dart`.
library;

export 'package:auditor_core/auditor_core.dart';

export 'l10n/gen/app_localizations.dart';
export 'src/app/auditor_app.dart' show AuditorApp;
export 'src/app/bootstrap.dart' show prepareApp, runAuditor;
export 'src/core/crypto/passcode_crypto.dart';
export 'src/core/crypto/vault_cipher.dart';
export 'src/core/logging/app_log.dart';
export 'src/core/platform/capture_vault.dart';
export 'src/core/platform/document_store.dart';
export 'src/core/platform/frame_grabber.dart';
export 'src/core/platform/none_services.dart';
export 'src/core/platform/platform_capabilities.dart';
export 'src/core/platform/platform_services.dart';
export 'src/core/platform/screen_capture_service.dart';
export 'src/core/platform/system_services.dart';
export 'src/features/capture/data/local_capture_service.dart';
export 'src/features/retention/data/local_retention_service.dart';
