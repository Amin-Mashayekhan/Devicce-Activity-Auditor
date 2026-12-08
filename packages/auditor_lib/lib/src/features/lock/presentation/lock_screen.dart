import 'dart:async';

import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:auditor_lib/src/features/lock/application/lock_controller.dart';
import 'package:auditor_lib/src/features/lock/presentation/passcode_views.dart';
import 'package:auditor_lib/src/features/lock/presentation/pattern_pad.dart';
import 'package:auditor_lib/src/features/lock/presentation/pin_pad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What stands between a person holding the device and the stored captures.
///
/// It needs no navigator and opens no dialog: the question "delete
/// everything?" is a page of this screen. So it can sit above the whole app,
/// whatever the app was showing when it locked.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  PasscodeKind _kind = PasscodeKind.pin;
  String? _message;
  bool _busy = false;
  bool _confirmingReset = false;
  int _resetToken = 0;
  Timer? _waitTicker;

  @override
  void initState() {
    super.initState();
    _watchWait();
  }

  @override
  void dispose() {
    _waitTicker?.cancel();
    super.dispose();
  }

  LockController get _lock => ref.read(lockControllerProvider.notifier);

  /// While the user has to wait, the screen counts down once a second. No
  /// timer runs otherwise.
  void _watchWait() {
    _waitTicker?.cancel();
    _waitTicker = null;
    if (_lock.waitRemaining() <= Duration.zero) return;
    _waitTicker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_lock.waitRemaining() <= Duration.zero) {
        timer.cancel();
        _waitTicker = null;
      }
      setState(() {});
    });
  }

  Future<void> _try(String value) async {
    final l10n = context.l10n;
    final kind = _kind;
    setState(() {
      _busy = true;
      _message = null;
    });
    final outcome = await _lock.unlock(kind, value);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _resetToken++;
      if (outcome == UnlockOutcome.wrong) {
        final left = LockoutPolicy.freeAttemptsLeft(
          ref.read(lockControllerProvider).lockout,
        );
        final wrong = kind == PasscodeKind.pin
            ? l10n.lockWrongPin
            : l10n.lockWrongPattern;
        _message = left > 0 ? '$wrong ${l10n.lockAttemptsLeft(left)}' : wrong;
      }
    });
    _watchWait();
  }

  Future<void> _tryFingerprint() async {
    final l10n = context.l10n;
    setState(() => _message = null);
    final outcome = await _lock.unlockWithBiometric(l10n.lockBiometricReason);
    if (!mounted) return;
    if (outcome == UnlockOutcome.unavailable) {
      setState(() => _message = l10n.lockFingerprintFailed);
    }
    _watchWait();
  }

  Future<void> _reset() async {
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await _lock.resetEverything();
    } on Object catch (e) {
      ref.read(appLogProvider).warning('lock', 'reset failed: $e');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = l10n.resetFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lock = ref.watch(lockControllerProvider);
    final wait = _lock.waitRemaining();
    final waiting = wait > Duration.zero;
    final hasPattern = lock.kinds.contains(PasscodeKind.pattern);
    final kind = hasPattern ? _kind : PasscodeKind.pin;

    if (_confirmingReset) {
      return Scaffold(
        body: SafeArea(
          child: _ResetConfirmation(
            busy: _busy,
            message: _message,
            onCancel: () => setState(() {
              _confirmingReset = false;
              _message = null;
            }),
            onConfirm: _reset,
          ),
        ),
      );
    }

    final message = waiting
        ? l10n.lockWait(context.fmt.duration(wait))
        : _message;

    return Scaffold(
      body: SafeArea(
        child: PasscodeStep(
          title: kind == PasscodeKind.pin
              ? l10n.lockTitlePin
              : l10n.lockTitlePattern,
          message: message,
          pad: kind == PasscodeKind.pin
              ? PinPad(
                  onSubmit: _try,
                  enabled: !waiting,
                  busy: _busy,
                  resetToken: _resetToken,
                )
              : PatternPad(
                  onCompleted: (dots) => _try(PatternRules.encode(dots)),
                  enabled: !waiting && !_busy,
                  resetToken: _resetToken,
                ),
          footer: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: Insets.s,
              children: [
                if (hasPattern)
                  TextButton.icon(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _kind = kind == PasscodeKind.pin
                                ? PasscodeKind.pattern
                                : PasscodeKind.pin;
                            _message = null;
                            _resetToken++;
                          }),
                    icon: Icon(
                      kind == PasscodeKind.pin ? Icons.gesture : Icons.dialpad,
                    ),
                    label: Text(
                      kind == PasscodeKind.pin
                          ? l10n.lockUsePattern
                          : l10n.lockUsePin,
                    ),
                  ),
                if (_lock.biometricOffered)
                  TextButton.icon(
                    onPressed: _busy || waiting ? null : _tryFingerprint,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(l10n.lockUseFingerprint),
                  ),
              ],
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _confirmingReset = true;
                      _message = null;
                    }),
              child: Text(l10n.lockForgot),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResetConfirmation extends StatelessWidget {
  const _ResetConfirmation({
    required this.busy,
    required this.message,
    required this.onCancel,
    required this.onConfirm,
  });

  final bool busy;
  final String? message;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Insets.l),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.delete_forever_outlined,
                size: 48,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: Insets.m),
              Semantics(
                header: true,
                child: Text(
                  l10n.resetTitle,
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: Insets.s),
              Text(l10n.resetBody, textAlign: TextAlign.center),
              if (message != null) ...[
                const SizedBox(height: Insets.m),
                Text(
                  message!,
                  style: TextStyle(color: theme.colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: Insets.l),
              if (busy)
                const CircularProgressIndicator()
              else
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: Insets.s,
                  runSpacing: Insets.s,
                  children: [
                    OutlinedButton(
                      onPressed: onCancel,
                      child: Text(l10n.actionCancel),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.error,
                        foregroundColor: theme.colorScheme.onError,
                      ),
                      onPressed: onConfirm,
                      child: Text(l10n.resetConfirm),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
