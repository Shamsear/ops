import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Monochrome warm-stone initials badge (eliminates noisy per-retailer rainbow hues).
class InitialsAvatar extends StatelessWidget {
  final String name;
  final double size;
  final Color? foregroundColor;
  final Color? backgroundColor;

  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = 36.0,
    this.foregroundColor,
    this.backgroundColor,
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
    final bg = backgroundColor ?? t.surfaceSubtle;
    final fg = foregroundColor ?? t.textSecondary;
    final fontSize = (size * 0.36).clamp(11.0, 20.0);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: t.borderSubtle, width: 1.0),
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
