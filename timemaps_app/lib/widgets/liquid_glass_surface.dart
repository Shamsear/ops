import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Shared loader for the Impeller optical refraction fragment shader.
class _LiquidGlassShaderCache {
  static ui.FragmentProgram? _program;
  static bool _loading = false;
  static final List<VoidCallback> _listeners = [];

  static ui.FragmentProgram? get program => _program;

  static void ensureLoaded(VoidCallback onReady) {
    if (_program != null) return;
    _listeners.add(onReady);
    if (_loading) return;
    _loading = true;
    ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag').then((prog) {
      _program = prog;
      for (final cb in List<VoidCallback>.from(_listeners)) {
        cb();
      }
      _listeners.clear();
    }).catchError((_) {
      // Safe fallback to frosted ImageFilter.blur when shaders are unavailable (e.g. unit tests).
      _listeners.clear();
    });
  }
}

/// 2026 iOS 26 Liquid Glass floating surface primitive.
///
/// Strict Two-Layer Rule: use ONLY on floating navigation capsules, detached `+`
/// orbs, collapsed top headers, sticky action bars, toast pills, and hero auth cards.
/// Never nest glass-on-glass or apply behind dense scrollable card lists.
class LiquidGlassSurface extends StatefulWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final double blurSigma;
  final double refractStrength;
  final bool useShader;
  final bool showShadow;
  final Color? tintOverride;
  final List<BoxShadow>? shadowOverride;

  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 28.0,
    this.padding,
    this.blurSigma = 22.0,
    this.refractStrength = 8.0,
    this.useShader = true,
    this.showShadow = true,
    this.tintOverride,
    this.shadowOverride,
  });

  @override
  State<LiquidGlassSurface> createState() => _LiquidGlassSurfaceState();
}

class _LiquidGlassSurfaceState extends State<LiquidGlassSurface> {
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    if (widget.useShader && ui.ImageFilter.isShaderFilterSupported) {
      final cached = _LiquidGlassShaderCache.program;
      if (cached != null) {
        _shader = cached.fragmentShader();
      } else {
        _LiquidGlassShaderCache.ensureLoaded(() {
          if (mounted && _LiquidGlassShaderCache.program != null) {
            setState(() {
              _shader = _LiquidGlassShaderCache.program!.fragmentShader();
            });
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = MediaQuery.maybeHighContrastOf(context) ?? false;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final radius = BorderRadius.circular(widget.borderRadius);

    // Accessibility fallback: solid high-contrast surface when Reduce Transparency / High Contrast applies.
    if (highContrast) {
      return Container(
        padding: widget.padding,
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: radius,
          border: Border.all(color: t.borderStrong, width: 1.0),
          boxShadow: widget.showShadow ? (widget.shadowOverride ?? t.navShadow) : null,
        ),
        child: widget.child,
      );
    }

    final tintColor = widget.tintOverride ?? t.glassTint;
    final shadows = widget.showShadow
        ? (widget.shadowOverride ??
            (isDark
                ? const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x66000000),
                      blurRadius: 28,
                      offset: Offset(0, 12),
                    ),
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ]
                : const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x160F172A),
                      blurRadius: 26,
                      spreadRadius: -4,
                      offset: Offset(0, 10),
                    ),
                    BoxShadow(
                      color: Color(0x0A0F172A),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ]))
        : const <BoxShadow>[];

    final content = Stack(
      children: [
        // Subtle specular diagonal sheen inside the optical surface
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: isDark ? 0.14 : 0.42),
                    Colors.white.withValues(alpha: 0.0),
                    t.accent.withValues(alpha: isDark ? 0.05 : 0.03),
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
          ),
        ),
        // Refractive hairline rim (strong top edge, subtle lower edge)
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _GlassRimPainter(
                radius: widget.borderRadius,
                topColor: t.glassRimTop,
                bottomColor: t.glassRimBottom,
                strokeWidth: isDark ? 0.9 : 1.1,
              ),
            ),
          ),
        ),
        if (widget.padding != null)
          Padding(padding: widget.padding!, child: widget.child)
        else
          widget.child,
      ],
    );

    final useLiveShader = widget.useShader &&
        !reduceMotion &&
        ui.ImageFilter.isShaderFilterSupported &&
        _shader != null;

    Widget filtered;
    if (useLiveShader) {
      filtered = LayoutBuilder(
        builder: (context, constraints) {
          final s = _shader!;
          // LayoutBuilder ensures valid dimensions are passed alongside engine-populated uSize.
          s.setFloat(2, 0.0); // uOrigin.x
          s.setFloat(3, 0.0); // uOrigin.y
          s.setFloat(4, widget.borderRadius);
          s.setFloat(5, widget.refractStrength);
          s.setFloat(6, isDark ? 0.48 : 0.56);
          s.setFloat(7, tintColor.r);
          s.setFloat(8, tintColor.g);
          s.setFloat(9, tintColor.b);
          s.setFloat(10, 1.0);
          s.setFloat(11, isDark ? 1.0 : 0.0);

          final blurFilter = ui.ImageFilter.blur(
            sigmaX: widget.blurSigma * 0.55,
            sigmaY: widget.blurSigma * 0.55,
            tileMode: TileMode.mirror,
          );
          final shaderFilter = ui.ImageFilter.shader(s);
          return BackdropFilter(
            filter: ui.ImageFilter.compose(outer: shaderFilter, inner: blurFilter),
            child: content,
          );
        },
      );
    } else {
      filtered = BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: widget.blurSigma,
          sigmaY: widget.blurSigma,
          tileMode: TileMode.mirror,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(color: tintColor),
          child: content,
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadows,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: filtered,
      ),
    );
  }
}

class _GlassRimPainter extends CustomPainter {
  final double radius;
  final Color topColor;
  final Color bottomColor;
  final double strokeWidth;

  _GlassRimPainter({
    required this.radius,
    required this.topColor,
    required this.bottomColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final rect = Rect.fromLTWH(inset, inset, size.width - strokeWidth, size.height - strokeWidth);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular((radius - inset).clamp(0.0, radius)));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [topColor, bottomColor],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.topColor != topColor ||
      oldDelegate.bottomColor != bottomColor ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// GPU-cheap ambient radial glow behind the top edge of screens so the
/// collapsing Liquid Glass header and hero chrome have soft color to refract.
class AtmosphericBackdrop extends StatelessWidget {
  final Widget child;
  final bool intense;

  const AtmosphericBackdrop({
    super.key,
    required this.child,
    this.intense = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAlpha = intense ? (isDark ? 0.34 : 0.22) : (isDark ? 0.20 : 0.11);
    final secondaryAlpha = intense ? (isDark ? 0.24 : 0.16) : (isDark ? 0.12 : 0.07);

    return ColoredBox(
      color: t.canvas,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -120,
            left: -80,
            right: -40,
            height: intense ? 480 : 300,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.45, -0.35),
                    radius: 0.95,
                    colors: [
                      t.auraPrimary.withValues(alpha: primaryAlpha),
                      t.auraPrimary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: -80,
            right: -100,
            width: 340,
            height: intense ? 420 : 280,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.3, -0.2),
                    radius: 0.9,
                    colors: [
                      t.auraSecondary.withValues(alpha: secondaryAlpha),
                      t.auraSecondary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
