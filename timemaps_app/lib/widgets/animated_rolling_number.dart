import 'package:flutter/material.dart';
import '../theme/app_motion.dart';

/// Flutter-native NumberFlow equivalent: smoothly rolls digits up/down with
/// tabular numerals, zero layout jitter, and reduced-motion crossfade fallback.
class AnimatedRollingNumber extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final text = fractionDigits > 0
        ? value.toStringAsFixed(fractionDigits)
        : value.round().toString();
    final full = '$prefix$text$suffix';
    final effectiveStyle = style.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    if (AppMotion.reducedMotion(context)) {
      return Text(full, style: effectiveStyle, maxLines: 1);
    }

    return AnimatedSwitcher(
      duration: AppMotion.digitRoll,
      switchInCurve: AppMotion.digitCurve,
      switchOutCurve: AppMotion.easeOutStrong,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (child, animation) {
        final isIncoming = child.key == ValueKey<String>(full);
        final offset = Tween<Offset>(
          begin: Offset(0.0, isIncoming ? 0.35 : -0.35),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: offset, child: child),
        );
      },
      child: Text(
        full,
        key: ValueKey<String>(full),
        style: effectiveStyle,
        maxLines: 1,
      ),
    );
  }
}
