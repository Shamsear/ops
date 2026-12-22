import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timemaps_app/utils/format_utils.dart';

void main() {
  test('formatTimeSafe handles valid, short, and empty strings without throwing', () {
    expect(formatTimeSafe('14:00:00'), '14:00');
    expect(formatTimeSafe('9:5'), '9:5');
    expect(formatTimeSafe(''), '—');
  });

  test('formatShiftRange joins safe times with en-dash', () {
    expect(formatShiftRange('14:00:00', '22:00:00'), '14:00 – 22:00');
    expect(formatShiftRange('', '22:00:00'), '— – 22:00');
  });

  test('formatRoleLabel maps backend enums to human labels', () {
    expect(formatRoleLabel('OPS_ADMIN'), 'Ops Director');
    expect(formatRoleLabel('SUPERVISOR'), 'Supervisor');
    expect(formatRoleLabel('PROMOTER'), 'Promoter');
    expect(formatRoleLabel('CUSTOM_ROLE'), 'Custom role');
    expect(formatRoleLabel(''), 'Operator');
  });

  test('timeAwareGreeting picks correct band by hour', () {
    expect(timeAwareGreeting(DateTime(2026, 12, 22, 8)), 'Good morning');
    expect(timeAwareGreeting(DateTime(2026, 12, 22, 14)), 'Good afternoon');
    expect(timeAwareGreeting(DateTime(2026, 12, 22, 20)), 'Good evening');
  });

  testWidgets('appMotionDuration honors disableAnimations', (tester) async {
    late Duration reduced;
    late Duration normal;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (context) {
            reduced = appMotionDuration(context, 200);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: false),
        child: Builder(
          builder: (context) {
            normal = appMotionDuration(context, 200);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(reduced, Duration.zero);
    expect(normal, const Duration(milliseconds: 200));
  });
}
