import 'package:flutter/material.dart';
import '../screens/login_screen.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import 'app_button.dart';
import 'initials_avatar.dart';
import 'status_badge.dart';

/// Shared sign-out confirmation helper that clears session state and resets the nav stack.
Future<void> confirmAndSignOut(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Sign out?'),
      content: const Text('You will need to sign in again to access operations.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: ctx.tokens.danger),
          child: const Text('Sign out'),
        ),
      ],
    ),
  );

  if (confirmed == true && context.mounted) {
    ApiService.currentUser = null;
    ApiService.authToken = null;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }
}

void showOperatorProfileSheet(BuildContext context) {
  final user = ApiService.currentUser;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      final t = ctx.tokens;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: t.borderStrong,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                ),
              ),
              Row(
                children: [
                  InitialsAvatar(
                    name: user?.name ?? 'Operations Director',
                    size: 44,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'Operator',
                          style: AppText.titleLarge.copyWith(color: t.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? 'Not signed in',
                          style: AppText.bodySmall.copyWith(color: t.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        StatusBadge(
                          label: formatRoleLabel(user?.role ?? 'OPS_ADMIN'),
                          variant: StatusVariant.info,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(height: 1, color: t.borderSubtle),
              const SizedBox(height: 16),
              Text(
                'Appearance',
                style: AppText.label.copyWith(color: t.textSecondary),
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<ThemeMode>(
                valueListenable: appThemeMode,
                builder: (context, mode, _) {
                  return SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                        icon: Icon(Icons.brightness_auto_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode_outlined, size: 16),
                      ),
                    ],
                    selected: {mode},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) {
                      if (selection.isNotEmpty) {
                        appThemeMode.value = selection.first;
                      }
                    },
                  );
                },
              ),
              const SizedBox(height: 20),
              AppButton.secondary(
                label: 'Switch account',
                icon: Icons.switch_account_outlined,
                onPressed: () {
                  Navigator.pop(ctx);
                  ApiService.currentUser = null;
                  ApiService.authToken = null;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (_) => false,
                  );
                },
              ),
              const SizedBox(height: 8),
              AppButton.destructive(
                label: 'Sign out',
                icon: Icons.logout_rounded,
                onPressed: () {
                  Navigator.pop(ctx);
                  confirmAndSignOut(context);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

class OperatorHeaderButton extends StatelessWidget {
  const OperatorHeaderButton({super.key});

  @override
  Widget build(BuildContext context) {
    final user = ApiService.currentUser;
    final name = user?.name ?? 'Operator';

    return IconButton(
      tooltip: user != null ? 'Account ($name)' : 'Operator login',
      onPressed: () {
        if (user != null) {
          showOperatorProfileSheet(context);
        } else {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
        }
      },
      icon: InitialsAvatar(name: name, size: 30),
    );
  }
}
