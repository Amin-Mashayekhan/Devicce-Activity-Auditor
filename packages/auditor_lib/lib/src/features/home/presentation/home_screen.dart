import 'package:auditor_lib/src/core/notices/app_notices.dart';
import 'package:auditor_lib/src/core/platform/platform_capabilities.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/platform/screen_capture_service.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:auditor_lib/src/features/capture/application/capture_controller.dart';
import 'package:auditor_lib/src/features/gallery/application/captures_provider.dart';
import 'package:auditor_lib/src/features/lock/application/lock_controller.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The first screen: is capture on, why did it stop if it stopped, and how
/// much is stored.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({required this.onOpenCaptures, super.key});

  final VoidCallback onOpenCaptures;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            tooltip: l10n.homeLockNow,
            icon: const Icon(Icons.lock_outline),
            onPressed: () => ref.read(lockControllerProvider.notifier).lock(),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Insets.m),
          child: ReadableWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Notices(),
                const _StopBanner(),
                const _CaptureCard(),
                const SizedBox(height: Insets.m),
                _StatsCard(onOpenCaptures: onOpenCaptures),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.text,
    required this.onDismiss,
  });

  final IconData icon;
  final String text;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.m),
      child: Card(
        color: scheme.errorContainer,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Insets.m,
            Insets.m,
            Insets.s,
            Insets.s,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: scheme.onErrorContainer),
                  const SizedBox(width: Insets.m),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        text,
                        style: TextStyle(color: scheme.onErrorContainer),
                      ),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: onDismiss,
                child: Text(context.l10n.actionDismiss),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Notices extends ConsumerWidget {
  const _Notices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final notices = ref.watch(appNoticesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final notice in AppNotice.values)
          if (notices.contains(notice))
            _Banner(
              icon: Icons.warning_amber_outlined,
              text: switch (notice) {
                AppNotice.settingsFileDamaged => l10n.noticeSettingsDamaged,
                AppNotice.settingsNotSaved => l10n.noticeSettingsNotSaved,
                AppNotice.passcodeFileDamaged => l10n.noticePasscodeDamaged,
              },
              onDismiss: () =>
                  ref.read(appNoticesProvider.notifier).dismiss(notice),
            ),
      ],
    );
  }
}

/// Explains a session that ended without the user asking for it. It stays
/// until the user dismisses it, however much later they look.
class _StopBanner extends ConsumerWidget {
  const _StopBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final stop = ref.watch(captureControllerProvider.select((s) => s.lastStop));
    if (stop == null) return const SizedBox.shrink();
    final time = context.fmt.dateTime(stop.at);
    final text = switch (stop.reason) {
      CaptureStopReason.user => null,
      CaptureStopReason.system => l10n.stopReasonSystem(time),
      CaptureStopReason.storageFull => l10n.stopReasonStorage(time),
      CaptureStopReason.error => l10n.stopReasonError(time),
    };
    if (text == null) return const SizedBox.shrink();
    return _Banner(
      icon: Icons.info_outline,
      text: text,
      onDismiss: () =>
          ref.read(captureControllerProvider.notifier).acknowledgeStop(),
    );
  }
}

class _CaptureCard extends ConsumerStatefulWidget {
  const _CaptureCard();

  @override
  ConsumerState<_CaptureCard> createState() => _CaptureCardState();
}

class _CaptureCardState extends ConsumerState<_CaptureCard> {
  bool _busy = false;

  Future<void> _start() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final kind = ref.read(platformCapabilitiesProvider).captureKind;
    setState(() => _busy = true);
    final outcome = await ref.read(captureControllerProvider.notifier).start();
    if (!mounted) return;
    setState(() => _busy = false);
    final message = switch (outcome) {
      CaptureStartOutcome.started => null,
      // On Android a refusal can come without a question on screen: the
      // app's notifications were switched off before, and capture does not
      // start without its notification.
      CaptureStartOutcome.consentDenied =>
        kind == CaptureKind.systemProjection
            ? l10n.startDeniedAndroid
            : l10n.startDenied,
      CaptureStartOutcome.unsupported =>
        kind == CaptureKind.desktopGrab
            ? l10n.startUnsupportedDesktop
            : l10n.startUnsupported,
      CaptureStartOutcome.locked ||
      CaptureStartOutcome.failed => l10n.startFailed,
    };
    if (message != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _stop() async {
    setState(() => _busy = true);
    await ref.read(captureControllerProvider.notifier).stop();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = ref.watch(captureControllerProvider);
    final capabilities = ref.watch(platformCapabilitiesProvider);
    final interval = ref.watch(
      settingsControllerProvider.select((s) => s.intervalSeconds),
    );
    final running = status.isRunning;
    final starting = status.phase == CapturePhase.starting;

    if (!capabilities.canCapture) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(Insets.m),
          child: Text(l10n.homeNoCapture),
        ),
      );
    }

    final explanation = switch (capabilities.captureKind) {
      CaptureKind.systemProjection => l10n.homeExplainAndroid,
      CaptureKind.browserShare => l10n.homeExplainBrowser,
      CaptureKind.desktopGrab => l10n.homeExplainDesktop,
      CaptureKind.none => '',
    };

    return Card(
      color: running ? scheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(Insets.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  running
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: running ? scheme.error : scheme.outline,
                ),
                const SizedBox(width: Insets.s),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      starting
                          ? l10n.homeCaptureStarting
                          : running
                          ? l10n.homeCaptureOn
                          : l10n.homeCaptureOff,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Insets.s),
            Text(l10n.homeEvery(fmt.duration(Duration(seconds: interval)))),
            if (running) ...[
              if (status.startedAt != null)
                Text(l10n.homeSessionLine(fmt.dateTime(status.startedAt!))),
              Text(l10n.homeSessionCount(status.capturedCount)),
            ] else ...[
              const SizedBox(height: Insets.s),
              Text(
                explanation,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: Insets.m),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: running
                  ? FilledButton.tonalIcon(
                      onPressed: _busy ? null : _stop,
                      icon: const Icon(Icons.stop),
                      label: Text(l10n.homeStop),
                    )
                  : FilledButton.icon(
                      onPressed: _busy || starting ? null : _start,
                      icon: const Icon(Icons.fiber_manual_record),
                      label: Text(l10n.homeStart),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsCard extends ConsumerWidget {
  const _StatsCard({required this.onOpenCaptures});

  final VoidCallback onOpenCaptures;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final theme = Theme.of(context);
    final stats = ref.watch(captureStatsProvider);
    final settings = ref.watch(settingsControllerProvider);
    final deletesWhileClosed = ref.watch(
      platformCapabilitiesProvider.select((c) => c.deletesWhileClosed),
    );
    final oldest = stats.oldest;

    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: Insets.m),
          Flexible(
            child: Text(
              value,
              style: theme.textTheme.titleSmall,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenCaptures,
        child: Padding(
          padding: const EdgeInsets.all(Insets.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              row(l10n.statStored, fmt.integer(stats.count)),
              row(
                l10n.statStorage,
                l10n.statStorageOf(
                  fmt.bytes(stats.totalBytes),
                  fmt.bytes(settings.storageCapBytes),
                ),
              ),
              row(
                l10n.statOldest,
                oldest == null ? l10n.statNone : fmt.dateTime(oldest),
              ),
              const Divider(height: Insets.l),
              Text(
                l10n.homeRetentionLine(settings.retentionDays),
                style: theme.textTheme.bodySmall,
              ),
              if (!deletesWhileClosed)
                Text(
                  l10n.homeRetentionClosedNote,
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
