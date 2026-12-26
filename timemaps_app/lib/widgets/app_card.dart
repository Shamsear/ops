import 'package:flutter/material.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// Soft modern tinted icon container (no harsh outer border).
class IconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color? backgroundColor;
  final bool isCompact;
  final double? size;
  final double? iconSize;

  const IconBox({
    super.key,
    required this.icon,
    required this.color,
    this.backgroundColor,
    this.isCompact = false,
    this.size,
    this.iconSize,
  });

  @override
  Widget build(BuildContext context) {
    final boxSize = size ?? (isCompact ? 32.0 : 40.0);
    final iSize = iconSize ?? (isCompact ? 17.0 : 20.0);
    final bg = backgroundColor ?? color.withValues(alpha: 0.12);

    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(isCompact ? 10.0 : AppRadius.sm),
      ),
      child: Center(
        child: Icon(icon, size: iSize, color: color),
      ),
    );
  }
}

/// Modern borderless elevated surface card (pure white on #F4F5F7 canvas).
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool isFlat;
  final Color? color;
  final BorderSide? border;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.cardPad),
    this.onTap,
    this.isFlat = false,
    this.color,
    this.border,
  });

  const AppCard.compact({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.cardPadCompact),
    this.onTap,
    this.isFlat = false,
    this.color,
    this.border,
  });

  const AppCard.flat({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.cardPadCompact),
    this.onTap,
    this.color,
    this.border,
  }) : isFlat = true;

  static Widget grouped({
    Key? key,
    required List<Widget> children,
  }) {
    return _GroupedAppCard(key: key, children: children);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cardColor = color ?? (isFlat ? t.surfaceSubtle : t.surface);
    final borderRadius = BorderRadius.circular(isFlat ? AppRadius.sm : AppRadius.md);
    final hasExplicitBorder = border != null && border != BorderSide.none;
    final effectiveBorder = hasExplicitBorder
        ? Border.fromBorderSide(border!)
        : (isFlat ? null : Border.all(color: t.cardHairline, width: 0.8));

    if (onTap != null) {
      return PressScale(
        scale: AppMotion.cardPressScaleValue,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: effectiveBorder,
            boxShadow: isFlat ? const <BoxShadow>[] : t.cardShadow,
          ),
          child: Material(
            color: cardColor,
            borderRadius: borderRadius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                AppHaptics.tick();
                onTap!();
              },
              borderRadius: borderRadius,
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: borderRadius,
        border: effectiveBorder,
        boxShadow: isFlat ? const <BoxShadow>[] : t.cardShadow,
      ),
      child: child,
    );
  }
}

class _GroupedAppCard extends StatelessWidget {
  final List<Widget> children;

  const _GroupedAppCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: t.cardHairline, width: 0.8),
        boxShadow: t.cardShadow,
      ),
      child: Material(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < children.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 50,
                  color: t.borderSubtle,
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
