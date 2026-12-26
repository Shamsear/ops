import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Shared lazy loader for the single-pass Impeller crystal-clear glass shader.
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
      _listeners.clear();
    });
  }
}

/// Crystal-clear iOS 26-style Liquid Glass primitive engineered for 60/120Hz scrolling.
///
/// Key differences from heavy frosted blur:
/// - Low tint opacity (35–43%) so background content stays visibly glassy, not milky frost
/// - Single fast GPU pass (shader refraction OR crisp low-sigma blur = 8px, never stacked!)
/// - Sharp curved specular meniscus highlight + glossy edge rim
/// - Wrapped in RepaintBoundary to isolate raster work from scrolling lists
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
    this.borderRadius = 30.0,
    this.padding,
    this.blurSigma = 14.0,
    this.refractStrength = 12.0,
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
                      blurRadius: 20,
                      offset: Offset(0, 8),
                    ),
                  ]
                : const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x18000000),
                      blurRadius: 20,
                      spreadRadius: -4,
                      offset: Offset(0, 8),
                    ),
                  ]))
        : const <BoxShadow>[];

    final content = Stack(
      children: [
        // Glossy wet-glass curved top meniscus reflection (NOT milky frost!)
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? [
                          Colors.white.withValues(alpha: 0.14),
                          Colors.white.withValues(alpha: 0.02),
                          Colors.transparent,
                          Colors.white.withValues(alpha: 0.04),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.42),
                          Colors.white.withValues(alpha: 0.06),
                          Colors.transparent,
                          Colors.white.withValues(alpha: 0.14),
                        ],
                  stops: const [0.0, 0.28, 0.72, 1.0],
                ),
              ),
            ),
          ),
        ),
        // Razor-sharp refractive specular edge rim
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _GlassRimPainter(
                radius: widget.borderRadius,
                topColor: t.glassRimTop,
                bottomColor: t.glassRimBottom,
                strokeWidth: 1.0,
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
      final s = _shader!;
      s.setFloat(2, 0.0);
      s.setFloat(3, 0.0);
      s.setFloat(4, widget.borderRadius);
      s.setFloat(5, widget.refractStrength);
      // Balanced optical tint keeps scrolled text softly diffused while labels stay sharp.
      s.setFloat(6, isDark ? 0.56 : 0.62);
      s.setFloat(7, tintColor.r);
      s.setFloat(8, tintColor.g);
      s.setFloat(9, tintColor.b);
      s.setFloat(10, 1.0);
      s.setFloat(11, isDark ? 1.0 : 0.0);

      // Single fast GPU shader pass (no double blur+shader compose!)
      filtered = BackdropFilter(
        filter: ui.ImageFilter.shader(s),
        child: content,
      );
    } else {
      filtered = BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: widget.blurSigma,
          sigmaY: widget.blurSigma,
          tileMode: TileMode.clamp,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(color: tintColor),
          child: content,
        ),
      );
    }

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: shadows,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: filtered,
        ),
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
        colors: [
          topColor,
          topColor.withValues(alpha: topColor.a * 0.18),
          bottomColor,
          topColor.withValues(alpha: topColor.a * 0.35),
        ],
        stops: const [0.0, 0.40, 0.72, 1.0],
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

/// Clean neutral canvas backdrop. Keeps content screens free of distracting
/// glowing blobs; adds only a whisper-subtle luminance gradient on Login.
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
    if (!intense) {
      return ColoredBox(color: t.canvas, child: child);
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: t.canvas,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -160,
            left: -60,
            right: -60,
            height: 440,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.0, -0.4),
                    radius: 0.9,
                    colors: [
                      isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.black.withValues(alpha: 0.03),
                      Colors.transparent,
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
