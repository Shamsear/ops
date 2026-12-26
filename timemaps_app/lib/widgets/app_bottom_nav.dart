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

/// Sleek crystal-clear Liquid Glass floating navigation capsule (iOS 26 style)
/// with single-pass shader refraction, glossy sliding lens droplet, and a crisp
/// high-contrast `+` action circle. Isolated in RepaintBoundary for 120Hz scrolling.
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final width = MediaQuery.sizeOf(context).width;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final compact = width < 350;
    final capsuleHeight = compact ? 58.0 : 62.0;
    final orbSize = compact ? 50.0 : 54.0;

    return RepaintBoundary(
      child: Padding(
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
                // Hardware mip-mapped Gaussian blur melts dark scrolled text behind labels
                // into soft color clouds while preserving live translucent Liquid Glass feel.
                blurSigma: 22,
                useShader: false,
                padding: const EdgeInsets.all(4),
                child: SizedBox(
                  height: capsuleHeight - 8,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final count = destinations.length;
                      final itemWidth = constraints.maxWidth / count;
                      final lensIndex = isRtl ? (count - 1 - currentIndex) : currentIndex;

                      return Stack(
                        children: [
                          // Glossy curved droplet active pill
                          AnimatedPositioned(
                            duration: AppMotion.duration(context, const Duration(milliseconds: 140)),
                            curve: AppMotion.easeOutStrong,
                            left: lensIndex * itemWidth,
                            top: 0,
                            bottom: 0,
                            width: itemWidth,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular((capsuleHeight - 8) / 2),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: isDark
                                      ? [
                                          Colors.white.withValues(alpha: 0.22),
                                          Colors.white.withValues(alpha: 0.08),
                                        ]
                                      : [
                                          Colors.white.withValues(alpha: 0.94),
                                          Colors.white.withValues(alpha: 0.66),
                                        ],
                                ),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.26)
                                      : Colors.white.withValues(alpha: 0.95),
                                  width: 0.9,
                                ),
                                boxShadow: isDark
                                    ? const [
                                        BoxShadow(
                                          color: Color(0x28000000),
                                          blurRadius: 8,
                                          offset: Offset(0, 2),
                                        ),
                                      ]
                                    : const [
                                        BoxShadow(
                                          color: Color(0x14000000),
                                          blurRadius: 8,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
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
              const SizedBox(width: 12),
              PressScale(
                scale: 0.92,
                child: Semantics(
                  button: true,
                  label: 'Create or dispatch',
                  child: Material(
                    color: t.inkPrimary,
                    shape: const CircleBorder(),
                    elevation: isDark ? 0 : 4,
                    shadowColor: Colors.black.withValues(alpha: 0.18),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        AppHaptics.light();
                        onQuickCreate!();
                      },
                      child: SizedBox(
                        width: orbSize,
                        height: orbSize,
                        child: Icon(
                          Icons.add_rounded,
                          color: t.onInkPrimary,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = selected
        ? t.textPrimary
        : t.textPrimary.withValues(alpha: isDark ? 0.78 : 0.70);

    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.full),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? destination.activeIcon : destination.icon,
                  size: compact ? 19 : 21,
                  color: fg,
                ),
                const SizedBox(height: 3),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      destination.label,
                      maxLines: 1,
                      style: AppText.caption.copyWith(
                        fontSize: 11.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                        color: fg,
                        height: 1.05,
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

/// Clean navigation rail for tablet/expanded widths (>= 600dp).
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
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(right: BorderSide(color: t.borderSubtle, width: 0.8)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            if (onQuickCreate != null) ...[
              const SizedBox(height: 16),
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
    );
  }
}
