import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Quiet Swiss section header (no mandatory icon box or uppercase eyebrow kicker).
class SectionHeader extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;
  final String? microLabel;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final double bottomGap;

  const SectionHeader({
    super.key,
    this.icon,
    this.iconColor,
    this.microLabel,
    required this.title,
    this.subtitle,
    this.trailing,
    this.bottomGap = AppSpacing.md,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final effectiveSubtitle = subtitle;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppText.title.copyWith(color: t.textPrimary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (effectiveSubtitle != null && effectiveSubtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      effectiveSubtitle,
                      style: AppText.caption.copyWith(color: t.textMuted),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing!,
            ],
          ],
        ),
        if (bottomGap > 0) SizedBox(height: bottomGap),
      ],
    );
  }
}
