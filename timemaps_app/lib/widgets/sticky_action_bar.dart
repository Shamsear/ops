import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';

/// Modern borderless bottom action bar with soft upward shadow.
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
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(top: BorderSide(color: t.borderSubtle, width: 0.8)),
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
              style: AppText.caption.copyWith(color: t.textSecondary),
              textAlign: TextAlign.center,
              softWrap: true,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (secondaryLabel != null)
            LayoutBuilder(
              builder: (context, constraints) {
                final secondaryBtn = AppButton.secondary(
                  label: secondaryLabel!,
                  onPressed: onSecondaryPressed,
                  icon: secondaryIcon,
                );
                final primaryBtn = AppButton(
                  label: primaryLabel,
                  onPressed: onPrimaryPressed,
                  loading: primaryLoading,
                  icon: primaryIcon,
                );
                if (constraints.maxWidth < 340 && textScale >= 1.3) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      primaryBtn,
                      const SizedBox(height: AppSpacing.sm),
                      secondaryBtn,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(flex: 2, child: secondaryBtn),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(flex: 3, child: primaryBtn),
                  ],
                );
              },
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
