import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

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
                    softWrap: true,
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: AppText.caption.copyWith(color: t.textMuted),
                      softWrap: true,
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
