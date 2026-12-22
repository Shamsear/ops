import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'create_badge_page.dart';
import 'create_collection_page.dart';
import 'create_drop_page.dart';
import 'create_project_page.dart';
import 'create_promoter_page.dart';
import 'create_schedule_page.dart';
import 'create_store_page.dart';
import 'promoter_audit_page.dart';

class OperationsMenuPage extends StatelessWidget {
  const OperationsMenuPage({super.key});

  Future<void> _open(BuildContext context, Widget Function() builder) async {
    final res = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(builder: (_) => builder()),
    );
    if (res == true && context.mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScreenScaffold(
      bottomClearance: false,
      leading: const BackButton(),
      title: 'Operations',
      subtitle: 'Dispatch, scheduling, and master data',
      actions: const [
        OperatorHeaderButton(),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(
            title: 'Field logistics',
            bottomGap: 8,
          ),
          AppCard.grouped(
            children: [
              _MenuRow(
                icon: Icons.local_shipping_outlined,
                title: 'Assign Morning Drop-off',
                subtitle: 'Schedule stand, rollup, and stock delivery to venue',
                onTap: () => _open(context, () => const CreateDropPage()),
              ),
              _MenuRow(
                icon: Icons.repeat_rounded,
                title: 'Assign Return Collection',
                subtitle: 'Retrieve promotional fixtures and excess stock post-campaign',
                onTap: () => _open(context, () => const CreateCollectionPage()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sectionGap),
          const SectionHeader(
            title: 'Scheduling and compliance',
            bottomGap: 8,
          ),
          AppCard.grouped(
            children: [
              _MenuRow(
                icon: Icons.calendar_month_outlined,
                title: 'Batch Shift Scheduler',
                subtitle: 'Generate multi-day shifts across UAE stores',
                onTap: () => _open(context, () => const CreateSchedulePage()),
              ),
              _MenuRow(
                icon: Icons.badge_outlined,
                title: 'Security Badge & Gate Pass',
                subtitle: 'Apply for hypermarket security entry permits',
                onTap: () => _open(context, () => const CreateBadgePage()),
              ),
              _MenuRow(
                icon: Icons.rate_review_outlined,
                title: 'Promoter Audit Scorecard',
                subtitle: 'On-site evaluation for grooming, pitch, and hygiene',
                onTap: () => _open(context, () => const PromoterAuditPage()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sectionGap),
          const SectionHeader(
            title: 'Master data',
            bottomGap: 8,
          ),
          AppCard.grouped(
            children: [
              _MenuRow(
                icon: Icons.campaign_outlined,
                title: 'New Campaign Project',
                subtitle: 'Create a brand roadshow or activation',
                onTap: () => _open(context, () => const CreateProjectPage()),
              ),
              _MenuRow(
                icon: Icons.storefront_outlined,
                title: 'New Store Location',
                subtitle: 'Register a hypermarket branch with customer code',
                onTap: () => _open(context, () => const CreateStorePage()),
              ),
              _MenuRow(
                icon: Icons.person_add_outlined,
                title: 'Register Field Promoter',
                subtitle: 'Add promoter identity, phone, and nationality',
                onTap: () => _open(context, () => const CreatePromoterPage()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 20, color: t.textSecondary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppText.bodyBold.copyWith(color: t.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppText.caption.copyWith(color: t.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: t.borderStrong, size: 20),
          ],
        ),
      ),
    );
  }
}
