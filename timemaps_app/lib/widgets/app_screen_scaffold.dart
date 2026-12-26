import 'package:flutter/material.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'liquid_glass_surface.dart';

/// 2026 two-layer scaffold: subtle atmospheric aura backdrop, scroll-linked
/// collapsing Liquid Glass top header, RepaintBoundary-isolated scroll body,
/// and generous bottom clearance for the floating glass navigation capsule.
class AppScreenScaffold extends StatefulWidget {
  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final Widget? leading;
  final Widget? body;
  final List<Widget>? slivers;
  final Widget? floatingBottom;
  final Widget? floatingActionButton;
  final bool bottomClearance;
  final Future<void> Function()? onRefresh;
  final double? maxContentWidth;

  const AppScreenScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.leading,
    this.body,
    this.slivers,
    this.floatingBottom,
    this.floatingActionButton,
    this.bottomClearance = false,
    this.onRefresh,
    this.maxContentWidth = 1040,
  }) : assert(body != null || slivers != null, 'Either body or slivers must be provided');

  @override
  State<AppScreenScaffold> createState() => _AppScreenScaffoldState();
}

class _AppScreenScaffoldState extends State<AppScreenScaffold> {
  bool _scrolled = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final width = MediaQuery.sizeOf(context).width;
    final horizontalGutter = width >= 600 ? AppSpacing.screenHExpanded : AppSpacing.screenH;
    final bottomPadding = (widget.bottomClearance ? AppSpacing.navClearance : AppSpacing.xl) +
        MediaQuery.viewPaddingOf(context).bottom;

    final Widget scrollContent = NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.depth == 0) {
          final isNowScrolled = n.metrics.pixels > 16;
          if (isNowScrolled != _scrolled) {
            setState(() => _scrolled = isNowScrolled);
          }
        }
        return false;
      },
      child: RepaintBoundary(
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            if (widget.slivers != null)
              SliverPadding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  horizontalGutter,
                  AppSpacing.xs,
                  horizontalGutter,
                  bottomPadding,
                ),
                sliver: SliverMainAxisGroup(slivers: widget.slivers!),
              ),
            if (widget.body != null)
              SliverPadding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  horizontalGutter,
                  AppSpacing.xs,
                  horizontalGutter,
                  bottomPadding,
                ),
                sliver: SliverToBoxAdapter(child: widget.body!),
              ),
          ],
        ),
      ),
    );

    Widget wrappedBody = scrollContent;
    if (widget.maxContentWidth != null && width > widget.maxContentWidth!) {
      wrappedBody = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: widget.maxContentWidth!),
          child: scrollContent,
        ),
      );
    }

    if (widget.onRefresh != null) {
      wrappedBody = RefreshIndicator(
        color: t.accent,
        backgroundColor: t.surface,
        onRefresh: () async {
          AppHaptics.light();
          await widget.onRefresh!();
        },
        child: wrappedBody,
      );
    }

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final extraToolbarHeight = textScale > 1.0 ? (textScale - 1.0) * 56.0 : 0.0;
    final toolbarHeight = (widget.subtitle != null ? 68.0 : 58.0) + extraToolbarHeight;

    final barContent = AppBar(
      backgroundColor: Colors.transparent,
      toolbarHeight: toolbarHeight,
      leading: widget.leading,
      titleSpacing: widget.leading != null ? 0 : horizontalGutter,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.title,
            style: (_scrolled ? AppText.titleLarge : AppText.titleLarge.copyWith(fontSize: 24.0))
                .copyWith(color: t.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
          ),
          if (widget.subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(
                widget.subtitle!,
                style: AppText.caption.copyWith(color: t.textMuted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
      actions: widget.actions != null
          ? [
              ...widget.actions!,
              const SizedBox(width: 6),
            ]
          : null,
    );

    final PreferredSizeWidget appBarWidget = PreferredSize(
      preferredSize: Size.fromHeight(toolbarHeight),
      child: AnimatedContainer(
        duration: AppMotion.duration(context, const Duration(milliseconds: 220)),
        curve: AppMotion.easeOutStrong,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: _scrolled ? t.borderSubtle.withValues(alpha: 0.7) : Colors.transparent,
              width: 0.8,
            ),
          ),
        ),
        child: _scrolled
            ? LiquidGlassSurface(
                borderRadius: 0,
                blurSigma: 20,
                refractStrength: 0.0,
                useShader: false, // Clean ultra-fast frosted bar for scrolling header
                showShadow: false,
                child: barContent,
              )
            : barContent,
      ),
    );

    return Scaffold(
      backgroundColor: t.canvas,
      extendBodyBehindAppBar: false,
      appBar: appBarWidget,
      body: AtmosphericBackdrop(
        child: SafeArea(
          top: false,
          bottom: false,
          child: wrappedBody,
        ),
      ),
      floatingActionButton: widget.floatingActionButton,
      bottomNavigationBar: widget.floatingBottom,
    );
  }
}
