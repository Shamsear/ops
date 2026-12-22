import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import 'app_button.dart';

/// Multi-date Swiss calendar grid extracted from CreateSchedulePage.
/// Supports 44-48dp day tap targets, today ring, peak Thu-Sun indicator, and tabular digits.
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
    final now = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    final firstDayOfMonth = DateTime(currentMonth.year, currentMonth.month, 1);
    final daysInMonth = DateTime(currentMonth.year, currentMonth.month + 1, 0).day;
    final startingWeekday = firstDayOfMonth.weekday;
    final totalCells = ((startingWeekday - 1) + daysInMonth <= 35) ? 35 : 42;

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Month switcher
        Container(
          decoration: BoxDecoration(
            color: t.surfaceSubtle,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: t.borderSubtle),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: Icon(Icons.chevron_left_rounded, size: 22, color: t.textPrimary),
                tooltip: 'Previous month',
                onPressed: onPreviousMonth,
              ),
              Text(
                DateFormat('MMMM yyyy').format(currentMonth),
                style: AppText.title.copyWith(color: t.textPrimary),
              ),
              IconButton(
                icon: Icon(Icons.chevron_right_rounded, size: 22, color: t.textPrimary),
                tooltip: 'Next month',
                onPressed: onNextMonth,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Weekday labels
        Row(
          children: [
            for (int i = 0; i < weekdays.length; i++)
              Expanded(
                child: Column(
                  children: [
                    Text(
                      weekdays[i],
                      style: AppText.overline.copyWith(
                        letterSpacing: 0,
                        color: i >= 3 ? t.accent : t.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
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

        // Day cells
        GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
            childAspectRatio: 1.0,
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
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: AnimatedContainer(
                  duration: appMotionDuration(context, 120),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? t.inkPrimary
                        : (isPeak ? t.surfaceSubtle : t.surface),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(
                      color: isSelected
                          ? t.inkPrimary
                          : (isToday ? t.accent : t.borderSubtle),
                      width: isSelected || isToday ? 1.5 : 1.0,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$day',
                    style: AppText.mono.copyWith(
                      fontSize: 12.5,
                      fontWeight: isSelected || isToday ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected ? t.onInkPrimary : t.textPrimary,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),

        // Quick-select row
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
