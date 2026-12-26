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
            const SizedBox(height: 10),
            _SheetGroupLabel(text: 'Dispatch & roster'),
            const SizedBox(height: 6),
            _SheetActionTile(
              icon: Icons.event_available_rounded,
              color: t.accent,
              title: 'Batch shift scheduler',
              subtitle: 'Assign multi-day shifts to a store',
              onTap: () => _open(context, const CreateSchedulePage()),
            ),
            _SheetActionTile(
              icon: Icons.local_shipping_rounded,
              color: t.warning,
              title: 'Morning drop-off',
              subtitle: 'Send stands, rollups, and stock',
              onTap: () => _open(context, const CreateDropPage()),
            ),
            _SheetActionTile(
              icon: Icons.repeat_rounded,
              color: t.accent,
              title: 'Return collection',
              subtitle: 'Schedule teardown and pickup',
              onTap: () => _open(context, const CreateCollectionPage()),
            ),
            const SizedBox(height: 14),
            _SheetGroupLabel(text: 'Access & quality'),
            const SizedBox(height: 6),
            _SheetActionTile(
              icon: Icons.badge_rounded,
              color: t.success,
              title: 'Store badge pass',
              subtitle: 'Submit security clearance application',
              onTap: () => _open(context, const CreateBadgePage()),
            ),
            _SheetActionTile(
              icon: Icons.star_rounded,
              color: t.warning,
              title: 'Promoter audit',
              subtitle: 'Score grooming, pitch, and stand hygiene',
              onTap: () => _open(context, const PromoterAuditPage()),
            ),
            const SizedBox(height: 14),
            _SheetGroupLabel(text: 'Master data'),
            const SizedBox(height: 6),
            _SheetActionTile(
              icon: Icons.campaign_rounded,
              color: t.accent,
              title: 'New campaign',
              subtitle: 'Add a client activation roadshow',
              onTap: () => _open(context, const CreateProjectPage()),
            ),
            _SheetActionTile(
              icon: Icons.storefront_rounded,
              color: t.success,
              title: 'New store',
              subtitle: 'Register a hypermarket branch',
              onTap: () => _open(context, const CreateStorePage()),
            ),
            _SheetActionTile(
              icon: Icons.person_add_rounded,
              color: t.textPrimary,
              title: 'Register promoter',
              subtitle: 'Add field staff to the roster',
              onTap: () => _open(context, const CreatePromoterPage()),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetGroupLabel extends StatelessWidget {
  final String text;
  const _SheetGroupLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 6),
      child: Text(text, style: AppText.label.copyWith(color: t.textMuted)),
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
