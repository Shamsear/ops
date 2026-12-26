import 'package:flutter/material.dart';
import '../screens/create_badge_page.dart';
import '../screens/create_collection_page.dart';
import '../screens/create_drop_page.dart';
import '../screens/create_project_page.dart';
import '../screens/create_promoter_page.dart';
import '../screens/create_schedule_page.dart';
import '../screens/create_store_page.dart';
import '../screens/operations_menu_page.dart';
import '../screens/promoter_audit_page.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';

Future<bool?> showQuickCreateSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => const _QuickCreateSheet(),
  );
}

class _QuickCreateSheet extends StatelessWidget {
  const _QuickCreateSheet();

  Future<void> _open(BuildContext context, Widget page) async {
    final navigator = Navigator.of(context);
    final res = await navigator.push<dynamic>(
      MaterialPageRoute(builder: (_) => page),
    );
    if (res == true && context.mounted) {
      navigator.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: t.borderStrong,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Create or dispatch',
                    style: AppText.titleLarge.copyWith(color: t.textPrimary),
                  ),
                ),
                TextButton(
                  onPressed: () => _open(context, const OperationsMenuPage()),
                  child: const Text('All operations'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final actions = [
                  (Icons.event_available_rounded, t.accent, 'Batch shifts', 'Multi-day store roster', const CreateSchedulePage()),
                  (Icons.local_shipping_rounded, t.warning, 'Morning drop', 'Stands, rollups & stock', const CreateDropPage()),
                  (Icons.repeat_rounded, t.accent, 'Collection', 'Teardown & return', const CreateCollectionPage()),
                  (Icons.badge_rounded, t.success, 'Badge pass', 'Security gate permit', const CreateBadgePage()),
                  (Icons.star_rounded, t.warning, 'Promoter audit', 'Grooming & pitch score', const PromoterAuditPage()),
                  (Icons.campaign_rounded, t.accent, 'New campaign', 'Brand activation', const CreateProjectPage()),
                  (Icons.storefront_rounded, t.success, 'New store', 'Register UAE branch', const CreateStorePage()),
                  (Icons.person_add_rounded, t.textPrimary, 'New promoter', 'Add field staff', const CreatePromoterPage()),
                ];

                if (constraints.maxWidth < 310 || textScale >= 1.35) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final a in actions) ...[
                        _SheetActionTile(
                          icon: a.$1,
                          color: a.$2,
                          title: a.$3,
                          subtitle: a.$4,
                          onTap: () => _open(context, a.$5),
                        ),
                      ],
                    ],
                  );
                }

                final rows = <Widget>[];
                for (int i = 0; i < actions.length; i += 2) {
                  if (rows.isNotEmpty) rows.add(const SizedBox(height: 10));
                  final left = actions[i];
                  final right = i + 1 < actions.length ? actions[i + 1] : null;
                  rows.add(
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _BentoSheetCard(
                              icon: left.$1,
                              color: left.$2,
                              title: left.$3,
                              subtitle: left.$4,
                              onTap: () => _open(context, left.$5),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: right != null
                                ? _BentoSheetCard(
                                    icon: right.$1,
                                    color: right.$2,
                                    title: right.$3,
                                    subtitle: right.$4,
                                    onTap: () => _open(context, right.$5),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BentoSheetCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _BentoSheetCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return PressScale(
      scale: 0.96,
      child: Material(
        color: t.surfaceSubtle,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            AppHaptics.light();
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: t.cardHairline, width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconBox(icon: icon, color: color, size: 38, iconSize: 19),
                const SizedBox(height: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.bodyBold.copyWith(color: t.textPrimary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppText.caption.copyWith(color: t.textMuted, fontSize: 11.5),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SheetActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(vertical: 10, horizontal: 6),
          child: Row(
            children: [
              IconBox(icon: icon, color: color, size: 40, iconSize: 20),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.bodyBold.copyWith(color: t.textPrimary),
                      softWrap: true,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: AppText.caption.copyWith(color: t.textMuted),
                      softWrap: true,
                    ),
                  ],
                ),
              ),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 20,
                color: t.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
