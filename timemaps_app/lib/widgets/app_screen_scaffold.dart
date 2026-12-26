import 'package:flutter/material.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// Performance-first 120Hz scaffold:
/// - ZERO live BackdropFilter blur across the AppBar while scrolling
/// - ValueNotifier-scoped header divider avoids rebuilding the entire CustomScrollView on scroll
/// - Platform-native scroll physics (snappy clamping/stretch on Android, bounce on iOS)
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
  final ValueNotifier<bool> _scrolled = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _scrolled.dispose();
    super.dispose();
  }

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
          final isNowScrolled = n.metrics.pixels > 8;
          if (isNowScrolled != _scrolled.value) {
            _scrolled.value = isNowScrolled;
          }
        }
        return false;
      },
      child: RepaintBoundary(
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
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
        color: t.inkPrimary,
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
    final toolbarHeight = (widget.subtitle != null ? 66.0 : 56.0) + extraToolbarHeight;

    final appBarWidget = PreferredSize(
      preferredSize: Size.fromHeight(toolbarHeight),
      child: ValueListenableBuilder<bool>(
        valueListenable: _scrolled,
        builder: (context, isScrolled, _) {
          return DecoratedBox(
            decoration: BoxDecoration(
              color: t.canvas,
              border: Border(
                bottom: BorderSide(
                  color: isScrolled ? t.borderSubtle : Colors.transparent,
                  width: 0.8,
                ),
              ),
            ),
            child: AppBar(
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
                    style: AppText.titleLarge.copyWith(fontSize: 23.0, color: t.textPrimary),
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
            ),
          );
        },
      ),
    );

    return Scaffold(
      backgroundColor: t.canvas,
      appBar: appBarWidget,
      body: SafeArea(
        top: false,
        bottom: false,
        child: wrappedBody,
      ),
      floatingActionButton: widget.floatingActionButton,
      bottomNavigationBar: widget.floatingBottom,
    );
  }
}
