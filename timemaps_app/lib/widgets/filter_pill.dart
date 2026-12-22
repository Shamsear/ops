import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';

/// Crisp Swiss filter chip with 34dp visual body inside a 48dp minimum touch target.
class FilterPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final int? count;

  const FilterPill({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.count,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      selected: isSelected,
      label: count != null ? '$label ($count)' : label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouch, minWidth: AppSpacing.minTouch),
            child: Center(
              widthFactor: 1.0,
              child: AnimatedContainer(
                duration: appMotionDuration(context, 160),
                curve: Curves.easeOutCubic,
                constraints: const BoxConstraints(minHeight: 34),
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? t.inkPrimary : t.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: isSelected ? t.inkPrimary : t.borderSubtle,
                    width: 1.0,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: AppText.label.copyWith(
                        color: isSelected ? t.onInkPrimary : t.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (count != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '$count',
                        style: AppText.mono.copyWith(
                          fontSize: 11.0,
                          color: isSelected ? t.onInkPrimary.withOpacity(0.8) : t.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
