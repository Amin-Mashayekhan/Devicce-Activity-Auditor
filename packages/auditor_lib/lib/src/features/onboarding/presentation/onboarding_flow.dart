import 'package:auditor_lib/src/core/platform/platform_capabilities.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:auditor_lib/src/features/lock/application/lock_controller.dart';
import 'package:auditor_lib/src/features/lock/presentation/passcode_views.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// First run: say plainly what the app records, then have the owner choose a
/// PIN. Nothing is recorded before both are done.
class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key});

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  bool _disclosureRead = false;

  Future<bool> _createPin(String pin) async {
    // Taken before the wait: once the PIN exists this screen is removed.
    final settings = ref.read(settingsControllerProvider.notifier);
    final log = ref.read(appLogProvider);
    try {
      await ref.read(lockControllerProvider.notifier).createPin(pin);
    } on Object catch (e) {
      log.warning('lock', 'PIN not created: $e');
      return false;
    }
    settings.acceptDisclosure();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!_disclosureRead) {
      return DisclosureScreen(
        onAccepted: () => setState(() => _disclosureRead = true),
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => setState(() => _disclosureRead = false),
        ),
      ),
      body: SafeArea(
        child: NewPinFlow(
          title: l10n.pinCreateTitle,
          showNoRecoveryNote: true,
          onChosen: _createPin,
        ),
      ),
    );
  }
}

/// The disclosure: what is recorded, where it stays, and that it is never
/// hidden. The user has to tick the consent line to go on.
class DisclosureScreen extends ConsumerStatefulWidget {
  const DisclosureScreen({required this.onAccepted, super.key});

  final VoidCallback onAccepted;

  @override
  ConsumerState<DisclosureScreen> createState() => _DisclosureScreenState();
}

class _DisclosureScreenState extends ConsumerState<DisclosureScreen> {
  bool _agreed = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final capabilities = ref.watch(platformCapabilitiesProvider);
    final visible = switch (capabilities.captureKind) {
      CaptureKind.systemProjection => l10n.onboardingVisibleAndroid,
      CaptureKind.browserShare => l10n.onboardingVisibleBrowser,
      CaptureKind.desktopGrab => l10n.onboardingVisibleDesktop,
      CaptureKind.none => null,
    };

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Insets.l),
          child: ReadableWidth(
            maxWidth: 560,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.onboardingTitle,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: Insets.s),
                Text(l10n.onboardingIntro),
                _Topic(
                  icon: Icons.screenshot_monitor_outlined,
                  title: l10n.onboardingRecordsTitle,
                  lines: [
                    if (capabilities.canCapture) l10n.onboardingRecordsScreens,
                    if (capabilities.usageTimeline) l10n.onboardingRecordsUsage,
                  ],
                ),
                _Topic(
                  icon: Icons.phonelink_lock_outlined,
                  title: l10n.onboardingStaysTitle,
                  lines: [
                    l10n.onboardingStaysLocal,
                    l10n.onboardingStaysDeleted,
                  ],
                ),
                if (visible != null)
                  _Topic(
                    icon: Icons.visibility_outlined,
                    title: l10n.onboardingVisibleTitle,
                    lines: [visible],
                  ),
                const SizedBox(height: Insets.m),
                Card(
                  child: CheckboxListTile(
                    value: _agreed,
                    onChanged: (value) =>
                        setState(() => _agreed = value ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(l10n.onboardingConsent),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: Insets.xs),
                      child: Text(l10n.onboardingConsentNote),
                    ),
                  ),
                ),
                const SizedBox(height: Insets.m),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FilledButton(
                    onPressed: _agreed ? widget.onAccepted : null,
                    child: Text(l10n.actionContinue),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Topic extends StatelessWidget {
  const _Topic({required this.icon, required this.title, required this.lines});

  final IconData icon;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (lines.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Insets.l),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: Insets.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(top: Insets.xs),
                    child: Text(
                      line,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
