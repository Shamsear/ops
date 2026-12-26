import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// User-controlled toggle for calibrated tactile haptics.
final ValueNotifier<bool> appHapticsEnabled = ValueNotifier<bool>(true);

/// Calibrated tactile haptic vocabulary aligned with interaction weight.
abstract final class AppHaptics {
  static void tick() {
    if (appHapticsEnabled.value) HapticFeedback.selectionClick();
  }

  static void light() {
    if (appHapticsEnabled.value) HapticFeedback.lightImpact();
  }

  static void confirm() {
    if (appHapticsEnabled.value) HapticFeedback.mediumImpact();
  }

  static void error() {
    if (appHapticsEnabled.value) HapticFeedback.heavyImpact();
  }
}

/// Tokenized 2026 motion language blending Material 3 Expressive spring physics
/// with Emil Kowalski's crisp timing discipline.
abstract final class AppMotion {
  // Custom strong curves (snappy Apple/Linear feel — never sluggish or floaty).
  static const Curve easeOutStrong = Cubic(0.16, 1.0, 0.28, 1.0);
  static const Curve easeInOutStrong = Cubic(0.65, 0.0, 0.25, 1.0);
  static const Curve drawerCurve = Cubic(0.28, 0.80, 0.22, 1.0);
  static const Curve digitCurve = Cubic(0.16, 1.0, 0.3, 1.0);

  // Durations — crisp and responsive across 60/120Hz displays
  static const Duration pressDown = Duration(milliseconds: 65);
  static const Duration pressUp = Duration(milliseconds: 95);
  static const Duration quick = Duration(milliseconds: 100);
  static const Duration standard = Duration(milliseconds: 140);
  static const Duration enter = Duration(milliseconds: 150);
  static const Duration exit = Duration(milliseconds: 110);
  static const Duration digitRoll = Duration(milliseconds: 240);
  static const Duration staggerStep = Duration(milliseconds: 18);
  static const double pressScaleValue = 0.96;
  static const double cardPressScaleValue = 0.985;

  /// Standard zero-bounce spring for pills, nav lenses, and toggles.
  static const SpringDescription standardSpring = SpringDescription(
    mass: 1.0,
    stiffness: 420.0,
    damping: 41.0,
  );

  /// Expressive spatial spring with subtle (~0.16) bounce for orbs, sheets, and celebrations.
  static const SpringDescription expressiveSpring = SpringDescription(
    mass: 1.0,
    stiffness: 300.0,
    damping: 24.0,
  );

  /// Returns `true` when user prefers reduced motion.
  static bool reducedMotion(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  /// Scaled duration respecting reduced motion.
  static Duration duration(BuildContext context, Duration base) {
    return reducedMotion(context) ? Duration.zero : base;
  }
}

/// Crisp, unified route transition (gentle horizontal slide + micro scale + fade)
/// that avoids legacy ZoomPageTransitionsBuilder on Android and deprecated Cupertino imports.
class FluidPageTransitionsBuilder extends PageTransitionsBuilder {
  const FluidPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.reducedMotion(context)) {
      return FadeTransition(opacity: animation, child: child);
    }

    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.easeOutStrong,
      reverseCurve: AppMotion.drawerCurve,
    );

    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final beginX = isRtl ? -0.04 : 0.04;

    return SlideTransition(
      position: Tween<Offset>(
        begin: Offset(beginX, 0.0),
        end: Offset.zero,
      ).animate(curved),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(parent: animation, curve: const Interval(0.0, 0.45)),
        ),
        child: child,
      ),
    );
  }
}

/// Fast cross-fade route used for authentication/logout transitions so screens
/// swap cleanly without sliding or flashing empty backdrops.
PageRoute<T> fadeAuthRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 150),
    reverseTransitionDuration: const Duration(milliseconds: 120),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (context, animation, _, child) {
      if (AppMotion.reducedMotion(context)) return child;
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: AppMotion.easeOutStrong),
        child: child,
      );
    },
  );
}

/// Tactile press-scale wrapper (`0.96` on press, instant release, zero bounce).
/// Disabled elements never scale.
class PressScale extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final double scale;
  final VoidCallback? onTapDown;

  const PressScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.scale = AppMotion.pressScaleValue,
    this.onTapDown,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reducedMotion(context);
    final active = _pressed && widget.enabled && !reduced;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        if (widget.enabled) {
          _setPressed(true);
          widget.onTapDown?.call();
        }
      },
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: active ? widget.scale : 1.0,
        duration: active ? AppMotion.pressDown : AppMotion.pressUp,
        curve: AppMotion.easeOutStrong,
        child: widget.child,
      ),
    );
  }
}

/// One-shot subtle entrance choreography (`opacity + 10px translateY`)
/// for first-load hero sections and list items (capped stagger, reduced-motion safe).
class MotionEntrance extends StatefulWidget {
  final Widget child;
  final int index;
  final bool skip;
  final double offsetY;

  const MotionEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.skip = false,
    this.offsetY = 10.0,
  });

  @override
  State<MotionEntrance> createState() => _MotionEntranceState();
}

class _MotionEntranceState extends State<MotionEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.enter,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (widget.skip || AppMotion.reducedMotion(context)) {
      _controller.value = 1.0;
      return;
    }

    final clampedIndex = widget.index.clamp(0, 6);
    final delay = AppMotion.staggerStep * clampedIndex;
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reducedMotion(context);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.easeOutStrong,
    );

    return AnimatedBuilder(
      animation: curved,
      child: widget.child,
      builder: (context, child) {
        final v = curved.value;
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: reduced
              ? child
              : Transform.translate(
                  offset: Offset(0.0, (1.0 - v) * widget.offsetY),
                  child: child,
                ),
        );
      },
    );
  }
}

/// Damped horizontal shake controller for validation/auth errors.
class ShakeOnError extends StatefulWidget {
  final Widget child;
  final int trigger;

  const ShakeOnError({
    super.key,
    required this.child,
    required this.trigger,
  });

  @override
  State<ShakeOnError> createState() => _ShakeOnErrorState();
}

class _ShakeOnErrorState extends State<ShakeOnError>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
  }

  @override
  void didUpdateWidget(covariant ShakeOnError oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger && widget.trigger > 0) {
      if (!AppMotion.reducedMotion(context)) {
        _controller.forward(from: 0.0);
      }
      AppHaptics.error();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        // 3 decaying sinusoidal oscillations peaking at 7px
        final dx = t == 0.0 || t == 1.0
            ? 0.0
            : 7.0 * (1.0 - t) * _sinApprox(t * 6.283185 * 3.0);
        return Transform.translate(offset: Offset(dx, 0.0), child: child);
      },
    );
  }

  double _sinApprox(double x) {
    // Wrap into [-pi, pi] and use Bhaskara-free fast cubic/Taylor sine
    const twoPi = 6.283185307179586;
    const pi = 3.141592653589793;
    double v = x % twoPi;
    if (v > pi) v -= twoPi;
    final y = 1.27323954 * v - 0.405284735 * v * v.abs();
    return 0.225 * (y * y.abs() - y) + y;
  }
}
