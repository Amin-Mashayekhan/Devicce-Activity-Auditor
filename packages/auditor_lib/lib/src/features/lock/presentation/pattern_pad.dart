import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:flutter/material.dart';

/// A three by three grid on which a pattern is drawn with one stroke.
///
/// The dots are numbered 0 to 8, row by row from the top left, in every
/// language: a pattern drawn on a Persian screen opens the same lock on an
/// English one. A stroke that passes over a dot takes that dot too.
///
/// The pattern is a second way in; the PIN always works, and it is the way
/// in for anyone who cannot draw on a screen.
class PatternPad extends StatefulWidget {
  const PatternPad({
    required this.onCompleted,
    this.enabled = true,
    this.resetToken = 0,
    super.key,
  });

  /// Called when the finger is lifted, with the dots in the order touched.
  final ValueChanged<List<int>> onCompleted;
  final bool enabled;

  /// The drawn pattern is cleared whenever this changes.
  final int resetToken;

  @override
  State<PatternPad> createState() => _PatternPadState();
}

class _PatternPadState extends State<PatternPad> {
  final List<int> _dots = [];
  Offset? _finger;

  @override
  void didUpdateWidget(PatternPad oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetToken != widget.resetToken) {
      _dots.clear();
      _finger = null;
    }
  }

  static Offset _centre(int dot, double side) {
    final cell = side / PatternRules.gridSide;
    return Offset(
      (dot % PatternRules.gridSide + 0.5) * cell,
      (dot ~/ PatternRules.gridSide + 0.5) * cell,
    );
  }

  void _track(Offset position, double side) {
    if (!widget.enabled) return;
    final reach = side / PatternRules.gridSide * 0.32;
    for (var dot = 0; dot < PatternRules.dotCount; dot++) {
      if (_dots.contains(dot)) continue;
      if ((_centre(dot, side) - position).distance > reach) continue;
      if (_dots.isNotEmpty) {
        final between = PatternRules.dotBetween(_dots.last, dot);
        if (between != null && !_dots.contains(between)) _dots.add(between);
      }
      _dots.add(dot);
      break;
    }
    setState(() => _finger = position);
  }

  void _start(Offset position, double side) {
    if (!widget.enabled) return;
    _dots.clear();
    _track(position, side);
  }

  void _end() {
    if (!widget.enabled) return;
    setState(() => _finger = null);
    if (_dots.isNotEmpty) widget.onCompleted(List.unmodifiable(_dots));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: context.l10n.patternPadLabel(PatternRules.minDots),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280, maxHeight: 280),
        child: AspectRatio(
          aspectRatio: 1,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final side = constraints.biggest.shortestSide;
              return GestureDetector(
                onPanStart: (d) => _start(d.localPosition, side),
                onPanUpdate: (d) => _track(d.localPosition, side),
                onPanEnd: (_) => _end(),
                onPanCancel: _end,
                child: CustomPaint(
                  painter: _PatternPainter(
                    dots: List.of(_dots),
                    finger: _finger,
                    idle: widget.enabled
                        ? scheme.outline
                        : scheme.outlineVariant,
                    active: scheme.primary,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  _PatternPainter({
    required this.dots,
    required this.finger,
    required this.idle,
    required this.active,
  });

  final List<int> dots;
  final Offset? finger;
  final Color idle;
  final Color active;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final line = Paint()
      ..color = active.withValues(alpha: 0.55)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path();
    for (var i = 0; i < dots.length; i++) {
      final centre = _PatternPadState._centre(dots[i], side);
      if (i == 0) {
        path.moveTo(centre.dx, centre.dy);
      } else {
        path.lineTo(centre.dx, centre.dy);
      }
    }
    if (dots.isNotEmpty && finger != null) {
      path.lineTo(finger!.dx, finger!.dy);
    }
    canvas.drawPath(path, line);

    for (var dot = 0; dot < PatternRules.dotCount; dot++) {
      final chosen = dots.contains(dot);
      canvas.drawCircle(
        _PatternPadState._centre(dot, side),
        chosen ? 11 : 7,
        Paint()..color = chosen ? active : idle,
      );
    }
  }

  @override
  bool shouldRepaint(_PatternPainter old) =>
      old.finger != finger ||
      old.dots.length != dots.length ||
      old.idle != idle ||
      old.active != active;
}
