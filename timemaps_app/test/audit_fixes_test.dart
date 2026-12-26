import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timemaps_app/models/models.dart';
import 'package:timemaps_app/screens/badge_tracker_screen.dart';
import 'package:timemaps_app/services/api_service.dart';
import 'package:timemaps_app/services/notification_service.dart';
import 'package:timemaps_app/theme/app_theme.dart';
import 'package:timemaps_app/utils/format_utils.dart';
import 'package:timemaps_app/widgets/widgets.dart';

void main() {
  group('ApiService.buildScheduleCsv', () {
    test('escapes RFC-4180 fields, strips timestamps, and sorts deterministically', () {
      final stores = [
        StoreModel(
          id: 2,
          storeName: 'Lulu, Al Barsha "Main"',
          retailer: 'Lulu Hypermarket',
          emirate: 'Dubai',
        ),
        StoreModel(
          id: 1,
          storeName: 'Carrefour Mall',
          retailer: 'Carrefour',
          emirate: 'Sharjah',
        ),
      ];

      final shifts = [
        {
          'store_id': 2,
          'shift_date': '2026-12-22T00:00:00Z',
          'start_time': '14:00:00',
          'end_time': '22:00:00',
          'break_timings': '17:00-17:45',
          'status': 'SCHEDULED',
          'notes': 'Line 1\nLine 2',
          'promoters': {'name': 'Amina Hassan'},
        },
        {
          'store_id': 99,
          'shift_date': '2026-12-21',
          'start_time': '10:00:00',
          'end_time': '18:00:00',
          'status': 'SCHEDULED',
        },
      ];

      final csv = ApiService.buildScheduleCsv(stores, shifts);
      final lines = csv.trimRight().split('\n');

      expect(lines.first, 'Store,Retailer,Emirate,Date,Promoter,Start,End,Break,Status,Notes');
      expect(lines[1], 'Store #99,,,2026-12-21,Unassigned,10:00:00,18:00:00,,SCHEDULED,');
      expect(
        lines.sublist(2).join('\n'),
        '"Lulu, Al Barsha ""Main""",Lulu Hypermarket,Dubai,2026-12-22,Amina Hassan,14:00:00,22:00:00,17:00-17:45,SCHEDULED,"Line 1\nLine 2"',
      );
    });
  });

  group('BadgeTrackerScreen.stageIndexForStatus', () {
    test('maps all workflow statuses to the correct progress step', () {
      expect(BadgeTrackerScreen.stageIndexForStatus('Documents ready for collection'), 1);
      expect(BadgeTrackerScreen.stageIndexForStatus('Submitted'), 1);
      expect(BadgeTrackerScreen.stageIndexForStatus('Pending with HR'), 1);
      expect(BadgeTrackerScreen.stageIndexForStatus('Pending with security'), 2);
      expect(BadgeTrackerScreen.stageIndexForStatus('Approved'), 3);
      expect(BadgeTrackerScreen.stageIndexForStatus('Rejected'), 0);
    });
  });

  group('SearchableSelectField custom submit', () {
    testWidgets('Enter submits custom value instead of hijacking partial match', (tester) async {
      String? selectedValue;
      String? customValue;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: SearchableSelectField<String>(
                label: 'Chain',
                value: selectedValue,
                allowCustomValue: true,
                options: const [
                  SearchableOption(value: 'Lulu Hypermarket', label: 'Lulu Hypermarket'),
                  SearchableOption(value: 'Lulu', label: 'Lulu'),
                ],
                onChanged: (v) => selectedValue = v,
                onCustomValueSubmitted: (v) => customValue = v,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Select Chain'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Lul');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(customValue, 'Lul');
      expect(selectedValue, 'Lul');

      // Now verify an exact match later in the list wins over an earlier substring match.
      selectedValue = null;
      customValue = null;
      await tester.tap(find.text('Select Chain'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Lulu');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(customValue, isNull);
      expect(selectedValue, 'Lulu');
    });
  });

  group('NotificationService', () {
    test('degrades safely to no-ops in test binding', () async {
      expect(await NotificationService.initialize(), isFalse);
      expect(await NotificationService.requestPermission(), isFalse);
      expect(await NotificationService.areNotificationsEnabled(), isNull);
      expect(
        await NotificationService.show(title: 'Test', body: 'Hello'),
        isFalse,
      );
    });
  });

  group('Offline preview mode and honest API errors', () {
    tearDown(ApiService.exitPreviewMode);

    test('live read throws ApiException instead of returning silent empty data', () async {
      ApiService.exitPreviewMode();
      await expectLater(
        ApiService.getLiveDashboard(),
        throwsA(isA<ApiException>()),
      );
      await expectLater(
        ApiService.login('ops@imlme.com', 'admin123'),
        throwsA(isA<ApiException>()),
      );
    });

    test('preview mode serves dated UAE sample data and supports in-memory mutations', () async {
      final user = ApiService.enterPreviewMode('ops@imlme.com');
      expect(user.role, 'OPS_ADMIN');
      expect(ApiService.isPreviewMode, isTrue);

      final dash = await ApiService.getLiveDashboard();
      final stores = dash['live_stores'] as List<LiveStoreHub>;
      final kpis = dash['kpis'] as Map<String, dynamic>;
      expect(stores, isNotEmpty);
      expect((kpis['live_stores_count'] as int), greaterThan(0));
      expect((kpis['pending_drops'] as int), greaterThan(0));

      final allStores = await ApiService.getStores();
      expect(allStores.length, greaterThanOrEqualTo(8));
      expect(allStores.any((s) => s.emirate == 'Umm Al Quwain'), isTrue);

      final badges = await ApiService.getBadges();
      expect(badges.any((b) => b.status == 'Submitted'), isTrue);

      final badgesBefore = ApiService.badgesVersion.value;
      final ok = await ApiService.updateBadgeStatus(
        badges.first.id,
        'Approved',
        clearNotes: true,
      );
      expect(ok, isTrue);
      expect(ApiService.badgesVersion.value, badgesBefore + 1);

      final storesBefore = ApiService.storesVersion.value;
      final newStore = await ApiService.createStore(
        storeName: 'Sync Test Hypermarket',
        retailer: 'Lulu Hypermarket',
        emirate: 'Dubai',
      );
      expect(newStore, isNotNull);
      expect(ApiService.storesVersion.value, storesBefore + 1);

      final masterBefore = ApiService.masterDataVersion.value;
      final newProj = await ApiService.createProject(
        name: 'Sync Campaign',
        clientName: 'IML',
        startDate: '2026-12-10',
        endDate: '2026-12-20',
        activeDates: const ['2026-12-20', '2026-12-10', '2026-12-15', '2026-12-16', '2026-12-17'],
      );
      expect(newProj, isNotNull);
      expect(newProj!.startDate, '2026-12-10');
      expect(newProj.endDate, '2026-12-20');
      expect(
        newProj.activeDates,
        ['2026-12-10', '2026-12-15', '2026-12-16', '2026-12-17', '2026-12-20'],
      );
      expect(ApiService.masterDataVersion.value, masterBefore + 1);

      final schedBeforeUpdate = ApiService.schedulesVersion.value;
      final editedProj = await ApiService.updateProject(
        projectId: newProj.id,
        activeDates: const ['2026-12-12', '2026-12-22'],
        status: 'PLANNING',
      );
      expect(editedProj, isNotNull);
      expect(editedProj!.status, 'PLANNING');
      expect(editedProj.startDate, '2026-12-12');
      expect(editedProj.endDate, '2026-12-22');
      expect(editedProj.activeDates, ['2026-12-12', '2026-12-22']);
      expect(ApiService.masterDataVersion.value, masterBefore + 2);
      expect(ApiService.schedulesVersion.value, schedBeforeUpdate + 1);

      final clearedProj = await ApiService.updateProject(
        projectId: newProj.id,
        startDate: '2026-12-01',
        endDate: '2026-12-31',
        clearActiveDates: true,
      );
      expect(clearedProj, isNotNull);
      expect(clearedProj!.activeDates, isEmpty);

      final parsed = ProjectModel.fromJson({
        'id': 99,
        'name': 'Alt Days',
        'client_name': 'Sadia',
        'status': 'ACTIVE',
        'start_date': '2026-12-10',
        'end_date': '2026-12-20',
        'active_dates': ['2026-12-17T00:00:00Z', '2026-12-10', '2026-12-10'],
      });
      expect(parsed.activeDates, ['2026-12-10', '2026-12-17']);

      final schedBefore = ApiService.schedulesVersion.value;
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      final inserted = await ApiService.createBatchSchedules(
        projectId: 1,
        storeIds: const [1],
        dates: [todayStr],
        promoterId: 1,
        startTime: '14:00:00',
        endTime: '22:00:00',
      );
      expect(inserted, 0, reason: 'Duplicate preview shift should be skipped');
      expect(ApiService.schedulesVersion.value, schedBefore);

      final dropOk = await ApiService.createDrop(
        projectId: 1,
        storeId: 1,
        supervisorId: 1,
        scheduledDate: todayStr,
        itemsManifest: '2 stands',
      );
      expect(dropOk, isTrue);
      expect(ApiService.schedulesVersion.value, schedBefore + 1);

      ApiService.exitPreviewMode();
      expect(ApiService.isPreviewMode, isFalse);
      expect(ApiService.currentUser, isNull);
    });
  });

  group('AnimatedRollingNumber', () {
    testWidgets('animates monotonically in a single Text widget without overlapping digits',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AnimatedRollingNumber(
              value: 0,
              style: TextStyle(fontSize: 24),
            ),
          ),
        ),
      );
      expect(find.byType(Text), findsOneWidget);
      expect(find.text('0'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AnimatedRollingNumber(
              value: 25,
              style: TextStyle(fontSize: 24),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      // Exactly one Text node exists mid-transition (zero stacked ghost numbers).
      final textWidgets = tester.widgetList<Text>(find.byType(Text)).toList();
      expect(textWidgets.length, 1);
      final midValue = int.tryParse(textWidgets.first.data ?? '');
      expect(midValue, isNotNull);
      expect(midValue!, greaterThan(0));
      expect(midValue, lessThan(25));

      await tester.pumpAndSettle();
      expect(find.byType(Text), findsOneWidget);
      expect(find.text('25'), findsOneWidget);
    });
  });

  group('formatBreakTimings', () {
    test('hides empty and placeholder values while preserving real break times', () {
      expect(formatBreakTimings(null), isNull);
      expect(formatBreakTimings(''), isNull);
      expect(formatBreakTimings('None'), isNull);
      expect(formatBreakTimings('  none  '), isNull);
      expect(formatBreakTimings('No break'), isNull);
      expect(formatBreakTimings('N/A'), isNull);
      expect(formatBreakTimings('-'), isNull);
      expect(formatBreakTimings('17:00 – 17:45'), '17:00 – 17:45');
    });
  });
}
