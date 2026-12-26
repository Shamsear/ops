import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timemaps_app/theme/app_theme.dart';

double _channel(int v) {
  final s = v / 255.0;
  return s <= 0.04045 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
}

double _luminance(Color c) =>
    0.2126 * _channel((c.r * 255.0).round().clamp(0, 255)) +
    0.7152 * _channel((c.g * 255.0).round().clamp(0, 255)) +
    0.0722 * _channel((c.b * 255.0).round().clamp(0, 255));

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void _verifyTokens(AppTokens t, String mode) {
  expect(_contrast(t.textPrimary, t.canvas), greaterThanOrEqualTo(4.5), reason: '$mode textPrimary/canvas');
  expect(_contrast(t.textPrimary, t.surface), greaterThanOrEqualTo(4.5), reason: '$mode textPrimary/surface');
  expect(_contrast(t.textSecondary, t.canvas), greaterThanOrEqualTo(4.5), reason: '$mode textSecondary/canvas');
  expect(_contrast(t.textMuted, t.surface), greaterThanOrEqualTo(4.5), reason: '$mode textMuted/surface');
  expect(_contrast(t.textMuted, t.surfaceSubtle), greaterThanOrEqualTo(4.5), reason: '$mode textMuted/surfaceSubtle');
  expect(_contrast(t.onInkPrimary, t.inkPrimary), greaterThanOrEqualTo(4.5), reason: '$mode onInk/ink');
  expect(_contrast(t.accent, t.surface), greaterThanOrEqualTo(4.5), reason: '$mode accent/surface');
  expect(_contrast(t.accent, t.accentSoft), greaterThanOrEqualTo(4.5), reason: '$mode accent/accentSoft');
  expect(_contrast(t.success, t.successSoft), greaterThanOrEqualTo(4.5), reason: '$mode success/successSoft');
  expect(_contrast(t.warning, t.warningSoft), greaterThanOrEqualTo(4.5), reason: '$mode warning/warningSoft');
  expect(_contrast(t.danger, t.dangerSoft), greaterThanOrEqualTo(4.5), reason: '$mode danger/dangerSoft');
}

void main() {
  test('Light and Dark AppTokens meet WCAG AA (>= 4.5:1)', () {
    _verifyTokens(AppTheme.lightTokens, 'light');
    _verifyTokens(AppTheme.darkTokens, 'dark');
  });

  test('AppText enforces 11sp minimum floor', () {
    expect(AppText.overline.fontSize, greaterThanOrEqualTo(11.0));
    expect(AppText.caption.fontSize, greaterThanOrEqualTo(11.0));
    expect(AppText.label.fontSize, greaterThanOrEqualTo(11.0));
  });
}
