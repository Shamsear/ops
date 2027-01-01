import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum StatusVariant {
  success,
  warning,
  danger,
  info,
  purple,
  neutral,
}

/// Modern borderless soft-tinted capsule status pill (never truncates short labels).
class StatusBadge extends StatelessWidget {
  final String label;
  final StatusVariant variant;
  final IconData? icon;
  final bool showDot;
  final double fontSize;
  final EdgeInsetsGeometry padding;
  final double? maxWidth;
  final bool livePulse;

  const StatusBadge({
    super.key,
    required this.label,
    this.variant = StatusVariant.neutral,
    this.icon,
    this.showDot = false,
    this.fontSize = 11.5,
    this.padding = const EdgeInsetsDirectional.symmetric(horizontal: 10.0, vertical: 4.0),
    this.maxWidth,
    this.livePulse = false,
  });

  static String formatStatusLabel(String raw) {
    final s = raw.trim();
    final lower = s.toLowerCase();
    if (lower.contains('from recruitment') || lower == 'pending from recruitment') {
      return 'Recruitment docs';
    }
    if (lower == 'live') return 'Live';
    if (lower == 'issue') return 'Issue';
    if (lower == 'not_started' || lower == 'not started') return 'Not started';
    if (lower == 'before_start' || lower == 'before start') return 'Before start';
    if (lower == 'during_project' || lower == 'during project') return 'Mid-project';
    if (lower.contains('ready for collection') || lower == 'documents ready for collection') {
      return 'Docs ready';
    }
    if (lower.contains('with security') || lower == 'pending with security') {
      return 'Security check';
    }
    if (lower.contains('with hr') || lower == 'pending with hr') {
      return 'HR review';
    }
    if (lower.contains('drop-off') || lower.contains('scheduled for')) {
      return 'Scheduled';
    }
    if (lower.contains('delivered') || lower.contains('confirmed')) {
      return 'Delivered';
    }
    if (lower.contains('collected')) {
      return 'Collected';
    }
    if (lower.contains('under review') || lower.contains('in review')) {
      return 'In review';
    }
    if (lower.contains('on duty') || lower == 'active') {
      return 'Active';
    }
    if (lower.contains('off duty') || lower == 'absent') {
      return 'Off duty';
    }
    if (lower.contains('missing doc') || lower.contains('docs missing')) {
      return 'Missing docs';
    }
    if (lower == 'pending') return 'Pending';
    if (lower == 'approved') return 'Approved';
    if (lower == 'rejected') return 'Rejected';
    if (lower == 'submitted') return 'Submitted';
    return s;
  }

  factory StatusBadge.fromStatus(String status, {double? maxWidth}) {
    final conciseLabel = formatStatusLabel(status);
    final s = status.toLowerCase();
    if (s.contains('on duty') ||
        s.contains('active') ||
        s == 'live' ||
        s.contains('approved') ||
        s.contains('delivered') ||
        s.contains('collected') ||
        s.contains('verified')) {
      return StatusBadge(
        label: conciseLabel,
        variant: StatusVariant.success,
        showDot: true,
        maxWidth: maxWidth,
      );
    } else if (s.contains('pending') ||
        s.contains('recruitment') ||
        s.contains('due') ||
        s.contains('hr') ||
        s.contains('security')) {
      return StatusBadge(
        label: conciseLabel,
        variant: StatusVariant.warning,
        showDot: true,
        maxWidth: maxWidth,
      );
    } else if (s.contains('rejected') ||
        s == 'issue' ||
        s.contains('alert') ||
        s.contains('absent') ||
        s.contains('off duty') ||
        s.contains('missing doc') ||
        s.contains('docs missing')) {
      return StatusBadge(
        label: conciseLabel,
        variant: StatusVariant.danger,
        showDot: true,
        maxWidth: maxWidth,
      );
    } else if (s.contains('ready') ||
        s.contains('shift') ||
        s.contains('scheduled') ||
        s.contains('submitted') ||
        s.contains('review')) {
      return StatusBadge(
        label: conciseLabel,
        variant: StatusVariant.info,
        maxWidth: maxWidth,
      );
    }
    return StatusBadge(
      label: conciseLabel,
      variant: StatusVariant.neutral,
      maxWidth: maxWidth,
    );
  }

  Color _bg(AppTokens t) {
    switch (variant) {
      case StatusVariant.success:
        return t.successSoft;
      case StatusVariant.warning:
        return t.warningSoft;
      case StatusVariant.danger:
        return t.dangerSoft;
      case StatusVariant.info:
        return t.accentSoft;
      case StatusVariant.purple:
      case StatusVariant.neutral:
        return t.surfaceSubtle;
    }
  }

  Color _fg(AppTokens t) {
    switch (variant) {
      case StatusVariant.success:
        return t.success;
      case StatusVariant.warning:
        return t.warning;
      case StatusVariant.danger:
        return t.danger;
      case StatusVariant.info:
        return t.accent;
      case StatusVariant.purple:
      case StatusVariant.neutral:
        return t.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = _fg(t);
    final bg = _bg(t);
    final safeSize = fontSize < 11.5 ? 11.5 : fontSize;

    final badge = Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showDot) ...[
            if (livePulse)
              _PulsingDot(color: fg)
            else
              Container(
                width: 6.0,
                height: 6.0,
                decoration: BoxDecoration(
                  color: fg,
                  shape: BoxShape.circle,
                ),
              ),
            const SizedBox(width: 6),
          ],
          if (icon != null) ...[
            Icon(icon, size: safeSize + 2, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            fit: FlexFit.loose,
            child: Text(
              label,
              style: AppText.caption.copyWith(
                fontSize: safeSize,
                fontWeight: FontWeight.w600,
                color: fg,
                height: 1.2,
              ),
              softWrap: true,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    if (maxWidth != null) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth!),
        child: badge,
      );
    }
    return badge;
  }
}

class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.stop();
      _controller.value = 0.0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: 8.0,
        height: 8.0,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            return Stack(
              alignment: Alignment.center,
              children: [
                Transform.scale(
                  scale: 1.0 + t * 1.4,
                  child: Container(
                    width: 6.0,
                    height: 6.0,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.color.withValues(alpha: (1.0 - t) * 0.45),
                    ),
                  ),
                ),
                Container(
                  width: 6.0,
                  height: 6.0,
                  decoration: BoxDecoration(
                    color: widget.color,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
