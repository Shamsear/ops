import 'package:flutter/material.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'liquid_glass_surface.dart';

class AppNavDestination {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const AppNavDestination({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// 2026 iOS 26 Liquid Glass floating capsule navigation bar with a spring-driven
/// sliding lens indicator and optional detached floating `+` quick-action orb.
class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppNavDestination> destinations;
  final VoidCallback? onQuickCreate;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.destinations,
    this.onQuickCreate,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final width = MediaQuery.sizeOf(context).width;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final compact = width < 350;
    final capsuleHeight = compact ? 62.0 : 66.0;
    final orbSize = compact ? 54.0 : 58.0;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        compact ? 12 : 16,
        0,
        compact ? 12 : 16,
        (bottomInset > 0 ? bottomInset : 10) + 6,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: LiquidGlassSurface(
              borderRadius: capsuleHeight / 2,
              blurSigma: 24,
              refractStrength: 9.0,
              padding: const EdgeInsets.all(5),
              child: SizedBox(
                height: capsuleHeight - 10,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final count = destinations.length;
                    final itemWidth = constraints.maxWidth / count;
                    final lensIndex = isRtl ? (count - 1 - currentIndex) : currentIndex;

                    return Stack(
                      children: [
                        // Spring-gliding lens pill under active tab
                        AnimatedPositioned(
                          duration: AppMotion.duration(context, const Duration(milliseconds: 280)),
                          curve: AppMotion.easeOutStrong,
                          left: lensIndex * itemWidth,
                          top: 0,
                          bottom: 0,
                          width: itemWidth,
                          child: Container(
                            decoration: BoxDecoration(
                              color: t.accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular((capsuleHeight - 10) / 2),
                              border: Border.all(
                                color: t.accent.withValues(alpha: 0.18),
                                width: 0.8,
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (int i = 0; i < count; i++)
                              Expanded(
                                child: _GlassNavItem(
                                  destination: destinations[i],
                                  selected: i == currentIndex,
                                  compact: compact,
                                  onTap: () {
                                    AppHaptics.tick();
                                    onTap(i);
                                  },
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          if (onQuickCreate != null) ...[
            const SizedBox(width: 10),
            PressScale(
              scale: 0.92,
              child: Semantics(
                button: true,
                label: 'Create or dispatch',
                child: GestureDetector(
                  onTap: () {
                    AppHaptics.light();
                    onQuickCreate!();
                  },
                  child: LiquidGlassSurface(
                    borderRadius: orbSize / 2,
                    blurSigma: 22,
                    refractStrength: 11.0,
                    tintOverride: t.inkPrimary.withValues(alpha: 0.90),
                    child: SizedBox(
                      width: orbSize,
                      height: orbSize,
                      child: Icon(
                        Icons.add_rounded,
                        color: t.onInkPrimary,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GlassNavItem extends StatelessWidget {
  final AppNavDestination destination;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  const _GlassNavItem({
    required this.destination,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = selected ? t.accent : t.textMuted;

    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.full),
        splashColor: t.accent.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,
        child: PressScale(
          scale: 0.93,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: AppMotion.duration(context, const Duration(milliseconds: 180)),
                  transitionBuilder: (child, anim) => ScaleTransition(
                    scale: Tween<double>(begin: 0.85, end: 1.0).animate(anim),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: Icon(
                    selected ? destination.activeIcon : destination.icon,
                    key: ValueKey<bool>(selected),
                    size: compact ? 20 : 22,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 2),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      destination.label,
                      maxLines: 1,
                      style: AppText.caption.copyWith(
                        fontSize: 11.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: fg,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating Liquid Glass navigation rail for tablet/expanded widths (>= 600dp).
class AppNavRail extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppNavDestination> destinations;
  final VoidCallback? onQuickCreate;

  const AppNavRail({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.destinations,
    this.onQuickCreate,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 6, 12),
        child: LiquidGlassSurface(
          borderRadius: 28,
          blurSigma: 22,
          child: Column(
            children: [
              if (onQuickCreate != null) ...[
                const SizedBox(height: 14),
                PressScale(
                  scale: 0.92,
                  child: IconButton(
                    tooltip: 'Create or dispatch',
                    style: IconButton.styleFrom(
                      backgroundColor: t.inkPrimary,
                      foregroundColor: t.onInkPrimary,
                      fixedSize: const Size(48, 48),
                    ),
                    onPressed: () {
                      AppHaptics.light();
                      onQuickCreate!();
                    },
                    icon: const Icon(Icons.add_rounded, size: 24),
                  ),
                ),
              ],
              Expanded(
                child: NavigationRail(
                  backgroundColor: Colors.transparent,
                  selectedIndex: currentIndex,
                  onDestinationSelected: (i) {
                    AppHaptics.tick();
                    onTap(i);
                  },
                  labelType: NavigationRailLabelType.all,
                  destinations: destinations
                      .map(
                        (d) => NavigationRailDestination(
                          icon: Icon(d.icon),
                          selectedIcon: Icon(d.activeIcon),
                          label: Text(d.label),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
