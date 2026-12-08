import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:auditor_lib/src/features/lock/application/lock_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shown when the passcode file cannot be read, or is missing while
/// pictures are stored ([LockPhase.unavailable]). Nothing of the app opens
/// behind it.
///
/// The user may read the file again, or delete everything and start over.
/// Deleting takes a second, explicit step. Like the lock screen it opens no
/// dialog, so it can stand above the whole app.
class PasscodeProblemScreen extends ConsumerStatefulWidget {
  const PasscodeProblemScreen({super.key});

  @override
  ConsumerState<PasscodeProblemScreen> createState() =>
      _PasscodeProblemScreenState();
}

class _PasscodeProblemScreenState extends ConsumerState<PasscodeProblemScreen> {
  bool _busy = false;
  bool _confirming = false;
  String? _message;

  LockController get _lock => ref.read(lockControllerProvider.notifier);

  Future<void> _retry() async {
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _message = null;
    });
    var solved = false;
    try {
      solved = await _lock.retryLoad();
    } on Object catch (e) {
      ref.read(appLogProvider).warning('lock', 'reading again failed: $e');
    }
    // When solved, the gate puts another screen in this one's place.
    if (!mounted || solved) return;
    setState(() {
      _busy = false;
      _message = l10n.passcodeProblemStill;
    });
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

  void _setConfirming({required bool on}) => setState(() {
    _confirming = on;
    _message = null;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final message = _message;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Insets.l),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    _confirming
                        ? Icons.delete_forever_outlined
                        : Icons.report_problem_outlined,
                    size: 48,
                    color: _confirming ? scheme.error : scheme.primary,
                  ),
                  const SizedBox(height: Insets.m),
                  Semantics(
                    header: true,
                    child: Text(
                      _confirming ? l10n.resetTitle : l10n.passcodeProblemTitle,
                      style: theme.textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: Insets.s),
                  Text(
                    _confirming
                        ? l10n.passcodeProblemResetBody
                        : l10n.passcodeProblemBody,
                    textAlign: TextAlign.center,
                  ),
                  if (message != null) ...[
                    const SizedBox(height: Insets.m),
                    Text(
                      message,
                      style: TextStyle(color: scheme.error),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: Insets.l),
                  if (_confirming) ...[
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.error,
                        foregroundColor: scheme.onError,
                      ),
                      onPressed: _busy ? null : _reset,
                      child: Text(l10n.resetConfirm),
                    ),
                    const SizedBox(height: Insets.s),
                    TextButton(
                      onPressed: _busy ? null : () => _setConfirming(on: false),
                      child: Text(l10n.actionCancel),
                    ),
                  ] else ...[
                    FilledButton(
                      onPressed: _busy ? null : _retry,
                      child: Text(l10n.actionRetry),
                    ),
                    const SizedBox(height: Insets.s),
                    TextButton(
                      onPressed: _busy ? null : () => _setConfirming(on: true),
                      child: Text(l10n.passcodeProblemReset),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
