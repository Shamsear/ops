import 'package:flutter/material.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';

/// Smooth borderless capsule filter chip with >= 48dp touch area.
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
      child: PressScale(
        scale: 0.94,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              AppHaptics.tick();
              onTap();
            },
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
              child: Center(
                widthFactor: 1.0,
                child: AnimatedContainer(
                  duration: appMotionDuration(context, 180),
                  curve: AppMotion.easeOutStrong,
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: isSelected ? t.inkPrimary : t.surface,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    border: Border.all(
                      color: isSelected ? Colors.transparent : t.cardHairline,
                      width: 0.8,
                    ),
                    boxShadow: isSelected ? const <BoxShadow>[] : t.cardShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label.copyWith(
                            color: isSelected ? t.onInkPrimary : t.textSecondary,
                          ),
                        ),
                      ),
                      if (count != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          '$count',
                          maxLines: 1,
                          style: AppText.mono.copyWith(
                            fontSize: 11.5,
                            color: isSelected ? t.onInkPrimary.withValues(alpha: 0.8) : t.textMuted,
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
      ),
    );
  }
}
