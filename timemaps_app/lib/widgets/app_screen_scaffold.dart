import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Modern borderless scaffold with generous breathing room, no harsh AppBar rule,
/// lazy sliver support, and wrapping-friendly title/subtitle.
class AppScreenScaffold extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final t = context.tokens;
    final width = MediaQuery.sizeOf(context).width;
    final horizontalGutter = width >= 600 ? AppSpacing.screenHExpanded : AppSpacing.screenH;
    final bottomPadding = (bottomClearance ? AppSpacing.navClearance : AppSpacing.xl) +
        MediaQuery.viewPaddingOf(context).bottom;

    final Widget scrollContent = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      slivers: [
        if (slivers != null)
          SliverPadding(
            padding: EdgeInsetsDirectional.fromSTEB(
              horizontalGutter,
              AppSpacing.xs,
              horizontalGutter,
              bottomPadding,
            ),
            sliver: SliverMainAxisGroup(slivers: slivers!),
          ),
        if (body != null)
          SliverPadding(
            padding: EdgeInsetsDirectional.fromSTEB(
              horizontalGutter,
              AppSpacing.xs,
              horizontalGutter,
              bottomPadding,
            ),
            sliver: SliverToBoxAdapter(child: body!),
          ),
      ],
    );

    Widget wrappedBody = scrollContent;
    if (maxContentWidth != null && width > maxContentWidth!) {
      wrappedBody = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth!),
          child: scrollContent,
        ),
      );
    }

    if (onRefresh != null) {
      wrappedBody = RefreshIndicator(
        color: t.accent,
        backgroundColor: t.surface,
        onRefresh: onRefresh!,
        child: wrappedBody,
      );
    }

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final extraToolbarHeight = textScale > 1.0 ? (textScale - 1.0) * 56.0 : 0.0;
    final toolbarHeight = (subtitle != null ? 66.0 : 56.0) + extraToolbarHeight;

    return Scaffold(
      backgroundColor: t.canvas,
      appBar: AppBar(
        backgroundColor: t.canvas,
        toolbarHeight: toolbarHeight,
        leading: leading,
        titleSpacing: leading != null ? 0 : horizontalGutter,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: AppText.titleLarge.copyWith(color: t.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
            ),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(
                  subtitle!,
                  style: AppText.caption.copyWith(color: t.textMuted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
        actions: actions != null
            ? [
                ...actions!,
                const SizedBox(width: 6),
              ]
            : null,
      ),
      body: SafeArea(
        bottom: false,
        child: wrappedBody,
      ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: floatingBottom,
    );
  }
}
