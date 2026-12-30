import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timemaps_app/models/models.dart';
import 'package:timemaps_app/screens/create_project_page.dart';
import 'package:timemaps_app/screens/create_schedule_page.dart';
import 'package:timemaps_app/screens/ops_dashboard_screen.dart';
import 'package:timemaps_app/screens/timemap_calendar_screen.dart';
import 'package:timemaps_app/services/api_service.dart';
import 'package:timemaps_app/theme/app_theme.dart';

Widget _wrap320(Widget child, {double textScale = 1.5}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(320, 840),
        textScaler: TextScaler.linear(textScale),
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

  testWidgets(
      'OpsDashboardScreen project filter shows jump actions, hides Break None, and jumps to Matrix Details',
      (tester) async {
    _setupViewport(tester);
    final errors = <FlutterErrorDetails>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      await tester.pumpWidget(_wrap320(const OpsDashboardScreen()));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.textContaining('Break None'), findsNothing);

      // Open Project dropdown and pick an active campaign.
      await tester.ensureVisible(find.text('All projects'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('All projects'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Sadia Frozen Foods Roadshow').last);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Full schedule'), findsOneWidget);
      expect(find.text('All days & staff'), findsOneWidget);

      await tester.ensureVisible(find.text('All days & staff'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('All days & staff'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Promoters working'), findsOneWidget);
      expect(find.text('Stores covered'), findsOneWidget);
      expect(find.text('Edit campaign & dates'), findsOneWidget);
    } finally {
      FlutterError.onError = prevOnError;
    }

    expect(
      errors,
      isEmpty,
      reason: 'Unexpected error(s): ${errors.map((e) => e.exceptionAsString()).toList()}',
    );
  });

  testWidgets(
      'TimeMapCalendarScreen supports Weeks/Months/Names, caps year-boundary active dates, and expands assignments',
      (tester) async {
    _setupViewport(tester);
    final errors = <FlutterErrorDetails>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      // Seed a 0-shift campaign with alternating dates spanning a year boundary (> 8 runs).
      final emptyProj = await ApiService.createProject(
        name: 'Year End Alt Campaign',
        clientName: 'TestCo',
        startDate: '2026-12-30',
        endDate: '2027-01-30',
        activeDates: const [
          '2026-12-30',
          '2026-12-31',
          '2027-01-01',
          '2027-01-02',
          '2027-01-10',
          '2027-01-12',
          '2027-01-14',
          '2027-01-16',
          '2027-01-18',
          '2027-01-20',
          '2027-01-22',
          '2027-01-24',
          '2027-01-26',
          '2027-01-28',
        ],
      );
      expect(emptyProj, isNotNull);

      // Give promoter 1 a second store on project 1 so _ExpandableAssignmentList renders its toggle.
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      await ApiService.createBatchSchedules(
        projectId: 1,
        storeIds: const [2],
        dates: [todayStr],
        promoterId: 1,
        startTime: '10:00:00',
        endTime: '18:00:00',
      );

      await tester.pumpWidget(_wrap320(const TimeMapCalendarScreen()));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Switch to Matrix tab.
      await tester.tap(find.text('Matrix'));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Toggle Weeks, Months, Days, and Names.
      await tester.tap(find.text('Weeks'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      await tester.tap(find.text('Months'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      await tester.tap(find.text('Days'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      await tester.tap(find.text('Names'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.textContaining('Sony M.'), findsWidgets);

      // Pick the 0-shift year-boundary campaign and verify banner + chip capping + year label.
      await tester.ensureVisible(find.text('All projects'));
      await tester.tap(find.text('All projects'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Year End Alt Campaign').last);
      await tester.pumpAndSettle(const Duration(milliseconds: 300));

      expect(find.text('No shifts scheduled yet'), findsOneWidget);
      expect(find.text('30 Dec 2026–2 Jan 2027'), findsOneWidget);
      expect(find.textContaining('+3 more'), findsOneWidget);

      // Trigger back-to-back version bump via updateProject (coalesced silent reload).
      await ApiService.updateProject(projectId: emptyProj!.id, status: 'PLANNING');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Switch to Sadia Frozen Foods Roadshow and expand promoter store breakdown.
      await tester.tap(find.byTooltip('Clear project filter'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      await tester.tap(find.text('All projects'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sadia Frozen Foods Roadshow').last);
      await tester.pumpAndSettle(const Duration(milliseconds: 300));

      await tester.ensureVisible(find.text('Full details'));
      await tester.pumpAndSettle(const Duration(milliseconds: 200));
      await tester.tap(find.text('Full details'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      final expandBtn = find.textContaining('Show all 2 stores & days');
      expect(expandBtn, findsOneWidget);
      await tester.ensureVisible(expandBtn);
      await tester.tap(expandBtn);
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.text('Hide schedule'), findsOneWidget);
    } finally {
      FlutterError.onError = prevOnError;
    }

    expect(
      errors,
      isEmpty,
      reason: 'Unexpected error(s): ${errors.map((e) => e.exceptionAsString()).toList()}',
    );
  });

  testWidgets(
      'CreateProjectPage edits existing campaign dates and CreateSchedulePage applies saved activeDates',
      (tester) async {
    _setupViewport(tester);
    final errors = <FlutterErrorDetails>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      final altProj = await ApiService.createProject(
        name: 'Alt Days Edit Flow',
        clientName: 'Sadia',
        startDate: '2026-12-10',
        endDate: '2026-12-20',
        activeDates: const ['2026-12-10', '2026-12-15', '2026-12-16', '2026-12-17', '2026-12-20'],
      );
      expect(altProj, isNotNull);

      // 1. CreateProjectPage opened in edit mode.
      await tester.pumpWidget(
        _wrap320(
          CreateProjectPage(
            projectToEdit: ProjectModel(
              id: altProj!.id,
              name: altProj.name,
              clientName: altProj.clientName,
              status: altProj.status,
              startDate: altProj.startDate,
              endDate: altProj.endDate,
              activeDates: altProj.activeDates,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 300));

      expect(find.text('Edit campaign'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
      expect(find.textContaining('5 active dates'), findsOneWidget);

      // Toggle to Date range mode cleanly.
      await tester.ensureVisible(find.text('Date range'));
      await tester.pumpAndSettle(const Duration(milliseconds: 200));
      await tester.tap(find.text('Date range'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.text('Start date'), findsOneWidget);
      expect(find.text('End date'), findsOneWidget);

      // 2. CreateSchedulePage shows Apply dates banner and loads exact 5 dates.
      await tester.pumpWidget(
        _wrap320(CreateSchedulePage(preselectedProjectId: altProj.id)),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.text('5 saved campaign dates'), findsOneWidget);
      expect(find.text('Apply dates'), findsOneWidget);
      await tester.tap(find.text('Apply dates'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.textContaining('5 dates'), findsOneWidget);
    } finally {
      FlutterError.onError = prevOnError;
    }

    expect(
      errors,
      isEmpty,
      reason: 'Unexpected error(s): ${errors.map((e) => e.exceptionAsString()).toList()}',
    );
  });

  testWidgets('Duplicate project names display #id disambiguation in OpsDashboardScreen dropdown',
      (tester) async {
    _setupViewport(tester);
    final errors = <FlutterErrorDetails>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      final dupA = await ApiService.createProject(
        name: 'Duplicate Test Campaign',
        clientName: 'ClientX',
        startDate: '2026-12-01',
        endDate: '2026-12-10',
      );
      final dupB = await ApiService.createProject(
        name: 'Duplicate Test Campaign',
        clientName: 'ClientX',
        startDate: '2026-12-01',
        endDate: '2026-12-10',
      );
      expect(dupA, isNotNull);
      expect(dupB, isNotNull);

      await tester.pumpWidget(_wrap320(const OpsDashboardScreen()));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 500));

      await tester.ensureVisible(find.text('All projects'));
      await tester.tap(find.text('All projects'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.textContaining('#${dupA!.id}'), findsOneWidget);
      expect(find.textContaining('#${dupB!.id}'), findsOneWidget);
    } finally {
      FlutterError.onError = prevOnError;
    }

    expect(
      errors,
      isEmpty,
      reason: 'Unexpected error(s): ${errors.map((e) => e.exceptionAsString()).toList()}',
    );
  });
}
