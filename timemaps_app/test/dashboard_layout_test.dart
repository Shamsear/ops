import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timemaps_app/models/models.dart';
import 'package:timemaps_app/screens/ops_dashboard_screen.dart';
import 'package:timemaps_app/screens/supervisor_hub_screen.dart';
import 'package:timemaps_app/theme/app_theme.dart';
import 'package:timemaps_app/widgets/app_bottom_nav.dart';

void main() {
  for (int tab = 0; tab < 4; tab++) {
    testWidgets('OpsDashboardScreen tab $tab phone 360px zero errors', (tester) async {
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
          darkTheme: AppTheme.darkTheme,
          home: OpsDashboardScreen(initialTab: tab),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(AppBottomNav), findsOneWidget);
      expect(errors, isEmpty, reason: 'Tab $tab errors: $errors');
    });
  }

  testWidgets('OpsDashboardScreen uses NavigationRail on 840px tablet', (tester) async {
    final origOnError = FlutterError.onError;
    final errors = <FlutterErrorDetails>[];
    FlutterError.onError = (details) => errors.add(details);

    tester.view.physicalSize = const Size(840, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      FlutterError.onError = origOnError;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const OpsDashboardScreen(initialTab: 0),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(AppNavRail), findsOneWidget);
    expect(errors, isEmpty, reason: 'Tablet errors: $errors');
  });

  testWidgets('SupervisorHubScreen phone 360px zero errors', (tester) async {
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

    final dummyUser = UserModel(
      id: 1,
      name: 'Babar Supervisor',
      role: 'SUPERVISOR',
      phone: '+971501234567',
      email: 'babar@imlme.com',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: SupervisorHubScreen(supervisor: dummyUser),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(errors, isEmpty, reason: 'SupervisorHub errors: $errors');
  });
}
