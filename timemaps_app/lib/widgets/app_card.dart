import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Compact container for monochrome/semantic icons (flat Swiss surface).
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
    final t = context.tokens;
    final boxSize = size ?? (isCompact ? 28.0 : 36.0);
    final iSize = iconSize ?? (isCompact ? 16.0 : 18.0);
    final bg = backgroundColor ?? t.surfaceSubtle;

    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: t.borderSubtle, width: 1.0),
      ),
      child: Center(
        child: Icon(icon, size: iSize, color: color),
      ),
    );
  }
}

/// Flat Swiss hairline card (zero drop shadow, 1px border).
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

  /// Groups rows inside a single bordered card separated by 1px hairline dividers.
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
    final cardBorder = border ?? (isFlat ? BorderSide.none : BorderSide(color: t.borderSubtle, width: 1.0));

    Widget current = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: onTap != null ? null : cardColor,
        borderRadius: borderRadius,
        border: cardBorder != BorderSide.none ? Border.fromBorderSide(cardBorder) : null,
      ),
      child: child,
    );

    if (onTap != null) {
      current = Material(
        color: cardColor,
        borderRadius: borderRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: current,
        ),
      );
    }

    return current;
  }
}

class _GroupedAppCard extends StatelessWidget {
  final List<Widget> children;

  const _GroupedAppCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: t.borderSubtle, width: 1.0),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: t.borderSubtle),
            children[i],
          ],
        ],
      ),
    );
  }
}
