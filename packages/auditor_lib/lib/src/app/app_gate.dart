import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/features/lock/application/lock_controller.dart';
import 'package:auditor_lib/src/features/lock/presentation/lock_screen.dart';
import 'package:auditor_lib/src/features/lock/presentation/passcode_problem_screen.dart';
import 'package:auditor_lib/src/features/onboarding/presentation/onboarding_flow.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the gate lets through.
enum GateState { setup, locked, disclosure, open, passcodeProblem }

final gateStateProvider = Provider<GateState>((ref) {
  final phase = ref.watch(lockControllerProvider.select((s) => s.phase));
  final accepted = ref.watch(
    settingsControllerProvider.select((s) => s.disclosureAcceptedAt != null),
  );
  return switch (phase) {
    LockPhase.setupNeeded => GateState.setup,
    LockPhase.locked => GateState.locked,
    LockPhase.unlocked => accepted ? GateState.open : GateState.disclosure,
    LockPhase.unavailable => GateState.passcodeProblem,
  };
});

/// Stands above the app's navigator and decides whether the app is shown.
///
/// It is placed in `MaterialApp.builder`, so it covers every route and every
/// dialog at once: there is no screen that could forget to check the lock.
/// While the gate is closed the app underneath is kept, so the user returns
/// to where they were, but it is not painted, cannot be touched, cannot take
/// keyboard focus and is not read out.
///
/// It also locks the app after it has been out of sight for the time set in
/// the settings, and where the platform asks for it
/// (`PlatformCapabilities.coverWhenInactive`) covers the app while it is not
/// in front.
class AppGate extends ConsumerStatefulWidget {
  const AppGate({required this.child, super.key});

  /// The key of the plain cover shown while the app is not in front.
  static const Key coverKey = ValueKey('AppGate.cover');

  final Widget child;

  @override
  ConsumerState<AppGate> createState() => _AppGateState();
}

class _AppGateState extends ConsumerState<AppGate> {
  late final AppLifecycleListener _lifecycle;
  DateTime? _hiddenAt;
  bool _covered = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: _onHide,
      onShow: _onShow,
      onInactive: _onInactive,
      onResume: _onResume,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  // Android shows a picture of the app in its recent-apps list, and again
  // for a moment when the user comes back. The app leaves the front
  // (inactive) before that picture is taken, so a plain cover from then on
  // keeps the record out of it. Unverified on devices: the picture's timing
  // is the system's.
  void _onInactive() {
    if (!ref.read(platformCapabilitiesProvider).coverWhenInactive) return;
    if (!_covered) setState(() => _covered = true);
  }

  // On return, onShow (which may lock) runs before this.
  void _onResume() {
    if (_covered) setState(() => _covered = false);
  }

  void _onHide() {
    _hiddenAt = ref.read(clockProvider).now();
    // "Immediately" locks here. The system's recent-apps picture may already
    // have been taken by now; that is what the cover above is for.
    if (ref.read(settingsControllerProvider).autoLockSeconds == 0) {
      ref.read(lockControllerProvider.notifier).lock();
    }
  }

  void _onShow() {
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    if (hiddenAt == null) return;
    final away = ref.read(clockProvider).now().difference(hiddenAt);
    final limit = Duration(
      seconds: ref.read(settingsControllerProvider).autoLockSeconds,
    );
    // A clock that was set back counts as a long absence.
    if (away.isNegative || away >= limit) {
      ref.read(lockControllerProvider.notifier).lock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final gate = ref.watch(gateStateProvider);
    final open = gate == GateState.open;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: !open,
          child: Offstage(
            offstage: !open,
            child: TickerMode(enabled: open, child: widget.child),
          ),
        ),
        if (open && _covered) const _Cover(key: AppGate.coverKey),
        if (!open)
          // Its own navigator gives the gate's screens tooltips and text
          // scaling like any other page, without touching the app's routes.
          HeroControllerScope.none(
            child: Navigator(
              pages: [
                MaterialPage<void>(
                  key: ValueKey(gate),
                  child: switch (gate) {
                    GateState.setup => const OnboardingFlow(),
                    GateState.locked => const LockScreen(),
                    GateState.disclosure => const _DisclosureOnly(),
                    GateState.passcodeProblem => const PasscodeProblemScreen(),
                    GateState.open => const SizedBox.shrink(),
                  },
                ),
              ],
              onDidRemovePage: (_) {},
            ),
          ),
      ],
    );
  }
}

/// A plain surface over the app while it is not in front.
class _Cover extends StatelessWidget {
  const _Cover({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surface,
      child: Center(
        child: Icon(
          Icons.lock_outline,
          size: 48,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Shown when a PIN exists but the disclosure was never accepted, which
/// happens when the settings file was lost.
class _DisclosureOnly extends ConsumerWidget {
  const _DisclosureOnly();

  @override
  Widget build(BuildContext context, WidgetRef ref) => DisclosureScreen(
    onAccepted: () =>
        ref.read(settingsControllerProvider.notifier).acceptDisclosure(),
  );
}
