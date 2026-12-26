import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import 'app_button.dart';

/// Modern borderless multi-date calendar grid with soft tinted peak days and rounded selections.
class BatchCalendarGrid extends StatelessWidget {
  final DateTime currentMonth;
  final Set<String> selectedDates;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime> onToggleDate;
  final VoidCallback onSelectPeakWeekend;
  final VoidCallback onSelectAllMonth;
  final VoidCallback onClear;

  const BatchCalendarGrid({
    super.key,
    required this.currentMonth,
    required this.selectedDates,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onToggleDate,
    required this.onSelectPeakWeekend,
    required this.onSelectAllMonth,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cellHeight = textScale > 1.2 ? 48.0 : 44.0;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final firstDayOfMonth = DateTime(currentMonth.year, currentMonth.month, 1);
    final daysInMonth = DateTime(currentMonth.year, currentMonth.month + 1, 0).day;
    final startingWeekday = firstDayOfMonth.weekday;
    final totalCells = ((startingWeekday - 1) + daysInMonth <= 35) ? 35 : 42;
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: t.surfaceSubtle,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Row(
            children: [
              IconButton(
                icon: Icon(
                  isRtl ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
                  size: 22,
                  color: t.textPrimary,
                ),
                tooltip: 'Previous month',
                onPressed: onPreviousMonth,
              ),
              Expanded(
                child: Text(
                  DateFormat('MMMM yyyy').format(currentMonth),
                  style: AppText.title.copyWith(color: t.textPrimary),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: Icon(
                  isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                  size: 22,
                  color: t.textPrimary,
                ),
                tooltip: 'Next month',
                onPressed: onNextMonth,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (int i = 0; i < weekdays.length; i++)
              Expanded(
                child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        weekdays[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          fontSize: 11.5,
                          color: i >= 3 ? t.accent : t.textMuted,
                          fontWeight: i >= 3 ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i >= 3 ? t.accent : Colors.transparent,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
            mainAxisExtent: cellHeight,
          ),
          itemCount: totalCells,
          itemBuilder: (context, index) {
            final dayOffset = index - (startingWeekday - 1);
            if (dayOffset < 0 || dayOffset >= daysInMonth) {
              return const SizedBox.shrink();
            }

            final day = dayOffset + 1;
            final date = DateTime(currentMonth.year, currentMonth.month, day);
            final dateStr = DateFormat('yyyy-MM-dd').format(date);
            final isSelected = selectedDates.contains(dateStr);
            final isToday = dateStr == todayStr;
            final isPeak = date.weekday >= DateTime.thursday;

            return Semantics(
              button: true,
              selected: isSelected,
              label: DateFormat('EEEE d MMMM').format(date),
              child: InkWell(
                onTap: () => onToggleDate(date),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: appMotionDuration(context, 130),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? t.inkPrimary
                        : (isPeak ? t.surfaceSubtle : Colors.transparent),
                    borderRadius: BorderRadius.circular(12),
                    border: !isSelected && isToday
                        ? Border.all(color: t.accent, width: 1.5)
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$day',
                    style: AppText.mono.copyWith(
                      fontSize: 13.0,
                      fontWeight: isSelected || isToday ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? t.onInkPrimary
                          : (isToday ? t.accent : t.textPrimary),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            AppButton.secondary(
              label: 'Peak Thu–Sun',
              height: 36,
              autoWidth: true,
              onPressed: onSelectPeakWeekend,
            ),
            AppButton.secondary(
              label: 'All days',
              height: 36,
              autoWidth: true,
              onPressed: onSelectAllMonth,
            ),
            AppButton.destructive(
              label: 'Clear',
              height: 36,
              autoWidth: true,
              onPressed: selectedDates.isEmpty ? null : onClear,
            ),
          ],
        ),
      ],
    );
  }
}
