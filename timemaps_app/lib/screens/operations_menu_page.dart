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
import 'supervisor_monitoring_screen.dart';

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
    final t = context.tokens;

    return AppScreenScaffold(
      bottomClearance: false,
      leading: const BackButton(),
      title: 'Operations',
      subtitle: 'Dispatch, scheduling, and master data',
      actions: const [OperatorHeaderButton()],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: 'Field logistics', bottomGap: 8),
          AppCard.grouped(
            children: [
              _MenuRow(
                icon: Icons.local_shipping_rounded,
                color: t.warning,
                title: 'Assign Morning Drop-off',
                subtitle: 'Schedule stand, rollup, and stock delivery to venue',
                onTap: () => _open(context, () => const CreateDropPage()),
              ),
              _MenuRow(
                icon: Icons.repeat_rounded,
                color: t.accent,
                title: 'Assign Return Collection',
                subtitle: 'Retrieve promotional fixtures and excess stock post-campaign',
                onTap: () => _open(context, () => const CreateCollectionPage()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sectionGap),
          const SectionHeader(title: 'Scheduling & compliance', bottomGap: 8),
          AppCard.grouped(
            children: [
              _MenuRow(
                icon: Icons.calendar_month_rounded,
                color: t.accent,
                title: 'Batch Shift Scheduler',
                subtitle: 'Generate multi-day shifts across UAE stores',
                onTap: () => _open(context, () => const CreateSchedulePage()),
              ),
              _MenuRow(
                icon: Icons.badge_rounded,
                color: t.success,
                title: 'Security Badge & Gate Pass',
                subtitle: 'Apply for hypermarket security entry permits',
                onTap: () => _open(context, () => const CreateBadgePage()),
              ),
              _MenuRow(
                icon: Icons.supervisor_account_rounded,
                color: t.accent,
                title: 'Supervisor Monitoring',
                subtitle: 'Track supervisor stores, check-ins, audits, and pending tasks',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SupervisorMonitoringScreen()),
                ),
              ),
              _MenuRow(
                icon: Icons.star_rounded,
                color: t.warning,
                title: 'Promoter Audit Scorecard',
                subtitle: 'On-site evaluation for grooming, pitch, and hygiene',
                onTap: () => _open(context, () => const PromoterAuditPage()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sectionGap),
          const SectionHeader(title: 'Master data', bottomGap: 8),
          AppCard.grouped(
            children: [
              _MenuRow(
                icon: Icons.campaign_rounded,
                color: t.accent,
                title: 'New Campaign Project',
                subtitle: 'Create a brand roadshow or activation',
                onTap: () => _open(context, () => const CreateProjectPage()),
              ),
              _MenuRow(
                icon: Icons.storefront_rounded,
                color: t.success,
                title: 'New Store Location',
                subtitle: 'Register a hypermarket branch with customer code',
                onTap: () => _open(context, () => const CreateStorePage()),
              ),
              _MenuRow(
                icon: Icons.person_add_rounded,
                color: t.textPrimary,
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
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuRow({
    required this.icon,
    required this.color,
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
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            IconBox(icon: icon, color: color, size: 38, iconSize: 19),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppText.bodyBold.copyWith(color: t.textPrimary),
                    softWrap: true,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppText.caption.copyWith(color: t.textMuted),
                    softWrap: true,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? Icons.chevron_left_rounded
                  : Icons.chevron_right_rounded,
              color: t.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
