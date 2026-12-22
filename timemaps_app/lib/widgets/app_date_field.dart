import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class AppDateField extends StatelessWidget {
  final String? label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final String hint;
  final String? errorText;
  final DateTime? firstDate;
  final DateTime? lastDate;

  const AppDateField({
    super.key,
    this.label,
    required this.value,
    required this.onChanged,
    this.hint = 'Select date',
    this.errorText,
    this.firstDate,
    this.lastDate,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final display = value != null ? DateFormat('EEE, dd MMM yyyy').format(value!) : hint;
    final hasValue = value != null;
    final hasError = errorText != null && errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: AppText.label.copyWith(color: t.textSecondary),
          ),
          const SizedBox(height: 6),
        ],
        Material(
          color: t.surface,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: InkWell(
            onTap: () async {
              final now = DateTime.now();
              final fDate = firstDate ?? now.subtract(const Duration(days: 365));
              final lDate = lastDate ?? now.add(const Duration(days: 365 * 2));
              final initial = (value ?? now);
              final clampedInitial = initial.isBefore(fDate)
                  ? fDate
                  : (initial.isAfter(lDate) ? lDate : initial);
              final picked = await showDatePicker(
                context: context,
                initialDate: clampedInitial,
                firstDate: fDate,
                lastDate: lDate,
              );
              if (picked != null) {
                onChanged(picked);
              }
            },
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(
                  color: hasError ? t.danger : t.borderSubtle,
                  width: 1.0,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 17, color: t.textMuted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      display,
                      style: AppText.mono.copyWith(
                        fontSize: 13.0,
                        color: hasValue ? t.textPrimary : t.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down_rounded, color: t.textMuted, size: 20),
                ],
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 5),
          Text(
            errorText!,
            style: AppText.caption.copyWith(color: t.danger),
          ),
        ],
      ],
    );
  }
}
