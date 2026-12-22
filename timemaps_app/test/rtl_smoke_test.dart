import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timemaps_app/dev/overflow_gallery.dart';
import 'package:timemaps_app/screens/login_screen.dart';
import 'package:timemaps_app/screens/operations_menu_page.dart';
import 'package:timemaps_app/screens/ops_dashboard_screen.dart';
import 'package:timemaps_app/theme/app_theme.dart';

void main() {
  final cases = <(String, Widget)>[
    ('LoginScreen', const LoginScreen()),
    ('OperationsMenuPage', const OperationsMenuPage()),
    ('OverflowGalleryScreen', const OverflowGalleryScreen()),
    ('OpsDashboardScreen', const OpsDashboardScreen()),
  ];

  for (final (name, widget) in cases) {
    testWidgets('RTL smoke test: $name on 360x800', (tester) async {
      final origOnError = FlutterError.onError;
      final errors = <FlutterErrorDetails>[];
      FlutterError.onError = (details) => errors.add(details);

      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        FlutterError.onError = origOnError;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: widget,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(errors, isEmpty, reason: 'RTL errors in $name: $errors');
    });
  }
}
