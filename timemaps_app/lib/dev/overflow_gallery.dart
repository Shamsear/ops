import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

/// Development gallery for stress-testing Swiss components against overflow
/// across 320px-840px, Light/Dark modes, 1.0x-1.5x text scale, and RTL.
class OverflowGalleryScreen extends StatelessWidget {
  const OverflowGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const Scaffold(body: Center(child: Text('Debug only')));
    }

    final t = context.tokens;

    return AppScreenScaffold(
      title: 'UI Component Gallery',
      subtitle: 'Responsive Layout & Contrast Stress Tests',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: 'Status badges', bottomGap: 8),
          AppCard(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: const [
                StatusBadge(label: 'Active', variant: StatusVariant.success, showDot: true),
                StatusBadge(
                  label: 'Pending security clearance at Dubai Mall',
                  variant: StatusVariant.warning,
                  showDot: true,
                  maxWidth: 180,
                ),
                StatusBadge(label: 'Rejected', variant: StatusVariant.danger, showDot: true),
                StatusBadge(label: 'Scheduled', variant: StatusVariant.info),
                StatusBadge(label: 'Neutral', variant: StatusVariant.neutral),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sectionGap),
          const SectionHeader(title: 'KPI strip', bottomGap: 8),
          KpiStrip(
            items: [
              const KpiStripItem(label: 'Stores', value: '74'),
              const KpiStripItem(label: 'Staff', value: '142'),
              KpiStripItem(label: 'Drops', value: '6', valueColor: t.warning),
              KpiStripItem(label: 'Collect', value: '2', valueColor: t.accent, isSelected: true),
            ],
          ),
          const SizedBox(height: AppSpacing.sectionGap),
          const SectionHeader(title: 'Long strings', bottomGap: 8),
          AppCard(
            child: Row(
              children: [
                const InitialsAvatar(
                  name: 'MARKANDSAVE HYPERMARKET SPS LLC-BR3 AL TALAH',
                  size: 38,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MARKANDSAVE HYPERMARKET SPS LLC-BR3 AL TALAH AJMAN INDUSTRIAL AREA',
                        style: AppText.bodyBold.copyWith(color: t.textPrimary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'MarkAndSave · Ajman · North Hub',
                        style: AppText.caption.copyWith(color: t.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const StatusBadge(label: 'Approved', variant: StatusVariant.success, showDot: true),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sectionGap),
          const SectionHeader(title: 'Form controls', bottomGap: 8),
          AppCard(
            child: Column(
              children: [
                const AppTextField(
                  label: 'Store location name',
                  hint: 'e.g. Lulu Hypermarket Al Barsha',
                ),
                const SizedBox(height: AppSpacing.md),
                AppDateField(
                  label: 'Scheduled shift date',
                  value: DateTime(2026, 12, 22),
                  onChanged: (_) {},
                ),
                const SizedBox(height: AppSpacing.md),
                SearchableSelectField<String>(
                  label: 'Promoter',
                  value: 'Sony Mathew',
                  options: const [
                    SearchableOption(
                      value: 'Sony Mathew',
                      label: 'Sony Mathew',
                      subtitle: '+971 50 111 2233 · Promoter',
                    ),
                    SearchableOption(
                      value: 'Prachi Sharma',
                      label: 'Prachi Sharma',
                      subtitle: '+971 50 222 3344 · Promoter',
                    ),
                  ],
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sectionGap),
          const SectionHeader(title: 'Buttons and skeletons', bottomGap: 8),
          Row(
            children: [
              Expanded(
                child: AppButton.secondary(
                  label: 'Cancel action',
                  onPressed: () {},
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Save changes to UAE database',
                  onPressed: () {},
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const AppSkeletonList(count: 2),
        ],
      ),
    );
  }
}
