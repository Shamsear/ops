import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class KpiStripItem {
  final String label;
  final String value;
  final Color? valueColor;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback? onTap;

  const KpiStripItem({
    required this.label,
    required this.value,
    this.valueColor,
    this.icon,
    this.isSelected = false,
    this.onTap,
  });
}

/// Spacious modern KPI grid: 2-column soft cards on phones so NO label ever truncates
/// (even at 320dp or 1.5x text scale), and 1 spacious row on tablets (>= 600dp).
class KpiStrip extends StatelessWidget {
  final List<KpiStripItem> items;

  const KpiStrip({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final wide = constraints.maxWidth >= 560 ||
            (items.length <= 3 && constraints.maxWidth >= 320 && textScale <= 1.25);
        if (wide) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: _buildTile(context, items[i])),
                ],
              ],
            ),
          );
        }

        // Spacious 2-column modern metric tiles (never truncates labels!)
        final rows = <Widget>[];
        for (int i = 0; i < items.length; i += 2) {
          if (rows.isNotEmpty) rows.add(const SizedBox(height: 10));
          final first = items[i];
          final second = (i + 1 < items.length) ? items[i + 1] : null;
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildTile(context, first)),
                  if (second != null) ...[
                    const SizedBox(width: 10),
                    Expanded(child: _buildTile(context, second)),
                  ] else
                    const Spacer(),
                ],
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: rows,
        );
      },
    );
  }

  Widget _buildTile(BuildContext context, KpiStripItem item) {
    final t = context.tokens;
    final bg = item.isSelected ? t.accentSoft : t.surface;
    final fgValue = item.isSelected ? t.accent : (item.valueColor ?? t.textPrimary);

    final content = Container(
      constraints: const BoxConstraints(minHeight: 62),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: item.isSelected ? const <BoxShadow>[] : t.cardShadow,
        border: item.isSelected
            ? Border.all(color: t.accent.withOpacity(0.35), width: 1.5)
            : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.label,
                  style: AppText.caption.copyWith(
                    color: item.isSelected ? t.accent : t.textSecondary,
                    fontWeight: item.isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                  softWrap: true,
                ),
                const SizedBox(height: 3),
                Text(
                  item.value,
                  style: AppText.display.copyWith(
                    fontSize: 22,
                    color: fgValue,
                  ),
                ),
              ],
            ),
          ),
          if (item.icon != null) ...[
            const SizedBox(width: 8),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: fgValue.withOpacity(0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(item.icon, size: 18, color: fgValue),
            ),
          ],
        ],
      ),
    );

    if (item.onTap == null) return content;

    return Semantics(
      button: true,
      selected: item.isSelected,
      label: '${item.label}: ${item.value}',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: item.onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: content,
        ),
      ),
    );
  }
}
