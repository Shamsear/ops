import 'package:flutter_test/flutter_test.dart';
import 'package:timemaps_app/services/api_service.dart';

void main() {
  test('ApiService verifies live Supabase connectivity and data', () async {
    // 1. Auth Login Test
    final user = await ApiService.login('ops@imlme.com', 'admin123');
    expect(user, isNotNull);
    expect(user!.role, 'OPS_ADMIN');
    print('✅ Verified Login: ${user.name} (${user.role})');

    // 2. Stores Test
    final stores = await ApiService.getStores();
    expect(stores.length, greaterThanOrEqualTo(70));
    print('✅ Verified Stores count: ${stores.length}');

    // 3. Projects Test
    final projects = await ApiService.getProjects();
    expect(projects, isNotEmpty);
    print('✅ Verified Projects count: ${projects.length}');

    // 4. Badges Test
    final badges = await ApiService.getBadges();
    expect(badges, isNotEmpty);
    print('✅ Verified Badges count: ${badges.length}');
    print('   First badge: ${badges.first.promoterName} - ${badges.first.status} at ${badges.first.storeName}');

    // 5. Live Dashboard Test (current date + verified active scheduled date)
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final dash = await ApiService.getLiveDashboard(date: today);
    expect(dash['kpis'], isNotNull);
    final kpis = dash['kpis'] as Map<String, dynamic>;
    print('✅ Verified Live Dashboard KPIs ($today): $kpis');

    // Verify real schedule data exists and embeds users/projects/stores cleanly.
    final matrix = await ApiService.getMatrix();
    final shifts = (matrix['shifts'] as List<dynamic>?) ?? [];
    expect(shifts, isNotEmpty);
    final sampleDate = shifts.first['shift_date'].toString().split('T').first;
    final sampleDash = await ApiService.getLiveDashboard(date: sampleDate);
    final sampleKpis = sampleDash['kpis'] as Map<String, dynamic>;
    print('✅ Verified Live Dashboard on active date ($sampleDate): $sampleKpis');
    expect(sampleKpis['live_stores_count'], greaterThan(0));
    expect(sampleKpis['active_promoters_count'], greaterThan(0));

    // 6. Verify new schema endpoints are live and readable via PostgREST.
    final dailyStatuses = await ApiService.getStoreDailyStatuses(date: today);
    expect(dailyStatuses, isA<List>());
    final replacements = await ApiService.getReplacements();
    expect(replacements, isA<List>());
    final stats = await ApiService.getProjectAssignmentStats();
    expect(stats.storeIdsByProject, isNotEmpty);
    expect(stats.promoterIdsByProject, isNotEmpty);
    print('✅ Verified new tables/endpoints: statuses=${dailyStatuses.length}, replacements=${replacements.length}, projectsWithShifts=${stats.storeIdsByProject.length}');
  });
}
