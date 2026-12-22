import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Standard flat Swiss scaffold supporting both `body` and lazy `slivers`,
/// pull-to-refresh, optional FAB, RTL-safe gutters, and no FittedBox title shrinking.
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
        MediaQuery.of(context).viewPadding.bottom;

    final Widget scrollContent = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      slivers: [
        if (slivers != null)
          SliverPadding(
            padding: EdgeInsetsDirectional.fromSTEB(
              horizontalGutter,
              AppSpacing.sm,
              horizontalGutter,
              bottomPadding,
            ),
            sliver: SliverMainAxisGroup(slivers: slivers!),
          ),
        if (body != null)
          SliverPadding(
            padding: EdgeInsetsDirectional.fromSTEB(
              horizontalGutter,
              AppSpacing.sm,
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

    return Scaffold(
      backgroundColor: t.canvas,
      appBar: AppBar(
        backgroundColor: t.canvas,
        leading: leading,
        titleSpacing: leading != null ? 0 : horizontalGutter,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: t.borderSubtle),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: AppText.titleLarge.copyWith(color: t.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                style: AppText.caption.copyWith(color: t.textMuted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        actions: actions != null
            ? [
                ...actions!,
                const SizedBox(width: 4),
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
