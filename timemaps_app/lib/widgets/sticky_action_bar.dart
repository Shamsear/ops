import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';

/// Flat Swiss bottom action bar with 1px top hairline and safe-area padding.
class StickyActionBar extends StatelessWidget {
  final String? summaryText;
  final String primaryLabel;
  final VoidCallback? onPrimaryPressed;
  final bool primaryLoading;
  final IconData? primaryIcon;

  final String? secondaryLabel;
  final VoidCallback? onSecondaryPressed;
  final IconData? secondaryIcon;

  const StickyActionBar({
    super.key,
    this.summaryText,
    required this.primaryLabel,
    required this.onPrimaryPressed,
    this.primaryLoading = false,
    this.primaryIcon,
    this.secondaryLabel,
    this.onSecondaryPressed,
    this.secondaryIcon,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(top: BorderSide(color: t.borderSubtle, width: 1.0)),
      ),
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.screenH,
        AppSpacing.md,
        AppSpacing.screenH,
        AppSpacing.md + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (summaryText != null) ...[
            Text(
              summaryText!,
              style: AppText.caption.copyWith(color: t.textMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (secondaryLabel != null)
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AppButton.secondary(
                    label: secondaryLabel!,
                    onPressed: onSecondaryPressed,
                    icon: secondaryIcon,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 3,
                  child: AppButton(
                    label: primaryLabel,
                    onPressed: onPrimaryPressed,
                    loading: primaryLoading,
                    icon: primaryIcon,
                  ),
                ),
              ],
            )
          else
            AppButton(
              label: primaryLabel,
              onPressed: onPrimaryPressed,
              loading: primaryLoading,
              icon: primaryIcon,
            ),
        ],
      ),
    );
  }
}
