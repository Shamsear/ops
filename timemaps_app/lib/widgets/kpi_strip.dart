import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class KpiStripItem {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isSelected;
  final VoidCallback? onTap;

  const KpiStripItem({
    required this.label,
    required this.value,
    this.valueColor,
    this.isSelected = false,
    this.onTap,
  });
}

/// Compact Swiss hairline metric strip. Renders 1 horizontal row on standard phones
/// and gracefully wraps to a 2-column hairline grid when narrow or at large text scales.
class KpiStrip extends StatelessWidget {
  final List<KpiStripItem> items;

  const KpiStrip({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: t.borderSubtle, width: 1.0),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useGrid = items.length == 4 && (constraints.maxWidth < 330 || textScale >= 1.35);
          if (useGrid) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _buildCell(context, items[0], t)),
                      VerticalDivider(width: 1, thickness: 1, color: t.borderSubtle),
                      Expanded(child: _buildCell(context, items[1], t)),
                    ],
                  ),
                ),
                Divider(height: 1, thickness: 1, color: t.borderSubtle),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _buildCell(context, items[2], t)),
                      VerticalDivider(width: 1, thickness: 1, color: t.borderSubtle),
                      Expanded(child: _buildCell(context, items[3], t)),
                    ],
                  ),
                ),
              ],
            );
          }

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  if (i > 0) VerticalDivider(width: 1, thickness: 1, color: t.borderSubtle),
                  Expanded(child: _buildCell(context, items[i], t)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCell(BuildContext context, KpiStripItem item, AppTokens t) {
    final content = Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 8),
      color: item.isSelected ? t.accentSoft : Colors.transparent,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            item.value,
            style: AppText.display.copyWith(
              fontSize: 18,
              color: item.isSelected ? t.accent : (item.valueColor ?? t.textPrimary),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            item.label,
            style: AppText.caption.copyWith(
              color: item.isSelected ? t.accent : t.textMuted,
              fontWeight: item.isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    if (item.onTap == null) return content;

    return Semantics(
      button: true,
      selected: item.isSelected,
      label: '${item.label}: ${item.value}',
      child: InkWell(
        onTap: item.onTap,
        child: content,
      ),
    );
  }
}
