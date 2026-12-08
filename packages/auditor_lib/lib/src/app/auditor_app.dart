import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/l10n/gen/app_localizations.dart';
import 'package:auditor_lib/src/app/app_coordinator.dart';
import 'package:auditor_lib/src/app/app_gate.dart';
import 'package:auditor_lib/src/app/app_shell.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/features/capture/application/capture_controller.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The root widget. It applies the language and the theme from the settings,
/// puts the gate above the navigator, and starts the background wiring.
class AuditorApp extends ConsumerWidget {
  const AuditorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Reading it starts it; it lives as long as the provider container.
    ref.watch(appCoordinatorProvider);
    final language = ref.watch(
      settingsControllerProvider.select((s) => s.language),
    );
    final themeMode = ref.watch(
      settingsControllerProvider.select((s) => s.themeMode),
    );

    final capturing = ref.watch(
      captureControllerProvider.select((s) => s.isRunning),
    );

    return MaterialApp(
      // The title of the browser tab, of the window where the system takes
      // it from the app, and of the entry in the recent-apps list. It says
      // when capture is on.
      onGenerateTitle: (context) {
        final l10n = AppLocalizations.of(context);
        return capturing ? l10n.titleCapturing(l10n.appTitle) : l10n.appTitle;
      },
      debugShowCheckedModeBanner: false,
      locale: language.code == null ? null : Locale(language.code!),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (themeMode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      },
      builder: (context, child) => AppGate(child: child ?? const SizedBox()),
      home: const AppShell(),
    );
  }
}
