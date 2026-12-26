import 'package:flutter/material.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// Modern borderless button with smooth 12px radius, soft tonal variants,
/// >= 48dp touch area, and clean text wrapping/sizing (never clips normal labels).
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool loading;
  final double? width;
  final double height;
  final bool autoWidth;
  final EdgeInsetsGeometry? padding;
  final bool singleLine;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.width,
    this.height = 48.0,
    this.autoWidth = false,
    this.padding,
    this.singleLine = false,
  });

  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.width,
    this.height = 48.0,
    this.autoWidth = false,
    this.padding,
    this.singleLine = false,
  }) : variant = AppButtonVariant.secondary;

  const AppButton.destructive({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.width,
    this.height = 48.0,
    this.autoWidth = false,
    this.padding,
    this.singleLine = false,
  }) : variant = AppButtonVariant.destructive;

  const AppButton.text({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.width,
    this.height = 48.0,
    this.autoWidth = false,
    this.padding,
    this.singleLine = false,
  }) : variant = AppButtonVariant.text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Color bg;
    Color fg;

    switch (variant) {
      case AppButtonVariant.primary:
        bg = t.inkPrimary;
        fg = t.onInkPrimary;
        break;
      case AppButtonVariant.secondary:
        bg = t.surfaceSubtle;
        fg = t.textPrimary;
        break;
      case AppButtonVariant.destructive:
        bg = t.dangerSoft;
        fg = t.danger;
        break;
      case AppButtonVariant.text:
        bg = Colors.transparent;
        fg = t.accent;
        break;
    }

    if (onPressed == null && !loading) {
      bg = variant == AppButtonVariant.text ? Colors.transparent : t.surfaceSubtle;
      fg = t.textMuted;
    }

    final isCompact = height < 44.0;
    final effectivePadding = padding ??
        (isCompact
            ? const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 6)
            : const EdgeInsetsDirectional.symmetric(horizontal: 18, vertical: 10));
    final iconSize = isCompact ? 16.0 : 18.0;
    final iconGap = isCompact ? 6.0 : 8.0;
    final textStyle = (isCompact
            ? AppText.label.copyWith(fontSize: 12.5)
            : AppText.bodyBold)
        .copyWith(color: fg);

    final labelWidget = singleLine
        ? FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: textStyle,
              softWrap: false,
              maxLines: 1,
              textAlign: TextAlign.center,
            ),
          )
        : Text(
            label,
            style: textStyle,
            softWrap: true,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          );

    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (loading) ...[
          SizedBox(
            width: iconSize,
            height: iconSize,
            child: CircularProgressIndicator(strokeWidth: 2.0, color: fg),
          ),
          SizedBox(width: iconGap),
        ] else if (icon != null) ...[
          Icon(icon, size: iconSize, color: fg),
          SizedBox(width: iconGap),
        ],
        Flexible(child: labelWidget),
      ],
    );

    final effectiveWidth = autoWidth
        ? null
        : (width ?? (variant == AppButtonVariant.text ? null : double.infinity));

    final isEnabled = !loading && onPressed != null;

    final visual = PressScale(
      enabled: isEnabled,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: InkWell(
          onTap: isEnabled
              ? () {
                  AppHaptics.light();
                  onPressed!();
                }
              : null,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Container(
            width: effectiveWidth,
            constraints: BoxConstraints(minHeight: height),
            padding: effectivePadding,
            alignment: autoWidth ? null : Alignment.center,
            child: content,
          ),
        ),
      ),
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTouch, minWidth: AppSpacing.minTouch),
      child: Center(
        widthFactor: effectiveWidth == null ? 1.0 : null,
        heightFactor: 1.0,
        child: visual,
      ),
    );
  }
}

enum AppButtonVariant { primary, secondary, destructive, text }
