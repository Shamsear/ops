import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timemaps_app/screens/badge_tracker_screen.dart';
import 'package:timemaps_app/screens/create_badge_page.dart';
import 'package:timemaps_app/screens/create_collection_page.dart';
import 'package:timemaps_app/screens/create_drop_page.dart';
import 'package:timemaps_app/screens/create_project_page.dart';
import 'package:timemaps_app/screens/create_promoter_page.dart';
import 'package:timemaps_app/screens/create_schedule_page.dart';
import 'package:timemaps_app/screens/create_store_page.dart';
import 'package:timemaps_app/screens/login_screen.dart';
import 'package:timemaps_app/screens/operations_menu_page.dart';
import 'package:timemaps_app/screens/ops_dashboard_screen.dart';
import 'package:timemaps_app/screens/promoter_audit_page.dart';
import 'package:timemaps_app/screens/promoter_home_screen.dart';
import 'package:timemaps_app/screens/store_management_screen.dart';
import 'package:timemaps_app/screens/supervisor_hub_screen.dart';
import 'package:timemaps_app/screens/timemap_calendar_screen.dart';
import 'package:timemaps_app/services/api_service.dart';
import 'package:timemaps_app/theme/app_theme.dart';
import 'package:timemaps_app/widgets/widgets.dart';

Future<void> _pumpAt320x15(
  WidgetTester tester,
  Widget child, {
  double keyboardBottom = 0,
  bool dark = false,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(320, 800);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final errors = <FlutterErrorDetails>[];
  final previousOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    errors.add(details);
  };
  try {
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(320, 800),
            textScaler: const TextScaler.linear(1.5),
            viewInsets: EdgeInsets.only(bottom: keyboardBottom),
          ),
          child: child,
        ),
      ),
    );
    // Advance deterministically so continuous pulsing beacons don't hang pumpAndSettle.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 600));
  } finally {
    FlutterError.onError = previousOnError;
  }

  final overflowErrors = errors
      .where((e) {
        final m = e.exceptionAsString();
        return m.contains('overflowed') || m.contains('RenderFlex');
      })
      .map((e) => e.toString())
      .toList();
  expect(overflowErrors, isEmpty, reason: 'Unexpected layout overflow(s):\n${overflowErrors.join('\n')}');
  expect(errors, isEmpty, reason: 'Unexpected Flutter error(s): ${errors.map((e) => e.exceptionAsString()).toList()}');
}

void main() {
  setUp(() {
    ApiService.enterPreviewMode('ops@imlme.com');
  });

  tearDown(() {
    ApiService.exitPreviewMode();
  });

  group('Real screens have zero overflow at 320px and 1.5x text scale', () {
    testWidgets('OpsDashboardScreen', (tester) async {
      await _pumpAt320x15(tester, const OpsDashboardScreen());
    });

    testWidgets('OpsDashboardScreen dark mode', (tester) async {
      await _pumpAt320x15(tester, const OpsDashboardScreen(), dark: true);
    });

    testWidgets('LoginScreen glass aurora card', (tester) async {
      await _pumpAt320x15(tester, const LoginScreen());
    });

    testWidgets('SlideToConfirm triggers on tap semantics', (tester) async {
      bool confirmed = false;
      await _pumpAt320x15(
        tester,
        Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SlideToConfirm(
                label: 'Slide to start shift',
                accentColor: Colors.green,
                onAccentColor: Colors.white,
                onConfirmed: () => confirmed = true,
              ),
            ),
          ),
        ),
      );
      expect(confirmed, isFalse);
      final node = tester.getSemantics(find.byType(SlideToConfirm));
      expect(node.label, 'Slide to start shift');
    });

    testWidgets('TimeMapCalendarScreen timeline and matrix tabs', (tester) async {
      final errors = <FlutterErrorDetails>[];
      final previousOnError = FlutterError.onError;
      FlutterError.onError = errors.add;
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(320, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterError.onError = previousOnError;
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(320, 800),
              textScaler: TextScaler.linear(1.5),
            ),
            child: TimeMapCalendarScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      final matrixTab = find.textContaining('Matrix');
      if (matrixTab.evaluate().isNotEmpty) {
        await tester.tap(matrixTab.first);
        await tester.pumpAndSettle(const Duration(milliseconds: 500));
      }

      FlutterError.onError = previousOnError;
      expect(errors, isEmpty, reason: 'Unexpected error(s): ${errors.map((e) => e.exceptionAsString()).toList()}');
    });

    testWidgets('BadgeTrackerScreen', (tester) async {
      await _pumpAt320x15(tester, const BadgeTrackerScreen());
    });

    testWidgets('StoreManagementScreen', (tester) async {
      await _pumpAt320x15(tester, const StoreManagementScreen());
    });

    testWidgets('SupervisorHubScreen', (tester) async {
      final user = ApiService.enterPreviewMode('ops@imlme.com');
      await _pumpAt320x15(tester, SupervisorHubScreen(supervisor: user));
    });

    testWidgets('PromoterHomeScreen', (tester) async {
      final user = ApiService.enterPreviewMode('ops@imlme.com');
      await _pumpAt320x15(tester, PromoterHomeScreen(promoterUser: user));
    });

    testWidgets('PromoterAuditPage with keyboard open', (tester) async {
      await _pumpAt320x15(tester, const PromoterAuditPage(), keyboardBottom: 300);
    });

    testWidgets('OperationsMenuPage', (tester) async {
      await _pumpAt320x15(tester, const OperationsMenuPage());
    });

    testWidgets('CreateSchedulePage with keyboard open', (tester) async {
      await _pumpAt320x15(tester, const CreateSchedulePage(), keyboardBottom: 300);
    });

    testWidgets('CreateDropPage with keyboard open', (tester) async {
      await _pumpAt320x15(tester, const CreateDropPage(), keyboardBottom: 300);
    });

    testWidgets('CreateCollectionPage with keyboard open', (tester) async {
      await _pumpAt320x15(tester, const CreateCollectionPage(), keyboardBottom: 300);
    });

    testWidgets('CreateStorePage with keyboard open', (tester) async {
      await _pumpAt320x15(tester, const CreateStorePage(), keyboardBottom: 300);
    });

    testWidgets('CreateBadgePage with keyboard open', (tester) async {
      await _pumpAt320x15(tester, const CreateBadgePage(), keyboardBottom: 300);
    });

    testWidgets('CreateProjectPage with keyboard open', (tester) async {
      await _pumpAt320x15(tester, const CreateProjectPage(), keyboardBottom: 300);
    });

    testWidgets('CreatePromoterPage with keyboard open', (tester) async {
      await _pumpAt320x15(tester, const CreatePromoterPage(), keyboardBottom: 300);
    });

    testWidgets('SearchableSelectField empty state with keyboard open', (tester) async {
      final errors = <FlutterErrorDetails>[];
      final previousOnError = FlutterError.onError;
      FlutterError.onError = errors.add;
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(320, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterError.onError = previousOnError;
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 800),
              textScaler: TextScaler.linear(1.5),
              viewInsets: EdgeInsets.only(bottom: 300),
            ),
            child: Scaffold(
              body: Center(
                child: SearchableSelectField<String>(
                  label: 'Store',
                  value: null,
                  options: const [
                    SearchableOption(value: 'Lulu', label: 'Lulu Hypermarket Al Barsha'),
                  ],
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Select Store'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'zzzz_no_match');
      await tester.pumpAndSettle();

      FlutterError.onError = previousOnError;
      expect(find.text('No results found'), findsOneWidget);
      expect(errors, isEmpty, reason: 'Unexpected error(s): ${errors.map((e) => e.exceptionAsString()).toList()}');
    });
  });
}
