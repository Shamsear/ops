import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// Tactile Bencho-style slide-to-confirm capsule with 1:1 pointer tracking,
/// rubber-banding past limits, velocity handoff spring snap, and screen-reader tap action.
class SlideToConfirm extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color accentColor;
  final Color onAccentColor;
  final VoidCallback onConfirmed;
  final double height;

  const SlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.icon = Icons.arrow_forward_rounded,
    required this.accentColor,
    required this.onAccentColor,
    this.height = 56.0,
  });

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _dragPx = 0.0;
  double _maxDrag = 1.0;
  bool _isDragging = false;
  bool _triggered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this)
      ..addListener(() {
        setState(() => _dragPx = _controller.value);
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _snapBack(double velocityPx) {
    final sim = SpringSimulation(
      AppMotion.expressiveSpring,
      _dragPx,
      0.0,
      velocityPx,
    );
    _controller.animateWith(sim);
  }

  void _complete(double velocityPx) {
    if (_triggered) return;
    _triggered = true;
    AppHaptics.confirm();
    final sim = SpringSimulation(
      AppMotion.standardSpring,
      _dragPx,
      _maxDrag,
      velocityPx.clamp(0.0, 2000.0),
    );
    _controller.animateWith(sim).whenComplete(() {
      if (!mounted) return;
      widget.onConfirmed();
      // Reset cleanly so control stays ready if state toggles (e.g. Start -> End Shift).
      Future<void>.delayed(const Duration(milliseconds: 220), () {
        if (!mounted) return;
        setState(() {
          _triggered = false;
          _dragPx = 0.0;
        });
        _controller.value = 0.0;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    const pad = 4.0;
    final knobSize = widget.height - (pad * 2);

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: widget.label,
      hint: 'Slide across to confirm, or double-tap.',
      onTap: () {
        AppHaptics.confirm();
        widget.onConfirmed();
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          _maxDrag = (constraints.maxWidth - knobSize - pad * 2).clamp(1.0, 2000.0);
          final progress = (_dragPx / _maxDrag).clamp(0.0, 1.0);
          final isRtl = Directionality.of(context) == TextDirection.rtl;

          return Container(
            height: widget.height,
            decoration: BoxDecoration(
              color: t.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppRadius.full),
              border: Border.all(
                color: widget.accentColor.withValues(alpha: 0.22 + progress * 0.35),
                width: 1.0,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Expanding fill behind thumb
                Align(
                  alignment: isRtl ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    width: (knobSize + pad * 2 + _dragPx).clamp(0.0, constraints.maxWidth),
                    height: widget.height,
                    decoration: BoxDecoration(
                      color: widget.accentColor.withValues(alpha: 0.14 + progress * 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                ),
                // Prompt label fades cleanly as thumb glides across
                Opacity(
                  opacity: (1.0 - progress * 1.65).clamp(0.0, 1.0),
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(start: knobSize + 8, end: 18),
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyBold.copyWith(color: t.textPrimary),
                    ),
                  ),
                ),
                // Draggable spring thumb
                Positioned(
                  top: pad,
                  left: isRtl ? null : (pad + _dragPx),
                  right: isRtl ? (pad + _dragPx) : null,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (_) {
                      if (_triggered) return;
                      _controller.stop();
                      _isDragging = true;
                      AppHaptics.light();
                    },
                    onHorizontalDragUpdate: (details) {
                      if (!_isDragging || _triggered) return;
                      final delta = isRtl ? -details.delta.dx : details.delta.dx;
                      final raw = _dragPx + delta;
                      double next;
                      if (raw < 0) {
                        // Logarithmic rubber-banding past left edge
                        next = -20.0 * (1.0 - 1.0 / ((-raw) * 0.04 + 1.0));
                      } else if (raw > _maxDrag) {
                        final over = raw - _maxDrag;
                        next = _maxDrag + 16.0 * (1.0 - 1.0 / (over * 0.05 + 1.0));
                      } else {
                        next = raw;
                      }
                      setState(() => _dragPx = next);
                    },
                    onHorizontalDragEnd: (details) {
                      if (!_isDragging || _triggered) return;
                      _isDragging = false;
                      final vx = isRtl
                          ? -details.velocity.pixelsPerSecond.dx
                          : details.velocity.pixelsPerSecond.dx;
                      if (_dragPx >= _maxDrag * 0.72 || vx > 650.0) {
                        _complete(vx);
                      } else {
                        _snapBack(vx);
                      }
                    },
                    child: AnimatedScale(
                      scale: _isDragging ? 1.05 : 1.0,
                      duration: AppMotion.pressDown,
                      curve: AppMotion.easeOutStrong,
                      child: Container(
                        width: knobSize,
                        height: knobSize,
                        decoration: BoxDecoration(
                          color: widget.accentColor,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: widget.accentColor.withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          progress > 0.72 ? Icons.check_rounded : widget.icon,
                          color: widget.onAccentColor,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
