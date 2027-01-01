import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timemaps_app/screens/badge_tracker_screen.dart';
import 'package:timemaps_app/screens/store_management_screen.dart';
import 'package:timemaps_app/screens/supervisor_hub_screen.dart';
import 'package:timemaps_app/screens/supervisor_monitoring_screen.dart';
import 'package:timemaps_app/screens/timemap_calendar_screen.dart';
import 'package:timemaps_app/services/api_service.dart';
import 'package:timemaps_app/theme/app_theme.dart';

Widget _wrap320(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: MediaQuery(
      data: const MediaQueryData(
        size: Size(320, 840),
        textScaler: TextScaler.linear(1.5),
      ),
      child: child,
    ),
  );
}

void _setupViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(320, 840);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  setUp(() {
    ApiService.enterPreviewMode('ops@imlme.com');
  });

  tearDown(() {
    ApiService.exitPreviewMode();
  });

  testWidgets('SupervisorHubScreen supports Pending, Stores, Calendar, reached and store-live actions',
      (tester) async {
    _setupViewport(tester);
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      final sup = ApiService.enterPreviewMode('babar@imlme.com');
      await tester.pumpWidget(_wrap320(SupervisorHubScreen(supervisor: sup)));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 500));

      await tester.dragUntilVisible(
        find.text('Mandatory promoter audits'),
        find.byType(CustomScrollView),
        const Offset(0, -300),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Mandatory promoter audits'), findsOneWidget);
      expect(find.text('Complete mandatory audit'), findsWidgets);

      // Mark first promoter reached from Pending tab.
      final reachedBtn = find.text('Mark reached store');
      await tester.dragUntilVisible(
        reachedBtn.first,
        find.byType(CustomScrollView),
        const Offset(0, -250),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(reachedBtn.first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      // Scroll back to top and switch to Stores and Calendar tabs cleanly.
      tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            ).first,
          )
          .position
          .jumpTo(0);
      await tester.pump(const Duration(milliseconds: 200));
      final storesTab = find.textContaining('Stores (');
      await tester.ensureVisible(storesTab.first);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(storesTab.first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.dragUntilVisible(
        find.textContaining('Audit due').first,
        find.byType(CustomScrollView),
        const Offset(0, -300),
      );
      expect(find.textContaining('Audit due'), findsWidgets);

      tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            ).first,
          )
          .position
          .jumpTo(0);
      await tester.pump(const Duration(milliseconds: 200));
      final calTab = find.text('Calendar');
      await tester.ensureVisible(calTab.first);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(calTab.first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.dragUntilVisible(
        find.text('Assigned stores across dates'),
        find.byType(CustomScrollView),
        const Offset(0, -300),
      );
      expect(find.text('Assigned stores across dates'), findsOneWidget);
    } finally {
      FlutterError.onError = prev;
    }
    expect(errors, isEmpty, reason: '${errors.map((e) => e.exceptionAsString()).toList()}');
  });

  testWidgets('SupervisorMonitoringScreen displays supervisors, audits, and detail tabs',
      (tester) async {
    _setupViewport(tester);
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      // Submit an audit so completed audit reporting is exercised too.
      final ok = await ApiService.submitEvaluation(
        projectId: 1,
        storeId: 1,
        promoterId: 1,
        supervisorId: 2,
        grooming: 5,
        pitch: 4,
        engagement: 5,
        punctuality: 4,
        feedback: 'Great energy near the entrance.',
      );
      expect(ok, isTrue);

      await tester.pumpWidget(_wrap320(const SupervisorMonitoringScreen()));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Supervisor Monitoring'), findsOneWidget);
      await tester.dragUntilVisible(
        find.textContaining('Babar Abdul Majeed'),
        find.byType(CustomScrollView),
        const Offset(0, -300),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.textContaining('Babar Abdul Majeed'), findsWidgets);

      final detailsBtn = find.text('Details').first;
      await tester.dragUntilVisible(
        detailsBtn,
        find.byType(CustomScrollView),
        const Offset(0, -200),
      );
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(detailsBtn);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.textContaining('Stores ('), findsOneWidget);
      expect(find.textContaining('Audits ('), findsOneWidget);
      await tester.tap(find.textContaining('Audits ('));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.dragUntilVisible(
        find.text('Submitted audit reports'),
        find.byType(CustomScrollView),
        const Offset(0, -300),
      );
      expect(find.text('Submitted audit reports'), findsOneWidget);
      expect(find.textContaining('4.5/5'), findsOneWidget);
    } finally {
      FlutterError.onError = prev;
    }
    expect(errors, isEmpty, reason: '${errors.map((e) => e.exceptionAsString()).toList()}');
  });

  testWidgets('BadgeTrackerScreen shows Recruitment stage, project headcount, and Replacements tab',
      (tester) async {
    _setupViewport(tester);
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      expect(BadgeTrackerScreen.stageIndexForStatus('Pending from Recruitment'), 0);
      expect(BadgeTrackerScreen.stageIndexForStatus('Rejected'), 0);

      await tester.pumpWidget(_wrap320(const BadgeTrackerScreen()));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.textContaining('assigned promoters'), findsOneWidget);
      expect(find.textContaining('pending from Recruitment'), findsOneWidget);

      // Switch to Replacements tab.
      await tester.tap(find.textContaining('Replacements ('));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Log promoter replacement'), findsOneWidget);
      expect(find.textContaining('Neha Verma → Sony Mathew'), findsOneWidget);
    } finally {
      FlutterError.onError = prev;
    }
    expect(errors, isEmpty, reason: '${errors.map((e) => e.exceptionAsString()).toList()}');
  });

  testWidgets('StoreManagementScreen filters stores by project', (tester) async {
    _setupViewport(tester);
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      await tester.pumpWidget(_wrap320(const StoreManagementScreen()));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('All projects'), findsOneWidget);
      await tester.tap(find.text('All projects'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Nespresso Mall Activation').last);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('1 of 8 stores'), findsOneWidget);
    } finally {
      FlutterError.onError = prev;
    }
    expect(errors, isEmpty, reason: '${errors.map((e) => e.exceptionAsString()).toList()}');
  });

  testWidgets('TimeMapCalendarScreen Roster tab filters by project code', (tester) async {
    _setupViewport(tester);
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      await tester.pumpWidget(_wrap320(const TimeMapCalendarScreen()));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      await tester.ensureVisible(find.text('Roster'));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await tester.tap(find.text('Roster'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.text('IML-2026-001'), findsOneWidget);
      expect(find.text('IML-2026-002'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'IML-2026-003');
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.text('Nespresso Mall Activation'), findsOneWidget);
      expect(find.text('Almarai Dairy Sampling'), findsNothing);
    } finally {
      FlutterError.onError = prev;
    }
    expect(errors, isEmpty, reason: '${errors.map((e) => e.exceptionAsString()).toList()}');
  });
}
