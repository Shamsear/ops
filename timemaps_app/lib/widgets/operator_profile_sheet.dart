import 'package:flutter/material.dart';
import '../screens/login_screen.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import 'app_button.dart';
import 'initials_avatar.dart';
import 'status_badge.dart';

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
    ApiService.exitPreviewMode();
    Navigator.of(context).pushAndRemoveUntil(
      fadeAuthRoute(const LoginScreen(animateEntrance: false)),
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
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: t.borderStrong,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
              ),
              Row(
                children: [
                  InitialsAvatar(name: user?.name ?? 'Operations Director', size: 48),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'Operator',
                          style: AppText.titleLarge.copyWith(color: t.textPrimary),
                          softWrap: true,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? 'Not signed in',
                          style: AppText.bodySmall.copyWith(color: t.textSecondary),
                          softWrap: true,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            StatusBadge(
                              label: formatRoleLabel(user?.role ?? 'OPS_ADMIN'),
                              variant: StatusVariant.info,
                            ),
                            if (ApiService.isPreviewMode)
                              const StatusBadge(
                                label: 'Sample preview',
                                variant: StatusVariant.warning,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text('Appearance', style: AppText.label.copyWith(color: t.textSecondary)),
              const SizedBox(height: 8),
              ValueListenableBuilder<ThemeMode>(
                valueListenable: appThemeMode,
                builder: (context, mode, _) {
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final showIcons = constraints.maxWidth >= 320 &&
                          MediaQuery.textScalerOf(context).scale(1.0) <= 1.25;
                      return SegmentedButton<ThemeMode>(
                        segments: [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: const Text('System', maxLines: 1, overflow: TextOverflow.ellipsis),
                            icon: showIcons ? const Icon(Icons.brightness_auto_rounded, size: 16) : null,
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: const Text('Light', maxLines: 1, overflow: TextOverflow.ellipsis),
                            icon: showIcons ? const Icon(Icons.light_mode_rounded, size: 16) : null,
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: const Text('Dark', maxLines: 1, overflow: TextOverflow.ellipsis),
                            icon: showIcons ? const Icon(Icons.dark_mode_rounded, size: 16) : null,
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
                  );
                },
              ),
              const SizedBox(height: 18),
              ValueListenableBuilder<bool>(
                valueListenable: appHapticsEnabled,
                builder: (context, enabled, _) {
                  return Row(
                    children: [
                      Icon(Icons.vibration_rounded, size: 19, color: t.textSecondary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tactile haptics',
                              style: AppText.bodyBold.copyWith(color: t.textPrimary),
                            ),
                            Text(
                              'Subtle feedback on tabs, sliders & ratings',
                              style: AppText.caption.copyWith(color: t.textMuted),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: enabled,
                        onChanged: (v) {
                          appHapticsEnabled.value = v;
                          if (v) AppHaptics.tick();
                        },
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              const _NotificationsPreferenceRow(),
              const SizedBox(height: 22),
              AppButton.secondary(
                label: 'Switch account',
                icon: Icons.switch_account_rounded,
                onPressed: () {
                  Navigator.pop(ctx);
                  ApiService.exitPreviewMode();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    fadeAuthRoute(const LoginScreen(animateEntrance: false)),
                    (_) => false,
                  );
                },
              ),
              const SizedBox(height: 10),
              AppButton.destructive(
                label: 'Sign out',
                icon: Icons.logout_rounded,
                onPressed: () {
                  Navigator.pop(ctx);
                  if (!context.mounted) return;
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
          Navigator.of(context).pushAndRemoveUntil(
            fadeAuthRoute(const LoginScreen(animateEntrance: false)),
            (_) => false,
          );
        }
      },
      icon: InitialsAvatar(
        name: name,
        size: 32,
        backgroundColor: context.tokens.surfaceSubtle,
        foregroundColor: context.tokens.textPrimary,
      ),
    );
  }
}

class _NotificationsPreferenceRow extends StatefulWidget {
  const _NotificationsPreferenceRow();

  @override
  State<_NotificationsPreferenceRow> createState() => _NotificationsPreferenceRowState();
}

class _NotificationsPreferenceRowState extends State<_NotificationsPreferenceRow> {
  bool _loading = true;
  bool? _enabled;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    final enabled = await NotificationService.areNotificationsEnabled();
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _loading = false;
    });
  }

  Future<void> _enable() async {
    setState(() {
      _loading = true;
      _statusMessage = null;
    });
    final granted = await NotificationService.requestPermission();
    final updated = await NotificationService.areNotificationsEnabled();
    if (!mounted) return;
    setState(() {
      _enabled = updated ?? granted;
      _loading = false;
      _statusMessage = granted
          ? 'Alerts enabled for shift, logistics, audit, and badge updates.'
          : 'Notifications are blocked. Enable them in device settings.';
    });
    if (granted) {
      await NotificationService.show(
        title: 'Notifications enabled',
        body: 'You will receive alerts for shift, logistics, audit, and badge updates.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final statusLabel = _loading
        ? 'Checking'
        : (_enabled == true ? 'Enabled' : (_enabled == false ? 'Off' : 'Local only'));
    final variant = _loading
        ? StatusVariant.neutral
        : (_enabled == true ? StatusVariant.success : StatusVariant.warning);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Notifications', style: AppText.label.copyWith(color: t.textSecondary)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(
              _enabled == true
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_outlined,
              size: 19,
              color: t.textSecondary,
            ),
            Text(
              'On-device alerts',
              style: AppText.bodySmall.copyWith(color: t.textPrimary),
            ),
            StatusBadge(label: statusLabel, variant: variant, showDot: _enabled == true),
            if (!_loading && _enabled == false)
              AppButton.text(
                label: 'Enable',
                autoWidth: true,
                onPressed: _enable,
              ),
          ],
        ),
        if (_statusMessage != null) ...[
          const SizedBox(height: 6),
          Text(
            _statusMessage!,
            style: AppText.caption.copyWith(
              color: _enabled == true ? t.success : t.warning,
            ),
          ),
        ],
      ],
    );
  }
}
