import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Soft modern squircle initials avatar (borderless subtle tint).
class InitialsAvatar extends StatelessWidget {
  final String name;
  final double size;
  final Color? foregroundColor;
  final Color? backgroundColor;
  final bool useBrandColor;

  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = 38.0,
    this.foregroundColor,
    this.backgroundColor,
    this.useBrandColor = false,
  });

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts[0].isEmpty) return 'IM';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final brand = useBrandColor ? AppColors.retailerColors(name, dark: isDark) : null;
    final bg = backgroundColor ?? brand?.$1 ?? t.accentSoft;
    final fg = foregroundColor ?? brand?.$2 ?? t.accent;
    final fontSize = (size * 0.36).clamp(11.5, 18.0);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.34),
        border: Border.all(
          color: fg.withValues(alpha: isDark ? 0.22 : 0.14),
          width: 0.8,
        ),
      ),
      child: Center(
        child: Text(
          _initials,
          style: AppText.label.copyWith(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}
