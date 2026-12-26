import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';

class AppSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const AppSkeleton({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = AppRadius.xs,
  });

  const AppSkeleton.card({
    super.key,
    this.width = double.infinity,
    this.height = 84.0,
    this.borderRadius = AppRadius.md,
  });

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );
    _animation = Tween<double>(begin: -1.4, end: 2.4).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _controller.stop();
      _controller.value = 0.5;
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
    final t = context.tokens;
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: t.surfaceSubtle.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
      );
    }
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        final pos = _animation.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(pos - 1.0, 0),
              end: Alignment(pos, 0),
              colors: [
                t.surfaceSubtle.withValues(alpha: 0.65),
                t.surfacePressed.withValues(alpha: 0.95),
                t.surfaceSubtle.withValues(alpha: 0.65),
              ],
            ),
          ),
        );
      },
    );
  }
}

class AppSkeletonList extends StatelessWidget {
  final int count;
  final double itemHeight;

  const AppSkeletonList({
    super.key,
    this.count = 4,
    this.itemHeight = 84.0,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        count,
        (index) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.itemGap),
          child: AppCard(
            padding: const EdgeInsets.all(AppSpacing.cardPad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const AppSkeleton(width: 40, height: 40, borderRadius: 12),
                    const SizedBox(width: AppSpacing.md),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppSkeleton(width: 160, height: 14, borderRadius: 6),
                          SizedBox(height: 7),
                          AppSkeleton(width: 110, height: 12, borderRadius: 6),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const AppSkeleton(width: double.infinity, height: 12, borderRadius: 6),
                const SizedBox(height: 8),
                AppSkeleton(width: 220, height: 12, borderRadius: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
