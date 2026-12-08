import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:auditor_lib/src/features/lock/application/lock_controller.dart';
import 'package:auditor_lib/src/features/lock/presentation/passcode_views.dart';
import 'package:auditor_lib/src/features/lock/presentation/pin_pad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Asks for the current PIN before a change to the lock. Calls [onVerified]
/// with the PIN once it has been checked.
class _CurrentPinStep extends ConsumerStatefulWidget {
  const _CurrentPinStep({required this.onVerified});

  final ValueChanged<String> onVerified;

  @override
  ConsumerState<_CurrentPinStep> createState() => _CurrentPinStepState();
}

class _CurrentPinStepState extends ConsumerState<_CurrentPinStep> {
  bool _busy = false;
  String? _message;
  int _resetToken = 0;

  Future<void> _check(String pin) async {
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _message = null;
    });
    final correct = await ref
        .read(lockControllerProvider.notifier)
        .verifyPin(pin);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _resetToken++;
      if (!correct) _message = l10n.lockWrongPin;
    });
    if (correct) widget.onVerified(pin);
  }

  @override
  Widget build(BuildContext context) => PasscodeStep(
    title: context.l10n.enterCurrentPin,
    message: _message,
    pad: PinPad(onSubmit: _check, busy: _busy, resetToken: _resetToken),
  );
}

/// Settings → change the PIN. Pops with `true` when the PIN was changed.
class PinChangeScreen extends ConsumerStatefulWidget {
  const PinChangeScreen({super.key});

  @override
  ConsumerState<PinChangeScreen> createState() => _PinChangeScreenState();
}

class _PinChangeScreenState extends ConsumerState<PinChangeScreen> {
  String? _currentPin;

  Future<bool> _change(String newPin) async {
    final navigator = Navigator.of(context);
    final log = ref.read(appLogProvider);
    try {
      final changed = await ref
          .read(lockControllerProvider.notifier)
          .changePin(currentPin: _currentPin!, newPin: newPin);
      if (changed) navigator.pop(true);
      return changed;
    } on Object catch (e) {
      log.warning('lock', 'PIN not changed: $e');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsChangePin)),
      body: SafeArea(
        child: _currentPin == null
            ? _CurrentPinStep(
                onVerified: (pin) => setState(() => _currentPin = pin),
              )
            : NewPinFlow(title: l10n.newPinTitle, onChosen: _change),
      ),
    );
  }
}

/// Settings → add or replace the pattern. Pops with `true` when it was set.
class PatternSetupScreen extends ConsumerStatefulWidget {
  const PatternSetupScreen({super.key});

  @override
  ConsumerState<PatternSetupScreen> createState() => _PatternSetupScreenState();
}

class _PatternSetupScreenState extends ConsumerState<PatternSetupScreen> {
  String? _currentPin;

  Future<bool> _set(List<int> dots) async {
    final navigator = Navigator.of(context);
    final log = ref.read(appLogProvider);
    try {
      final saved = await ref
          .read(lockControllerProvider.notifier)
          .setPattern(currentPin: _currentPin!, dots: dots);
      if (saved) navigator.pop(true);
      return saved;
    } on Object catch (e) {
      log.warning('lock', 'pattern not saved: $e');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsPattern)),
      body: SafeArea(
        child: _currentPin == null
            ? _CurrentPinStep(
                onVerified: (pin) => setState(() => _currentPin = pin),
              )
            : NewPatternFlow(onChosen: _set),
      ),
    );
  }
}
