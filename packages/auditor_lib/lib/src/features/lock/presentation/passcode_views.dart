import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:auditor_lib/src/features/lock/presentation/pattern_pad.dart';
import 'package:auditor_lib/src/features/lock/presentation/pin_pad.dart';
import 'package:flutter/material.dart';

/// The layout of every passcode step: a title, an optional explanation, an
/// optional message, then the pad. It scrolls, so it fits a small phone with
/// large text as well as a wide window.
class PasscodeStep extends StatelessWidget {
  const PasscodeStep({
    required this.title,
    required this.pad,
    this.body,
    this.message,
    this.messageIsError = true,
    this.footer = const [],
    super.key,
  });

  final String title;
  final String? body;

  /// What went wrong with the last attempt, or what to wait for.
  final String? message;
  final bool messageIsError;
  final Widget pad;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Insets.l),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
              ),
              if (body != null) ...[
                const SizedBox(height: Insets.s),
                Text(
                  body!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: Insets.m),
              // The space is kept when there is no message, so the pad does
              // not jump under the finger when one appears.
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: message == null
                    ? null
                    : Semantics(
                        liveRegion: true,
                        child: Text(
                          message!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: messageIsError
                                ? theme.colorScheme.error
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
              ),
              const SizedBox(height: Insets.s),
              pad,
              if (footer.isNotEmpty) ...[
                const SizedBox(height: Insets.m),
                ...footer,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Choosing a new PIN: type it, then type it again.
///
/// [onChosen] stores the PIN and answers whether that worked.
class NewPinFlow extends StatefulWidget {
  const NewPinFlow({
    required this.title,
    required this.onChosen,
    this.showNoRecoveryNote = false,
    super.key,
  });

  final String title;
  final Future<bool> Function(String pin) onChosen;
  final bool showNoRecoveryNote;

  @override
  State<NewPinFlow> createState() => _NewPinFlowState();
}

class _NewPinFlowState extends State<NewPinFlow> {
  String? _first;
  String? _message;
  bool _busy = false;
  int _resetToken = 0;

  Future<void> _onPin(String pin) async {
    final first = _first;
    if (first == null) {
      setState(() {
        _first = pin;
        _message = null;
        _resetToken++;
      });
      return;
    }
    if (pin != first) {
      setState(() {
        _first = null;
        _message = context.l10n.pinMismatch;
        _resetToken++;
      });
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    final saved = await widget.onChosen(pin);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!saved) {
        _first = null;
        _message = context.l10n.pinSaveFailed;
        _resetToken++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final confirming = _first != null;
    return PasscodeStep(
      title: confirming ? l10n.pinConfirmTitle : widget.title,
      body: confirming
          ? null
          : l10n.pinCreateBody(PinRules.minLength, PinRules.maxLength),
      message: _message,
      pad: PinPad(onSubmit: _onPin, busy: _busy, resetToken: _resetToken),
      footer: [
        if (widget.showNoRecoveryNote)
          Text(
            l10n.pinNoRecovery,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
      ],
    );
  }
}

/// Choosing a new pattern: draw it, then draw it again.
class NewPatternFlow extends StatefulWidget {
  const NewPatternFlow({required this.onChosen, super.key});

  final Future<bool> Function(List<int> dots) onChosen;

  @override
  State<NewPatternFlow> createState() => _NewPatternFlowState();
}

class _NewPatternFlowState extends State<NewPatternFlow> {
  List<int>? _first;
  String? _message;
  bool _busy = false;
  int _resetToken = 0;

  Future<void> _onPattern(List<int> dots) async {
    final l10n = context.l10n;
    final first = _first;
    if (first == null) {
      final valid = PatternRules.validate(dots) == null;
      setState(() {
        _first = valid ? dots : null;
        _message = valid ? null : l10n.patternTooShort(PatternRules.minDots);
        _resetToken++;
      });
      return;
    }
    if (PatternRules.encode(dots) != PatternRules.encode(first)) {
      setState(() {
        _first = null;
        _message = l10n.patternMismatch;
        _resetToken++;
      });
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    final saved = await widget.onChosen(dots);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!saved) {
        _first = null;
        _message = l10n.changeFailed;
        _resetToken++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PasscodeStep(
      title: _first == null
          ? l10n.patternDraw(PatternRules.minDots)
          : l10n.patternConfirm,
      message: _busy ? l10n.pinWorking : _message,
      messageIsError: !_busy,
      pad: PatternPad(
        onCompleted: _onPattern,
        enabled: !_busy,
        resetToken: _resetToken,
      ),
    );
  }
}
