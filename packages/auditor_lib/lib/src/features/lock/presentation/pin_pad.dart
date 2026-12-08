import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The number pad every PIN is typed on.
///
/// It keeps the digits itself and hands the PIN to [onSubmit]; the PIN never
/// goes through a text field, so no keyboard app, clipboard or autofill
/// service sees it. A hardware keyboard works too: digits, Backspace, Enter.
///
/// The pad empties itself whenever [resetToken] changes, which is how the
/// screen above clears it after a wrong attempt.
class PinPad extends StatefulWidget {
  const PinPad({
    required this.onSubmit,
    this.enabled = true,
    this.busy = false,
    this.resetToken = 0,
    super.key,
  });

  final ValueChanged<String> onSubmit;
  final bool enabled;

  /// A check is running: the pad is disabled and shows progress.
  final bool busy;
  final int resetToken;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  final FocusNode _focus = FocusNode(debugLabel: 'pin pad');
  String _pin = '';

  bool get _active => widget.enabled && !widget.busy;

  @override
  void didUpdateWidget(PinPad oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetToken != widget.resetToken) _pin = '';
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _add(int digit) {
    if (!_active || _pin.length >= PinRules.maxLength) return;
    setState(() => _pin = '$_pin$digit');
  }

  void _removeLast() {
    if (!_active || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  void _submit() {
    if (!_active || _pin.length < PinRules.minLength) return;
    widget.onSubmit(_pin);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.backspace) {
      _removeLast();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _submit();
      return KeyEventResult.handled;
    }
    final character = event.character;
    if (character != null && character.length == 1) {
      final digit = _digitOf(character.codeUnitAt(0));
      if (digit != null) {
        _add(digit);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  /// ASCII, Persian and Arabic-Indic digits all type the same PIN.
  static int? _digitOf(int unit) {
    for (final zero in const [0x30, 0x06F0, 0x0660]) {
      if (unit >= zero && unit <= zero + 9) return unit - zero;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final theme = Theme.of(context);
    final canSubmit = _active && _pin.length >= PinRules.minLength;

    Widget digit(int value) => _PadButton(
      onPressed: _active ? () => _add(value) : null,
      child: Text(fmt.digit(value), style: theme.textTheme.headlineSmall),
    );

    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            label: l10n.pinDigitsEntered(_pin.length),
            child: ExcludeSemantics(
              child: SizedBox(
                height: 28,
                child: widget.busy
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    : _Dots(count: _pin.length),
              ),
            ),
          ),
          const SizedBox(height: Insets.m),
          // Number pads read left to right in every language.
          Directionality(
            textDirection: TextDirection.ltr,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 296),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var row = 0; row < 3; row++)
                    Row(
                      children: [
                        for (var column = 1; column <= 3; column++)
                          Expanded(child: digit(row * 3 + column)),
                      ],
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: _PadButton(
                          onPressed: _active && _pin.isNotEmpty
                              ? _removeLast
                              : null,
                          tooltip: l10n.pinBackspace,
                          child: const Icon(Icons.backspace_outlined),
                        ),
                      ),
                      Expanded(child: digit(0)),
                      Expanded(
                        child: _PadButton(
                          onPressed: canSubmit ? _submit : null,
                          tooltip: l10n.pinSubmit,
                          filled: true,
                          child: const Icon(Icons.check),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shown = count < PinRules.minLength ? PinRules.minLength : count;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < shown; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < count ? scheme.primary : null,
                border: Border.all(
                  color: i < count ? scheme.primary : scheme.outline,
                  width: 1.5,
                ),
              ),
              child: const SizedBox.square(dimension: 12),
            ),
          ),
      ],
    );
  }
}

class _PadButton extends StatelessWidget {
  const _PadButton({
    required this.onPressed,
    required this.child,
    this.tooltip,
    this.filled = false,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final String? tooltip;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(64, 60)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      padding: const WidgetStatePropertyAll(EdgeInsets.zero),
    );
    final button = filled
        ? FilledButton(onPressed: onPressed, style: style, child: child)
        : FilledButton.tonal(onPressed: onPressed, style: style, child: child);
    return Padding(
      padding: const EdgeInsets.all(5),
      child: tooltip == null
          ? button
          : Semantics(label: tooltip, button: true, child: button),
    );
  }
}
