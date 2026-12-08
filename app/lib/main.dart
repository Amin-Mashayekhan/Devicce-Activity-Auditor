import 'package:device_auditor/src/platform/entry.dart';
import 'package:flutter/widgets.dart';

/// Entry point: build the services of this platform and hand them to the
/// library, which does the whole start-up.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await runOnPlatform();
}
