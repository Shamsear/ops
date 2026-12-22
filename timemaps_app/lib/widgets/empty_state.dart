import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  const EmptyState.error({
    super.key,
    this.title = 'Could not load data',
    required String message,
    required VoidCallback onRetry,
  })  : icon = Icons.error_outline_rounded,
        description = message,
        actionLabel = 'Retry',
        onAction = onRetry,
        isError = true;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isError ? t.dangerSoft : t.surfaceSubtle,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 26,
                color: isError ? t.danger : t.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              style: AppText.title.copyWith(color: t.textPrimary),
              textAlign: TextAlign.center,
              softWrap: true,
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                description,
                style: AppText.bodySmall.copyWith(color: t.textSecondary),
                textAlign: TextAlign.center,
                softWrap: true,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AppButton.secondary(
                label: actionLabel!,
                onPressed: onAction,
                autoWidth: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
