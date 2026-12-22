import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';

/// Flat Swiss KPI tile (>= 11sp text, zero FittedBox, RTL-safe).
class KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? iconColor;
  final String? delta;
  final bool? isPositive;
  final VoidCallback? onTap;
  final bool isSelected;
  final bool isHorizontal;

  const KpiTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.iconColor,
    this.delta,
    this.isPositive,
    this.onTap,
    this.isSelected = false,
    this.isHorizontal = false,
  });

  const KpiTile.horizontal({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.iconColor,
    this.delta,
    this.isPositive,
    this.onTap,
    this.isSelected = false,
  }) : isHorizontal = true;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fgIcon = iconColor ?? t.textSecondary;

    if (isHorizontal) {
      return AppCard(
        onTap: onTap,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 10),
        color: isSelected ? t.accentSoft : t.surface,
        border: BorderSide(
          color: isSelected ? t.accent : t.borderSubtle,
          width: isSelected ? 1.5 : 1.0,
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: isSelected ? t.accent : fgIcon),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    style: AppText.display.copyWith(fontSize: 18, color: t.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    label,
                    style: AppText.caption.copyWith(color: t.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (delta != null) ...[
              const SizedBox(width: 6),
              Text(
                delta!,
                style: AppText.mono.copyWith(
                  fontSize: 11.0,
                  color: (isPositive ?? true) ? t.success : t.danger,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 10),
      color: isSelected ? t.accentSoft : t.surface,
      border: BorderSide(
        color: isSelected ? t.accent : t.borderSubtle,
        width: isSelected ? 1.5 : 1.0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 16, color: isSelected ? t.accent : fgIcon),
              if (delta != null)
                Text(
                  delta!,
                  style: AppText.mono.copyWith(
                    fontSize: 11.0,
                    color: (isPositive ?? true) ? t.success : t.danger,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppText.display.copyWith(fontSize: 20, color: t.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppText.caption.copyWith(color: t.textMuted),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
