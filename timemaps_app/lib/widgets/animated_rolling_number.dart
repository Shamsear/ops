import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import '../theme/app_motion.dart';

/// Smoothly counts/rolls a numeric value from its previous value to the new
/// value inside a single `Text` widget with tabular numerals.
///
/// Never stacks incoming/outgoing text nodes, so digits can never overlap or
/// ghost above one another during fast updates or initial data loads.
class AnimatedRollingNumber extends StatefulWidget {
  final num value;
  final TextStyle style;
  final String prefix;
  final String suffix;
  final int fractionDigits;

  const AnimatedRollingNumber({
    super.key,
    required this.value,
    required this.style,
    this.prefix = '',
    this.suffix = '',
    this.fractionDigits = 0,
  });

  @override
  State<AnimatedRollingNumber> createState() => _AnimatedRollingNumberState();
}

class _AnimatedRollingNumberState extends State<AnimatedRollingNumber>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  late double _from;
  late double _to;

  double get _currentValue => lerpDouble(_from, _to, _curve.value) ?? _to;

  @override
  void initState() {
    super.initState();
    _from = widget.value.toDouble();
    _to = widget.value.toDouble();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.digitRoll,
      value: 1.0,
    );
    _curve = CurvedAnimation(parent: _controller, curve: AppMotion.digitCurve);
  }

  @override
  void didUpdateWidget(covariant AnimatedRollingNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.value.toDouble();
    if (next == _to) return;

    if (AppMotion.reducedMotion(context)) {
      _from = next;
      _to = next;
      _controller.value = 1.0;
      return;
    }

    // Start from the live in-flight value so rapid date switches stay continuous.
    _from = _currentValue;
    _to = next;
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = widget.style.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    if (AppMotion.reducedMotion(context)) {
      return Text(_format(_to), style: effectiveStyle, maxLines: 1);
    }

    return AnimatedBuilder(
      animation: _curve,
      builder: (context, _) {
        return Text(
          _format(_currentValue),
          style: effectiveStyle,
          maxLines: 1,
        );
      },
    );
  }

  String _format(double v) {
    final numText = widget.fractionDigits > 0
        ? v.toStringAsFixed(widget.fractionDigits)
        : v.round().toString();
    return '${widget.prefix}$numText${widget.suffix}';
  }
}
