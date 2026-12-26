import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';

/// Modern borderless KPI tile (>= 11.5sp text, zero truncation, RTL-safe).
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
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 12),
        color: isSelected ? t.accentSoft : t.surface,
        isFlat: isSelected,
        border: isSelected ? BorderSide(color: t.accent.withValues(alpha: 0.35), width: 1.5) : null,
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: (isSelected ? t.accent : fgIcon).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: isSelected ? t.accent : fgIcon),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    style: AppText.display.copyWith(fontSize: 20, color: t.textPrimary),
                  ),
                  Text(
                    label,
                    style: AppText.caption.copyWith(color: t.textSecondary),
                    softWrap: true,
                  ),
                ],
              ),
            ),
            if (delta != null) ...[
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  delta!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.mono.copyWith(
                    fontSize: 11.5,
                    color: (isPositive ?? true) ? t.success : t.danger,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 12),
      color: isSelected ? t.accentSoft : t.surface,
      isFlat: isSelected,
      border: isSelected ? BorderSide(color: t.accent.withValues(alpha: 0.35), width: 1.5) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: (isSelected ? t.accent : fgIcon).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 16, color: isSelected ? t.accent : fgIcon),
              ),
              if (delta != null) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    delta!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.mono.copyWith(
                      fontSize: 11.5,
                      color: (isPositive ?? true) ? t.success : t.danger,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppText.display.copyWith(fontSize: 22, color: t.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppText.caption.copyWith(color: t.textSecondary),
            softWrap: true,
          ),
        ],
      ),
    );
  }
}
