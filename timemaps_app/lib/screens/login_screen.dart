import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'ops_dashboard_screen.dart';
import 'promoter_home_screen.dart';
import 'supervisor_hub_screen.dart';

const bool _kEnableDemoPersonas = bool.fromEnvironment(
  'ENABLE_DEMO_PERSONAS',
  defaultValue: !kReleaseMode,
);

class LoginScreen extends StatefulWidget {
  final bool animateEntrance;
  const LoginScreen({super.key, this.animateEntrance = true});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _emailError;
  String? _passwordError;
  String? _authError;
  int _errorShakeCount = 0;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    String? emailErr;
    String? passErr;
    if (email.isEmpty || !email.contains('@')) {
      emailErr = 'Enter a valid work email address.';
    }
    if (password.trim().isEmpty) {
      passErr = 'Enter your password.';
    }

    if (emailErr != null || passErr != null) {
      setState(() {
        _emailError = emailErr;
        _passwordError = passErr;
        _authError = null;
        _errorShakeCount++;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _emailError = null;
      _passwordError = null;
      _authError = null;
    });

    UserModel? user;
    try {
      user = await ApiService.login(email, password.trim());
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _authError = e.message;
        _errorShakeCount++;
      });
      return;
    }
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (user == null) {
      setState(() {
        _authError = 'Incorrect email or password. Check your details and try again.';
        _errorShakeCount++;
      });
      return;
    }

    _navigateForUser(user);
  }

  void _navigateForUser(UserModel user) {
    final Widget target;
    if (user.role == 'OPS_ADMIN') {
      target = const OpsDashboardScreen();
    } else if (user.role == 'PROMOTER') {
      target = PromoterHomeScreen(promoterUser: user);
    } else {
      target = SupervisorHubScreen(supervisor: user);
    }

    unawaited(NotificationService.requestPermission());

    Navigator.of(context).pushReplacement(fadeAuthRoute(target));
  }

  void _openDemoSheet() {
    final personas = [
      (
        title: 'Operations Director',
        subtitle: 'Full UAE command and logistics',
        email: 'ops@imlme.com',
        password: 'admin123',
      ),
      (
        title: 'Babar Abdul Majeed',
        subtitle: 'Supervisor · Dubai stores',
        email: 'babar@imlme.com',
        password: 'super123',
      ),
      (
        title: 'Jasheer Kanhirathil',
        subtitle: 'Supervisor · Abu Dhabi stores',
        email: 'jasheer@imlme.com',
        password: 'super123',
      ),
      (
        title: 'Sony Mathew',
        subtitle: 'Promoter · Field shift view',
        email: 'sony@imlme.com',
        password: 'admin123',
      ),
    ];

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) {
        final t = ctx.tokens;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: t.borderStrong,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                ),
                Text('Demo accounts', style: AppText.titleLarge.copyWith(color: t.textPrimary)),
                const SizedBox(height: 2),
                Text(
                  'Tap to fill live sign-in, or open offline preview with sample UAE data.',
                  style: AppText.caption.copyWith(color: t.textMuted),
                ),
                const SizedBox(height: 12),
                Text('Fill sign-in form', style: AppText.label.copyWith(color: t.textSecondary)),
                const SizedBox(height: 6),
                AppCard.grouped(
                  children: personas
                      .map(
                        (p) => InkWell(
                          onTap: () {
                            Navigator.pop(ctx);
                            setState(() {
                              _emailController.text = p.email;
                              _passwordController.text = p.password;
                              _emailError = null;
                              _passwordError = null;
                              _authError = null;
                            });
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 58),
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                InitialsAvatar(name: p.title, size: 36),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.title,
                                        style: AppText.bodyBold.copyWith(color: t.textPrimary),
                                        softWrap: true,
                                      ),
                                      Text(
                                        p.subtitle,
                                        style: AppText.caption.copyWith(color: t.textMuted),
                                        softWrap: true,
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.chevron_right_rounded, size: 20, color: t.textMuted),
                              ],
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Offline preview (sample data)',
                        style: AppText.label.copyWith(color: t.textSecondary),
                      ),
                    ),
                    const StatusBadge(label: 'No backend', variant: StatusVariant.warning),
                  ],
                ),
                const SizedBox(height: 6),
                AppCard.grouped(
                  children: personas
                      .map(
                        (p) => InkWell(
                          onTap: () {
                            Navigator.pop(ctx);
                            final user = ApiService.enterPreviewMode(p.email);
                            _navigateForUser(user);
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 54),
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.visibility_rounded, size: 19, color: t.warning),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Preview as ${p.title}',
                                    style: AppText.bodyBold.copyWith(color: t.textPrimary),
                                    softWrap: true,
                                  ),
                                ),
                                Icon(Icons.arrow_forward_rounded, size: 18, color: t.textMuted),
                              ],
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Scaffold(
      backgroundColor: t.canvas,
      body: AtmosphericBackdrop(
        intense: true,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.screenH,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          MotionEntrance(
                            index: 0,
                            skip: !widget.animateEntrance,
                            child: Center(
                              child: Column(
                                children: [
                                  Container(
                                    width: 70,
                                    height: 70,
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: t.cardHairline, width: 0.8),
                                      boxShadow: t.cardShadow,
                                    ),
                                    child: Image.asset(
                                      'assets/images/iml_app_icon.png',
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => Icon(
                                        Icons.warehouse_rounded,
                                        color: t.textPrimary,
                                        size: 32,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    'IML Ops',
                                    style: AppText.display.copyWith(fontSize: 32, color: t.textPrimary),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'UAE Field Operations & Logistics',
                                    style: AppText.bodySmall.copyWith(color: t.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          MotionEntrance(
                            index: 1,
                            skip: !widget.animateEntrance,
                            child: ShakeOnError(
                              trigger: _errorShakeCount,
                              child: Container(
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  color: t.surface,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: t.cardHairline, width: 0.8),
                                  boxShadow: t.cardShadow,
                                ),
                                child: AutofillGroup(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        'Welcome back',
                                        style: AppText.titleLarge.copyWith(color: t.textPrimary),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Sign in with your work account',
                                        style: AppText.bodySmall.copyWith(color: t.textSecondary),
                                      ),
                                      const SizedBox(height: 20),
                                      if (_authError != null) ...[
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: t.dangerSoft,
                                            borderRadius: BorderRadius.circular(AppRadius.sm),
                                          ),
                                          child: Text(
                                            _authError!,
                                            style: AppText.caption.copyWith(color: t.danger),
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                      ],
                                      AppTextField(
                                        controller: _emailController,
                                        label: 'Work email',
                                        hint: 'name@imlme.com',
                                        errorText: _emailError,
                                        keyboardType: TextInputType.emailAddress,
                                        textInputAction: TextInputAction.next,
                                        autofillHints: const [AutofillHints.email],
                                        onChanged: (_) {
                                          if (_emailError != null) setState(() => _emailError = null);
                                        },
                                      ),
                                      const SizedBox(height: 16),
                                      AppTextField(
                                        controller: _passwordController,
                                        label: 'Password',
                                        hint: 'Enter your password',
                                        errorText: _passwordError,
                                        obscureText: _obscurePassword,
                                        textInputAction: TextInputAction.done,
                                        autofillHints: const [AutofillHints.password],
                                        onSubmitted: (_) => _handleLogin(),
                                        onChanged: (_) {
                                          if (_passwordError != null) {
                                            setState(() => _passwordError = null);
                                          }
                                        },
                                        suffixIcon: IconButton(
                                          icon: AnimatedSwitcher(
                                            duration: AppMotion.duration(context, AppMotion.quick),
                                            child: Icon(
                                              _obscurePassword
                                                  ? Icons.visibility_off_outlined
                                                  : Icons.visibility_outlined,
                                              key: ValueKey<bool>(_obscurePassword),
                                              size: 20,
                                              color: t.textMuted,
                                            ),
                                          ),
                                          tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                                          onPressed: () {
                                            AppHaptics.tick();
                                            setState(() => _obscurePassword = !_obscurePassword);
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 22),
                                      AppButton(
                                        label: _isLoading ? 'Signing in...' : 'Sign in',
                                        loading: _isLoading,
                                        onPressed: _isLoading ? null : _handleLogin,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (_kEnableDemoPersonas) ...[
                            const SizedBox(height: 14),
                            MotionEntrance(
                              index: 2,
                              skip: !widget.animateEntrance,
                              child: Center(
                                child: AppButton.text(
                                  label: 'Use demo account',
                                  autoWidth: true,
                                  onPressed: _openDemoSheet,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
