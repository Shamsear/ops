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

/// Opens a Swiss hairline bottom sheet containing all field creation & workflow actions.
/// Returns `true` if a launched screen reported a data change.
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
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: t.borderStrong,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
              ),
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 8),
            _SheetGroupLabel(text: 'Dispatch and roster'),
            _SheetActionTile(
              icon: Icons.event_available_outlined,
              title: 'Batch shift scheduler',
              subtitle: 'Assign multi-day shifts to a store',
              onTap: () => _open(context, const CreateSchedulePage()),
            ),
            Divider(height: 1, color: t.borderSubtle),
            _SheetActionTile(
              icon: Icons.local_shipping_outlined,
              title: 'Morning drop-off',
              subtitle: 'Send stands, rollups, and stock',
              onTap: () => _open(context, const CreateDropPage()),
            ),
            Divider(height: 1, color: t.borderSubtle),
            _SheetActionTile(
              icon: Icons.repeat_rounded,
              title: 'Return collection',
              subtitle: 'Schedule teardown and pickup',
              onTap: () => _open(context, const CreateCollectionPage()),
            ),
            const SizedBox(height: 14),
            _SheetGroupLabel(text: 'Access and quality'),
            _SheetActionTile(
              icon: Icons.badge_outlined,
              title: 'Store badge pass',
              subtitle: 'Submit security clearance application',
              onTap: () => _open(context, const CreateBadgePage()),
            ),
            Divider(height: 1, color: t.borderSubtle),
            _SheetActionTile(
              icon: Icons.rate_review_outlined,
              title: 'Promoter audit',
              subtitle: 'Score grooming, pitch, and stand hygiene',
              onTap: () => _open(context, const PromoterAuditPage()),
            ),
            const SizedBox(height: 14),
            _SheetGroupLabel(text: 'Master data'),
            _SheetActionTile(
              icon: Icons.campaign_outlined,
              title: 'New campaign',
              subtitle: 'Add a client activation roadshow',
              onTap: () => _open(context, const CreateProjectPage()),
            ),
            Divider(height: 1, color: t.borderSubtle),
            _SheetActionTile(
              icon: Icons.storefront_outlined,
              title: 'New store',
              subtitle: 'Register a hypermarket branch',
              onTap: () => _open(context, const CreateStorePage()),
            ),
            Divider(height: 1, color: t.borderSubtle),
            _SheetActionTile(
              icon: Icons.person_add_outlined,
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
      padding: const EdgeInsetsDirectional.only(bottom: 4, top: 2),
      child: Text(
        text,
        style: AppText.label.copyWith(color: t.textMuted),
      ),
    );
  }
}

class _SheetActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SheetActionTile({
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
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 20, color: t.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppText.bodyBold.copyWith(color: t.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: AppText.caption.copyWith(color: t.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: t.borderStrong),
          ],
        ),
      ),
    );
  }
}
