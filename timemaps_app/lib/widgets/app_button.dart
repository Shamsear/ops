import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum AppButtonVariant { primary, secondary, destructive, text }

/// Flat Swiss button with >= 48dp touch target and ellipsis (never FittedBox shrinking).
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
  }) : variant = AppButtonVariant.text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Color bg;
    Color fg;
    BorderSide border = BorderSide.none;

    switch (variant) {
      case AppButtonVariant.primary:
        bg = t.inkPrimary;
        fg = t.onInkPrimary;
        break;
      case AppButtonVariant.secondary:
        bg = t.surface;
        fg = t.textPrimary;
        border = BorderSide(color: t.borderSubtle, width: 1.0);
        break;
      case AppButtonVariant.destructive:
        bg = t.dangerSoft;
        fg = t.danger;
        border = BorderSide(color: t.statusBorder(t.danger), width: 1.0);
        break;
      case AppButtonVariant.text:
        bg = Colors.transparent;
        fg = t.accent;
        break;
    }

    if (onPressed == null && !loading) {
      bg = variant == AppButtonVariant.text ? Colors.transparent : t.surfaceSubtle;
      fg = t.textMuted;
      border = variant == AppButtonVariant.secondary
          ? BorderSide(color: t.borderSubtle, width: 1.0)
          : BorderSide.none;
    }

    final isCompact = height < 44.0;
    final effectivePadding = padding ??
        (isCompact
            ? const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 0)
            : const EdgeInsetsDirectional.symmetric(horizontal: 16, vertical: 0));
    final iconSize = isCompact ? 16.0 : 18.0;
    final iconGap = isCompact ? 6.0 : AppSpacing.sm;
    final textStyle = (isCompact
            ? AppText.label.copyWith(fontSize: 12.5)
            : AppText.bodyBold)
        .copyWith(color: fg);

    final labelWidget = Text(
      label,
      style: textStyle,
      maxLines: 1,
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
        autoWidth ? labelWidget : Flexible(child: labelWidget),
      ],
    );

    final effectiveWidth = autoWidth
        ? null
        : (width ?? (variant == AppButtonVariant.text ? null : double.infinity));

    final buttonVisual = Container(
      width: effectiveWidth,
      constraints: BoxConstraints(minHeight: height),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: border != BorderSide.none ? Border.fromBorderSide(border) : null,
      ),
      padding: effectivePadding,
      alignment: autoWidth ? null : Alignment.center,
      child: content,
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTouch, minWidth: AppSpacing.minTouch),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: loading ? null : onPressed,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Center(
            widthFactor: effectiveWidth == null ? 1.0 : null,
            heightFactor: 1.0,
            child: buttonVisual,
          ),
        ),
      ),
    );
  }
}
