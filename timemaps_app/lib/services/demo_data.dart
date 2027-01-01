import 'package:intl/intl.dart';
import '../models/models.dart';

/// In-memory UAE sample dataset used ONLY when the user explicitly enters
/// Offline Preview mode from the demo accounts sheet.
///
/// Dates are generated relative to `DateTime.now()` so the dashboard always
/// displays active deployments on the day the client opens the preview.
class DemoData {
  DemoData._();

  static final List<UserModel> _users = [
    UserModel(
      id: 1,
      name: 'Operations Director',
      email: 'ops@imlme.com',
      phone: '+971 50 100 0001',
      role: 'OPS_ADMIN',
    ),
    UserModel(
      id: 2,
      name: 'Babar Abdul Majeed',
      email: 'babar@imlme.com',
      phone: '+971 50 200 0002',
      role: 'SUPERVISOR',
    ),
    UserModel(
      id: 3,
      name: 'Jasheer Kanhirathil',
      email: 'jasheer@imlme.com',
      phone: '+971 50 300 0003',
      role: 'SUPERVISOR',
    ),
    UserModel(
      id: 22,
      name: 'Sony Mathew',
      email: 'sony@imlme.com',
      phone: '+971 55 400 0022',
      role: 'PROMOTER',
    ),
  ];

  static bool _seeded = false;
  static int _nextId = 1000;

  static late List<ProjectModel> _projects;
  static late List<StoreModel> _stores;
  static late List<PromoterModel> _promoters;
  static late List<BadgeModel> _badges;
  static late List<LogisticsDropItem> _drops;
  static late List<LogisticsCollectionItem> _collections;
  static late List<Map<String, dynamic>> _shifts;
  static late List<Map<String, dynamic>> _evaluations;
  static late Map<String, StoreDailyStatusModel> _dailyStatuses;
  static late List<PromoterReplacementModel> _replacements;

  static String _fmtDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  static void ensureSeeded() {
    if (_seeded) return;
    _seeded = true;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    _projects = [
      ProjectModel(
        id: 1,
        projectCode: 'IML-2026-001',
        name: 'Sadia Frozen Foods Roadshow',
        clientName: 'BRF Middle East',
        status: 'ACTIVE',
      ),
      ProjectModel(
        id: 2,
        projectCode: 'IML-2026-002',
        name: 'Almarai Dairy Sampling',
        clientName: 'Almarai',
        status: 'ACTIVE',
      ),
      ProjectModel(
        id: 3,
        projectCode: 'IML-2026-003',
        name: 'Nespresso Mall Activation',
        clientName: 'Nestle UAE',
        status: 'ACTIVE',
      ),
    ];

    _stores = [
      StoreModel(
        id: 1,
        storeName: 'Lulu Hypermarket - Al Barsha',
        retailer: 'Lulu Hypermarket',
        emirate: 'Dubai',
        chain: 'Lulu Hypermarket',
        city: 'Al Barsha 1',
        customerCode: '10482',
        branchCode: 'DXB-04',
        smnContact: 'Arjun Nair',
        merchandiserLead: 'Babar Abdul Majeed',
        contactPerson: 'Rashid Khan',
        contactPhone: '+971 50 510 1001',
      ),
      StoreModel(
        id: 2,
        storeName: 'Carrefour Mall of the Emirates',
        retailer: 'Carrefour',
        emirate: 'Dubai',
        chain: 'Carrefour',
        city: 'Al Barsha',
        customerCode: '20118',
        branchCode: 'DXB-09',
        smnContact: 'Nadia Al Suwaidi',
        merchandiserLead: 'Babar Abdul Majeed',
        contactPerson: 'Tariq Mahmood',
        contactPhone: '+971 50 510 1002',
      ),
      StoreModel(
        id: 3,
        storeName: 'Lulu Hypermarket - Al Wahda Mall',
        retailer: 'Lulu Hypermarket',
        emirate: 'Abu Dhabi',
        chain: 'Lulu Hypermarket',
        city: 'Al Wahda',
        customerCode: '10519',
        branchCode: 'AUH-02',
        smnContact: 'Faisal Rahman',
        merchandiserLead: 'Jasheer Kanhirathil',
        contactPerson: 'Salim Saeed',
        contactPhone: '+971 50 510 1003',
      ),
      StoreModel(
        id: 4,
        storeName: 'Carrefour City Centre Sharjah',
        retailer: 'Carrefour',
        emirate: 'Sharjah',
        chain: 'Carrefour',
        city: 'Al Majaz',
        customerCode: '20304',
        branchCode: 'SHJ-01',
        smnContact: 'Imran Qureshi',
        merchandiserLead: 'Babar Abdul Majeed',
        contactPerson: 'Omar Farooq',
        contactPhone: '+971 50 510 1004',
      ),
      StoreModel(
        id: 5,
        storeName: 'Spinneys Umm Suqeim',
        retailer: 'Spinneys',
        emirate: 'Dubai',
        chain: 'Spinneys',
        city: 'Umm Suqeim',
        customerCode: '30012',
        branchCode: 'DXB-14',
        smnContact: 'Claire Bennett',
        merchandiserLead: 'Babar Abdul Majeed',
        contactPerson: 'Hassan Ali',
        contactPhone: '+971 50 510 1005',
      ),
      StoreModel(
        id: 6,
        storeName: 'Union Coop - Al Warqa',
        retailer: 'Union Coop',
        emirate: 'Dubai',
        chain: 'Union Coop',
        city: 'Al Warqa',
        customerCode: '40055',
        branchCode: 'DXB-17',
        smnContact: 'Khalid Al Mansoori',
        merchandiserLead: 'Jasheer Kanhirathil',
        contactPerson: 'Bilal Ahmed',
        contactPhone: '+971 50 510 1006',
      ),
      StoreModel(
        id: 7,
        storeName: 'Nesto Hypermarket - Al Nuaimiya',
        retailer: 'Nesto',
        emirate: 'Ajman',
        chain: 'Nesto',
        city: 'Al Nuaimiya',
        customerCode: '50108',
        branchCode: 'AJM-01',
        smnContact: 'Deepak Menon',
        merchandiserLead: 'Jasheer Kanhirathil',
        contactPerson: 'Zaid Iqbal',
        contactPhone: '+971 50 510 1007',
      ),
      StoreModel(
        id: 8,
        storeName: 'Lulu Hypermarket - Umm Al Quwain',
        retailer: 'Lulu Hypermarket',
        emirate: 'Umm Al Quwain',
        chain: 'Lulu Hypermarket',
        city: 'Al Salamah',
        customerCode: '10844',
        branchCode: 'UAQ-01',
        smnContact: 'Rami Haddad',
        merchandiserLead: 'Jasheer Kanhirathil',
        contactPerson: 'Nabil Yousuf',
        contactPhone: '+971 50 510 1008',
      ),
    ];

    _promoters = [
      PromoterModel(id: 1, name: 'Sony Mathew', phone: '+971 55 400 0022', nationality: 'Indian'),
      PromoterModel(id: 2, name: 'Amina Hassan', phone: '+971 55 400 0102', nationality: 'Egyptian'),
      PromoterModel(id: 3, name: 'Maria Santos', phone: '+971 55 400 0103', nationality: 'Filipino'),
      PromoterModel(id: 4, name: 'Fatima Al Zaabi', phone: '+971 55 400 0104', nationality: 'Emirati'),
      PromoterModel(id: 5, name: 'Neha Verma', phone: '+971 55 400 0105', nationality: 'Indian'),
      PromoterModel(id: 6, name: 'Lina Haddad', phone: '+971 55 400 0106', nationality: 'Lebanese'),
    ];

    _badges = [
      BadgeModel(
        id: 1,
        promoterName: 'Sony Mathew',
        promoterId: 1,
        projectId: 1,
        projectName: 'Sadia Frozen Foods Roadshow',
        storeId: 1,
        storeName: 'Lulu Hypermarket - Al Barsha',
        retailer: 'Lulu Hypermarket',
        emirate: 'Dubai',
        status: 'Approved',
        submittedBy: 'Babar Abdul Majeed',
        badgeNumber: 'LULU-DXB-4012',
        notes: 'Cleared for full campaign period.',
        createdAt: today.subtract(const Duration(days: 5)).toIso8601String(),
      ),
      BadgeModel(
        id: 2,
        promoterName: 'Amina Hassan',
        promoterId: 2,
        projectId: 2,
        projectName: 'Almarai Dairy Sampling',
        storeId: 2,
        storeName: 'Carrefour Mall of the Emirates',
        retailer: 'Carrefour',
        emirate: 'Dubai',
        status: 'Pending with security',
        submittedBy: 'Operations Director',
        notes: 'Submitted health card and Emirates ID copy.',
        createdAt: today.subtract(const Duration(days: 3)).toIso8601String(),
      ),
      BadgeModel(
        id: 3,
        promoterName: 'Maria Santos',
        promoterId: 3,
        projectId: 1,
        projectName: 'Sadia Frozen Foods Roadshow',
        storeId: 3,
        storeName: 'Lulu Hypermarket - Al Wahda Mall',
        retailer: 'Lulu Hypermarket',
        emirate: 'Abu Dhabi',
        status: 'Pending with HR',
        submittedBy: 'Jasheer Kanhirathil',
        createdAt: today.subtract(const Duration(days: 2)).toIso8601String(),
      ),
      BadgeModel(
        id: 4,
        promoterName: 'Fatima Al Zaabi',
        promoterId: 4,
        projectId: 3,
        projectName: 'Nespresso Mall Activation',
        storeId: 5,
        storeName: 'Spinneys Umm Suqeim',
        retailer: 'Spinneys',
        emirate: 'Dubai',
        status: 'Submitted',
        submittedBy: 'Babar Abdul Majeed',
        createdAt: today.subtract(const Duration(days: 1)).toIso8601String(),
      ),
      BadgeModel(
        id: 5,
        promoterName: 'Neha Verma',
        promoterId: 5,
        projectId: 2,
        projectName: 'Almarai Dairy Sampling',
        storeId: 4,
        storeName: 'Carrefour City Centre Sharjah',
        retailer: 'Carrefour',
        emirate: 'Sharjah',
        status: 'Documents ready for collection',
        submittedBy: 'Operations Director',
        createdAt: today.toIso8601String(),
      ),
      BadgeModel(
        id: 6,
        promoterName: 'Lina Haddad',
        promoterId: 6,
        projectId: 3,
        projectCode: 'IML-2026-003',
        projectName: 'Nespresso Mall Activation',
        storeId: 7,
        storeName: 'Nesto Hypermarket - Al Nuaimiya',
        retailer: 'Nesto',
        emirate: 'Ajman',
        status: 'Rejected',
        submittedBy: 'Jasheer Kanhirathil',
        notes: 'Expired food hygiene certificate — resubmission needed.',
        createdAt: today.subtract(const Duration(days: 4)).toIso8601String(),
      ),
      BadgeModel(
        id: 7,
        promoterName: 'Nadia Karim',
        promoterId: null,
        projectId: 1,
        projectCode: 'IML-2026-001',
        projectName: 'Sadia Frozen Foods Roadshow',
        storeId: 1,
        storeName: 'Lulu Hypermarket - Al Barsha',
        retailer: 'Lulu Hypermarket',
        emirate: 'Dubai',
        status: 'Pending from Recruitment',
        submittedBy: 'Operations Director',
        notes: 'Awaiting Emirates ID & food hygiene card from Recruitment.',
        createdAt: today.toIso8601String(),
      ),
    ];

    final todayStr = _fmtDate(today);
    _drops = [
      LogisticsDropItem(
        id: 1,
        projectId: 1,
        projectName: 'Sadia Frozen Foods Roadshow',
        storeId: 1,
        storeName: 'Lulu Hypermarket - Al Barsha',
        emirate: 'Dubai',
        supervisorName: 'Babar Abdul Majeed',
        scheduledDate: todayStr,
        itemsManifest: '1x Pop-up display stand, 2x Rollup banners, 5x Sampling cartons',
        status: 'PENDING',
      ),
      LogisticsDropItem(
        id: 2,
        projectId: 2,
        projectName: 'Almarai Dairy Sampling',
        storeId: 3,
        storeName: 'Lulu Hypermarket - Al Wahda Mall',
        emirate: 'Abu Dhabi',
        supervisorName: 'Jasheer Kanhirathil',
        scheduledDate: todayStr,
        itemsManifest: 'Chiller POSM kit, Leaflets and vouchers',
        status: 'PENDING',
      ),
      LogisticsDropItem(
        id: 3,
        projectId: 3,
        projectName: 'Nespresso Mall Activation',
        storeId: 5,
        storeName: 'Spinneys Umm Suqeim',
        emirate: 'Dubai',
        supervisorName: 'Babar Abdul Majeed',
        scheduledDate: todayStr,
        itemsManifest: '1x Branded podium',
        status: 'DELIVERED',
      ),
    ];

    _collections = [
      LogisticsCollectionItem(
        id: 1,
        projectId: 2,
        projectName: 'Almarai Dairy Sampling',
        storeId: 4,
        storeName: 'Carrefour City Centre Sharjah',
        emirate: 'Sharjah',
        supervisorName: 'Babar Abdul Majeed',
        scheduledDate: todayStr,
        itemsToCollect: '2x Rollup banners, Remaining stock and samples',
        status: 'PENDING',
      ),
      LogisticsCollectionItem(
        id: 2,
        projectId: 1,
        projectName: 'Sadia Frozen Foods Roadshow',
        storeId: 8,
        storeName: 'Lulu Hypermarket - Umm Al Quwain',
        emirate: 'Umm Al Quwain',
        supervisorName: 'Jasheer Kanhirathil',
        scheduledDate: todayStr,
        itemsToCollect: 'Full stand teardown',
        status: 'PENDING',
      ),
    ];

    _shifts = [];
    _evaluations = [];
    _dailyStatuses = {
      '1_1_$todayStr': StoreDailyStatusModel(
        id: _nextId++,
        projectId: 1,
        storeId: 1,
        shiftDate: todayStr,
        status: 'LIVE',
        isLive: true,
        notes: 'Stand set up on time near frozen aisle.',
        updatedBy: 2,
        updatedAt: DateTime.now().toIso8601String(),
      ),
    };
    _replacements = [
      PromoterReplacementModel(
        id: _nextId++,
        projectId: 1,
        projectCode: 'IML-2026-001',
        projectName: 'Sadia Frozen Foods Roadshow',
        storeId: 1,
        storeName: 'Lulu Hypermarket - Al Barsha',
        emirate: 'Dubai',
        oldPromoterId: 5,
        oldPromoterName: 'Neha Verma',
        newPromoterId: 1,
        newPromoterName: 'Sony Mathew',
        replacementPhase: 'BEFORE_START',
        effectiveDate: todayStr,
        reason: 'Promoter reassigned to Sharjah launch.',
        shiftsUpdatedCount: 3,
        replacedByUserId: 1,
        replacedByName: 'Operations Director',
        createdAt: today.subtract(const Duration(days: 1)).toIso8601String(),
      ),
    ];

    for (int offset = -3; offset <= 10; offset++) {
      final dateStr = _fmtDate(today.add(Duration(days: offset)));
      _shifts.addAll([
        {
          'id': _nextId++,
          'project_id': 1,
          'store_id': 1,
          'promoter_id': 1,
          'supervisor_id': 2,
          'shift_date': dateStr,
          'start_time': '14:00:00',
          'end_time': '22:00:00',
          'break_timings': '17:00 – 17:45',
          'status': offset < 0 ? 'COMPLETED' : 'SCHEDULED',
          'notes': 'Preview sample shift',
        },
        {
          'id': _nextId++,
          'project_id': 2,
          'store_id': 2,
          'promoter_id': 2,
          'supervisor_id': 2,
          'shift_date': dateStr,
          'start_time': '10:00:00',
          'end_time': '18:00:00',
          'break_timings': '13:30 – 14:15',
          'status': offset < 0 ? 'COMPLETED' : 'SCHEDULED',
        },
        {
          'id': _nextId++,
          'project_id': 1,
          'store_id': 3,
          'promoter_id': 3,
          'supervisor_id': 3,
          'shift_date': dateStr,
          'start_time': '14:00:00',
          'end_time': '22:00:00',
          'break_timings': '17:00 – 17:45',
          'status': 'SCHEDULED',
        },
      ]);

      if (offset.isEven) {
        _shifts.add({
          'id': _nextId++,
          'project_id': 3,
          'store_id': 5,
          'promoter_id': 4,
          'supervisor_id': 2,
          'shift_date': dateStr,
          'start_time': '11:00:00',
          'end_time': '21:00:00',
          'break_timings': '15:00 – 16:00',
          'status': 'SCHEDULED',
        });
      }
      if (offset % 3 == 0) {
        _shifts.add({
          'id': _nextId++,
          'project_id': 2,
          'store_id': 4,
          'promoter_id': 5,
          'supervisor_id': 2,
          'shift_date': dateStr,
          'start_time': '14:00:00',
          'end_time': '22:00:00',
          'break_timings': '17:00 – 17:45',
          'status': 'SCHEDULED',
        });
      }
    }
  }

  static List<UserModel> get demoUsers => List.unmodifiable(_users);

  static UserModel userForEmail(String email) {
    final clean = email.trim().toLowerCase();
    return _users.where((u) => u.email.toLowerCase() == clean).firstOrNull ?? _users.first;
  }

  static List<ProjectModel> getProjects() {
    ensureSeeded();
    return List.of(_projects);
  }

  static ProjectModel createProject({
    required String name,
    required String clientName,
    String? projectCode,
    String? startDate,
    String? endDate,
    List<String>? activeDates,
    String status = 'ACTIVE',
  }) {
    ensureSeeded();
    final p = ProjectModel(
      id: _nextId++,
      projectCode: (projectCode?.trim().isNotEmpty ?? false) ? projectCode!.trim() : null,
      name: name,
      clientName: clientName,
      status: status,
      startDate: startDate,
      endDate: endDate,
      activeDates: activeDates ?? const [],
    );
    _projects.add(p);
    return p;
  }

  static ProjectModel? updateProject({
    required int projectId,
    String? name,
    String? clientName,
    String? projectCode,
    bool clearProjectCode = false,
    String? startDate,
    String? endDate,
    List<String>? activeDates,
    bool clearActiveDates = false,
    String? status,
  }) {
    ensureSeeded();
    final idx = _projects.indexWhere((p) => p.id == projectId);
    if (idx == -1) return null;
    final curr = _projects[idx];
    final updated = ProjectModel(
      id: curr.id,
      projectCode: clearProjectCode
          ? null
          : (projectCode != null
              ? (projectCode.trim().isEmpty ? null : projectCode.trim())
              : curr.projectCode),
      name: name ?? curr.name,
      clientName: clientName ?? curr.clientName,
      status: status ?? curr.status,
      startDate: startDate ?? curr.startDate,
      endDate: endDate ?? curr.endDate,
      activeDates: clearActiveDates ? const [] : (activeDates ?? curr.activeDates),
    );
    _projects[idx] = updated;
    return updated;
  }

  static List<StoreModel> getStores({String? emirate}) {
    ensureSeeded();
    final list = _stores.where((s) => emirate == null || emirate == 'All' || s.emirate == emirate).toList();
    list.sort((a, b) {
      final emCmp = a.emirate.compareTo(b.emirate);
      if (emCmp != 0) return emCmp;
      final rCmp = a.retailer.compareTo(b.retailer);
      if (rCmp != 0) return rCmp;
      return a.storeName.compareTo(b.storeName);
    });
    return list;
  }

  static StoreModel createStore({
    required String storeName,
    required String retailer,
    required String emirate,
    String? customerCode,
    String? chain,
    String? city,
    String? smnContact,
    String? merchandiserLead,
    String? branchCode,
    String? contactPerson,
    String? contactPhone,
  }) {
    ensureSeeded();
    final s = StoreModel(
      id: _nextId++,
      storeName: storeName,
      retailer: retailer,
      emirate: emirate,
      customerCode: customerCode,
      chain: chain ?? retailer,
      city: city,
      smnContact: smnContact,
      merchandiserLead: merchandiserLead,
      branchCode: branchCode,
      contactPerson: contactPerson,
      contactPhone: contactPhone,
    );
    _stores.add(s);
    return s;
  }

  static StoreModel? updateStore({
    required int storeId,
    String? storeName,
    String? retailer,
    String? emirate,
    String? customerCode,
    String? chain,
    String? city,
    String? smnContact,
    String? merchandiserLead,
    String? branchCode,
    String? contactPerson,
    String? contactPhone,
  }) {
    ensureSeeded();
    final idx = _stores.indexWhere((s) => s.id == storeId);
    if (idx == -1) return null;
    final old = _stores[idx];
    final updated = StoreModel(
      id: old.id,
      storeName: storeName ?? old.storeName,
      retailer: retailer ?? old.retailer,
      emirate: emirate ?? old.emirate,
      customerCode: customerCode ?? old.customerCode,
      chain: chain ?? old.chain,
      city: city ?? old.city,
      smnContact: smnContact ?? old.smnContact,
      merchandiserLead: merchandiserLead ?? old.merchandiserLead,
      branchCode: branchCode ?? old.branchCode,
      contactPerson: contactPerson ?? old.contactPerson,
      contactPhone: contactPhone ?? old.contactPhone,
    );
    _stores[idx] = updated;
    return updated;
  }

  static List<PromoterModel> getPromoters() {
    ensureSeeded();
    final list = List.of(_promoters)..sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  static PromoterModel createPromoter({
    required String name,
    required String phone,
    String? nationality,
  }) {
    ensureSeeded();
    final p = PromoterModel(id: _nextId++, name: name, phone: phone, nationality: nationality);
    _promoters.add(p);
    return p;
  }

  static List<UserModel> getSupervisors() {
    return _users.where((u) => u.role == 'SUPERVISOR').toList();
  }

  static Map<String, dynamic> getLiveDashboard({String? date, String? emirate}) {
    ensureSeeded();
    final queryDate = date ?? _fmtDate(DateTime.now());
    final storeById = {for (final s in _stores) s.id: s};
    final projById = {for (final p in _projects) p.id: p};
    final promById = {for (final p in _promoters) p.id: p};
    final userById = {for (final u in _users) u.id: u};

    final Map<String, int> dropsByEmirate = {};
    int totalPendingDrops = 0;
    for (final d in _drops) {
      if (d.scheduledDate == queryDate && d.status == 'PENDING') {
        totalPendingDrops++;
        dropsByEmirate[d.emirate] = (dropsByEmirate[d.emirate] ?? 0) + 1;
      }
    }

    final Map<String, int> colsByEmirate = {};
    int totalPendingCols = 0;
    for (final c in _collections) {
      if (c.scheduledDate == queryDate && c.status == 'PENDING') {
        totalPendingCols++;
        colsByEmirate[c.emirate] = (colsByEmirate[c.emirate] ?? 0) + 1;
      }
    }

    final Map<int, Map<String, dynamic>> storeMap = {};
    final Set<int> distinctPromoters = {};

    for (final s in _shifts) {
      if (s['shift_date'] != queryDate) continue;
      final store = storeById[s['store_id']];
      if (store == null) continue;
      if (emirate != null && emirate != 'All' && store.emirate != emirate) continue;

      final proj = projById[s['project_id']];
      final prom = promById[s['promoter_id']];
      final sup = userById[s['supervisor_id']] ?? _users[1];
      if (prom != null) distinctPromoters.add(prom.id);

      storeMap.putIfAbsent(store.id, () => {
            'store_id': store.id,
            'store_name': store.storeName,
            'retailer': store.retailer,
            'emirate': store.emirate,
            'branch_code': store.branchCode,
            'store_contact_phone': store.contactPhone,
            'supervisor_id': sup.id,
            'supervisor_name': sup.name,
            'supervisor_phone': sup.phone,
            '_projects': <int, Map<String, dynamic>>{},
          });

      final pMap = storeMap[store.id]!['_projects'] as Map<int, Map<String, dynamic>>;
      final pId = proj?.id ?? 1;
      pMap.putIfAbsent(pId, () => {
            'project_id': pId,
            'project_code': proj?.projectCode,
            'project_name': proj?.name ?? 'Campaign',
            'promoters': <Map<String, dynamic>>[],
          });

      (pMap[pId]!['promoters'] as List<Map<String, dynamic>>).add({
        'schedule_id': s['id'],
        'promoter_id': prom?.id ?? 0,
        'promoter_name': prom?.name ?? 'Unassigned',
        'promoter_phone': prom?.phone ?? '',
        'start_time': s['start_time'] ?? '10:00:00',
        'end_time': s['end_time'] ?? '18:00:00',
        'break_timings': s['break_timings'],
        'status': s['status'] ?? 'SCHEDULED',
        'promoter_reached': s['promoter_reached'] == true,
        'reached_at': s['reached_at'],
        'reached_by': s['reached_by'],
        'arrival_note': s['arrival_note'],
      });
    }

    final liveStores = storeMap.values.map((entry) {
      final pMap = entry['_projects'] as Map<int, Map<String, dynamic>>;
      return LiveStoreHub(
        storeId: entry['store_id'] as int,
        storeName: entry['store_name'] as String,
        retailer: entry['retailer'] as String,
        emirate: entry['emirate'] as String,
        branchCode: entry['branch_code'] as String?,
        storeContactPhone: entry['store_contact_phone'] as String?,
        supervisorId: entry['supervisor_id'] as int,
        supervisorName: entry['supervisor_name'] as String,
        supervisorPhone: entry['supervisor_phone'] as String,
        projects: pMap.values.map((p) => LiveProjectStore.fromJson(p)).toList(),
      );
    }).toList();

    return {
      'date': queryDate,
      'kpis': {
        'live_stores_count': liveStores.length,
        'active_promoters_count': distinctPromoters.length,
        'pending_drops': (emirate != null && emirate != 'All')
            ? (dropsByEmirate[emirate] ?? 0)
            : totalPendingDrops,
        'pending_collections': (emirate != null && emirate != 'All')
            ? (colsByEmirate[emirate] ?? 0)
            : totalPendingCols,
        'pending_drops_by_emirate': dropsByEmirate,
        'pending_collections_by_emirate': colsByEmirate,
      },
      'live_stores': liveStores,
    };
  }

  static int createBatchSchedules({
    required int projectId,
    required List<int> storeIds,
    required List<String> dates,
    int? promoterId,
    int? supervisorId,
    required String startTime,
    required String endTime,
    String? breakTimings,
    double? totalHours,
    String? staffRole,
    String? notes,
  }) {
    ensureSeeded();
    final existingKeys = _shifts
        .map((s) => '${s['store_id']}_${s['project_id']}_${s['shift_date']}_${s['promoter_id']}')
        .toSet();
    int added = 0;
    for (final storeId in storeIds) {
      for (final d in dates) {
        final key = '${storeId}_${projectId}_${d}_$promoterId';
        if (existingKeys.contains(key)) continue;
        existingKeys.add(key);
        _shifts.add({
          'id': _nextId++,
          'project_id': projectId,
          'store_id': storeId,
          'promoter_id': promoterId,
          'supervisor_id': supervisorId ?? 2,
          'shift_date': d,
          'start_time': startTime,
          'end_time': endTime,
          'break_timings': breakTimings,
          'total_hours': totalHours ?? 8.0,
          'staff_role': staffRole ?? 'PROMOTER',
          'notes': notes,
          'status': 'SCHEDULED',
        });
        added++;
      }
    }
    return added;
  }

  static List<BadgeModel> getBadges({
    int? storeId,
    int? projectId,
    String? status,
    String? search,
  }) {
    ensureSeeded();
    return _badges.where((b) {
      if (storeId != null && b.storeId != storeId) return false;
      if (projectId != null && b.projectId != projectId) return false;
      if (status != null && status != 'All' && b.status != status) return false;
      if (search != null &&
          search.isNotEmpty &&
          !b.promoterName.toLowerCase().contains(search.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
  }

  static BadgeModel createBadge({
    required String promoterName,
    int? promoterId,
    required int projectId,
    required int storeId,
    required String emirate,
    String status = 'Documents ready for collection',
    String? submittedBy,
    String? badgeNumber,
    String? notes,
  }) {
    ensureSeeded();
    final store = _stores.where((s) => s.id == storeId).firstOrNull;
    final proj = _projects.where((p) => p.id == projectId).firstOrNull;
    final badge = BadgeModel(
      id: _nextId++,
      promoterName: promoterName,
      promoterId: promoterId,
      projectId: projectId,
      projectCode: proj?.projectCode,
      projectName: proj?.name ?? 'Campaign',
      storeId: storeId,
      storeName: store?.storeName ?? 'Store',
      retailer: store?.retailer ?? '',
      emirate: emirate,
      status: status,
      submittedBy: submittedBy ?? 'Operations Director',
      badgeNumber: badgeNumber,
      notes: notes,
      createdAt: DateTime.now().toIso8601String(),
    );
    _badges.insert(0, badge);
    return badge;
  }

  static bool updateBadgeStatus(
    int id,
    String status, {
    String? notes,
    String? badgeNumber,
    bool clearNotes = false,
    bool clearBadgeNumber = false,
  }) {
    ensureSeeded();
    final idx = _badges.indexWhere((b) => b.id == id);
    if (idx == -1) return false;
    final old = _badges[idx];
    _badges[idx] = BadgeModel(
      id: old.id,
      promoterName: old.promoterName,
      promoterId: old.promoterId,
      projectId: old.projectId,
      projectCode: old.projectCode,
      projectName: old.projectName,
      storeId: old.storeId,
      storeName: old.storeName,
      retailer: old.retailer,
      customerCode: old.customerCode,
      emirate: old.emirate,
      status: status,
      submittedBy: old.submittedBy,
      badgeNumber: clearBadgeNumber ? null : (badgeNumber ?? old.badgeNumber),
      notes: clearNotes ? null : (notes ?? old.notes),
      createdAt: old.createdAt,
    );
    return true;
  }

  static List<LogisticsDropItem> getDrops({String? date, int? supervisorId}) {
    ensureSeeded();
    final sup = supervisorId != null ? _users.where((u) => u.id == supervisorId).firstOrNull : null;
    return _drops.where((d) {
      if (date != null && d.scheduledDate != date) return false;
      if (sup != null && d.supervisorName != sup.name) return false;
      return true;
    }).toList();
  }

  static bool createDrop({
    required int projectId,
    required int storeId,
    required int supervisorId,
    required String scheduledDate,
    required String itemsManifest,
  }) {
    ensureSeeded();
    final store = _stores.where((s) => s.id == storeId).firstOrNull;
    final proj = _projects.where((p) => p.id == projectId).firstOrNull;
    final sup = _users.where((u) => u.id == supervisorId).firstOrNull;
    _drops.insert(
      0,
      LogisticsDropItem(
        id: _nextId++,
        projectId: projectId,
        projectName: proj?.name ?? 'Campaign',
        storeId: storeId,
        storeName: store?.storeName ?? 'Store',
        emirate: store?.emirate ?? 'Dubai',
        supervisorName: sup?.name ?? 'Supervisor',
        scheduledDate: scheduledDate,
        itemsManifest: itemsManifest,
        status: 'PENDING',
      ),
    );
    return true;
  }

  static bool updateDropStatus(int id, String status) {
    ensureSeeded();
    final idx = _drops.indexWhere((d) => d.id == id);
    if (idx == -1) return false;
    final old = _drops[idx];
    _drops[idx] = LogisticsDropItem(
      id: old.id,
      projectId: old.projectId,
      projectName: old.projectName,
      storeId: old.storeId,
      storeName: old.storeName,
      emirate: old.emirate,
      supervisorName: old.supervisorName,
      scheduledDate: old.scheduledDate,
      itemsManifest: old.itemsManifest,
      status: status,
    );
    return true;
  }

  static List<LogisticsCollectionItem> getCollections({String? date, int? supervisorId}) {
    ensureSeeded();
    final sup = supervisorId != null ? _users.where((u) => u.id == supervisorId).firstOrNull : null;
    return _collections.where((c) {
      if (date != null && c.scheduledDate != date) return false;
      if (sup != null && c.supervisorName != sup.name) return false;
      return true;
    }).toList();
  }

  static bool createCollection({
    required int projectId,
    required int storeId,
    required int supervisorId,
    required String scheduledDate,
    required String itemsToCollect,
  }) {
    ensureSeeded();
    final store = _stores.where((s) => s.id == storeId).firstOrNull;
    final proj = _projects.where((p) => p.id == projectId).firstOrNull;
    final sup = _users.where((u) => u.id == supervisorId).firstOrNull;
    _collections.insert(
      0,
      LogisticsCollectionItem(
        id: _nextId++,
        projectId: projectId,
        projectName: proj?.name ?? 'Campaign',
        storeId: storeId,
        storeName: store?.storeName ?? 'Store',
        emirate: store?.emirate ?? 'Dubai',
        supervisorName: sup?.name ?? 'Supervisor',
        scheduledDate: scheduledDate,
        itemsToCollect: itemsToCollect,
        status: 'PENDING',
      ),
    );
    return true;
  }

  static bool updateCollectionStatus(int id, String status) {
    ensureSeeded();
    final idx = _collections.indexWhere((c) => c.id == id);
    if (idx == -1) return false;
    final old = _collections[idx];
    _collections[idx] = LogisticsCollectionItem(
      id: old.id,
      projectId: old.projectId,
      projectName: old.projectName,
      storeId: old.storeId,
      storeName: old.storeName,
      emirate: old.emirate,
      supervisorName: old.supervisorName,
      scheduledDate: old.scheduledDate,
      itemsToCollect: old.itemsToCollect,
      status: status,
    );
    return true;
  }

  static bool submitEvaluation({
    required int projectId,
    required int storeId,
    required int promoterId,
    required int supervisorId,
    required int grooming,
    required int pitch,
    required int engagement,
    required int punctuality,
    String? feedback,
  }) {
    ensureSeeded();
    final overall = (grooming + pitch + engagement + punctuality) / 4.0;
    final store = _stores.where((s) => s.id == storeId).firstOrNull;
    final proj = _projects.where((p) => p.id == projectId).firstOrNull;
    final prom = _promoters.where((p) => p.id == promoterId).firstOrNull;
    final sup = _users.where((u) => u.id == supervisorId).firstOrNull;
    _evaluations.insert(0, {
      'id': _nextId++,
      'project_id': projectId,
      'project_name': proj?.name ?? 'Campaign',
      'store_id': storeId,
      'store_name': store?.storeName ?? 'Store',
      'promoter_id': promoterId,
      'promoter_name': prom?.name ?? 'Promoter',
      'supervisor_id': supervisorId,
      'supervisor_name': sup?.name ?? 'Supervisor',
      'visit_date': _fmtDate(DateTime.now()),
      'grooming_score': grooming,
      'pitch_score': pitch,
      'engagement_score': engagement,
      'punctuality_score': punctuality,
      'overall_rating': double.parse(overall.toStringAsFixed(1)),
      'feedback_notes': feedback,
      'created_at': DateTime.now().toIso8601String(),
    });
    return true;
  }

  static List<EvaluationModel> getEvaluationModels({
    int? projectId,
    int? storeId,
    int? supervisorId,
    String? visitDate,
  }) {
    ensureSeeded();
    return _evaluations
        .where((e) {
          if (projectId != null && e['project_id'] != projectId) return false;
          if (storeId != null && e['store_id'] != storeId) return false;
          if (supervisorId != null && e['supervisor_id'] != supervisorId) return false;
          if (visitDate != null && e['visit_date'] != visitDate) return false;
          return true;
        })
        .map(EvaluationModel.fromJson)
        .toList();
  }

  static bool markPromoterReached({
    required int scheduleId,
    required bool reached,
    int? reachedBy,
    String? arrivalNote,
  }) {
    ensureSeeded();
    final idx = _shifts.indexWhere((s) => s['id'] == scheduleId);
    if (idx == -1) return false;
    _shifts[idx] = {
      ..._shifts[idx],
      'promoter_reached': reached,
      'reached_at': reached ? DateTime.now().toIso8601String() : null,
      'reached_by': reached ? reachedBy : null,
      'arrival_note': arrivalNote,
    };
    return true;
  }

  static List<StoreDailyStatusModel> getStoreDailyStatuses({
    String? date,
    int? projectId,
    int? storeId,
  }) {
    ensureSeeded();
    return _dailyStatuses.values.where((s) {
      if (date != null && s.shiftDate != date) return false;
      if (projectId != null && s.projectId != projectId) return false;
      if (storeId != null && s.storeId != storeId) return false;
      return true;
    }).toList();
  }

  static StoreDailyStatusModel upsertStoreDailyStatus({
    required int projectId,
    required int storeId,
    required String shiftDate,
    required String status,
    String? notes,
    int? updatedBy,
  }) {
    ensureSeeded();
    final norm = status.toUpperCase();
    final key = '${projectId}_${storeId}_$shiftDate';
    final existing = _dailyStatuses[key];
    final updated = StoreDailyStatusModel(
      id: existing?.id ?? _nextId++,
      projectId: projectId,
      storeId: storeId,
      shiftDate: shiftDate,
      status: norm,
      isLive: norm == 'LIVE',
      notes: notes,
      updatedBy: updatedBy,
      updatedAt: DateTime.now().toIso8601String(),
    );
    _dailyStatuses[key] = updated;
    return updated;
  }

  static ProjectAssignmentStats getProjectAssignmentStats() {
    ensureSeeded();
    final storesByProj = <int, Set<int>>{};
    final promsByProj = <int, Set<int>>{};
    for (final s in _shifts) {
      final pId = s['project_id'] as int? ?? 0;
      if (pId <= 0) continue;
      final stId = s['store_id'] as int? ?? 0;
      final prId = s['promoter_id'] as int? ?? 0;
      if (stId > 0) storesByProj.putIfAbsent(pId, () => <int>{}).add(stId);
      if (prId > 0) promsByProj.putIfAbsent(pId, () => <int>{}).add(prId);
    }
    return ProjectAssignmentStats(
      storeIdsByProject: storesByProj,
      promoterIdsByProject: promsByProj,
    );
  }

  static List<Map<String, dynamic>> getSupervisorAssignments({
    required int supervisorId,
    String? startDate,
    String? endDate,
  }) {
    ensureSeeded();
    final storeById = {for (final s in _stores) s.id: s};
    final projById = {for (final p in _projects) p.id: p};
    final promById = {for (final p in _promoters) p.id: p};
    final result = _shifts.where((s) {
      if (s['supervisor_id'] != supervisorId) return false;
      final d = s['shift_date']?.toString() ?? '';
      if (startDate != null && d.compareTo(startDate) < 0) return false;
      if (endDate != null && d.compareTo(endDate) > 0) return false;
      return true;
    }).map((s) {
      final st = storeById[s['store_id']];
      final pr = projById[s['project_id']];
      final pm = promById[s['promoter_id']];
      return {
        ...s,
        'stores': st == null
            ? null
            : {
                'id': st.id,
                'store_name': st.storeName,
                'retailer': st.retailer,
                'emirate': st.emirate,
              },
        'projects': pr == null
            ? null
            : {
                'id': pr.id,
                'name': pr.name,
                'project_code': pr.projectCode,
                'client_name': pr.clientName,
              },
        'promoters': pm == null
            ? null
            : {
                'id': pm.id,
                'name': pm.name,
                'phone': pm.phone,
              },
      };
    }).toList();
    result.sort((a, b) => (a['shift_date']?.toString() ?? '')
        .compareTo(b['shift_date']?.toString() ?? ''));
    return result;
  }

  static List<PromoterReplacementModel> getReplacements({
    int? projectId,
    int? storeId,
    String? phase,
  }) {
    ensureSeeded();
    return _replacements.where((r) {
      if (projectId != null && r.projectId != projectId) return false;
      if (storeId != null && r.storeId != storeId) return false;
      if (phase != null && phase != 'ALL' && r.replacementPhase != phase) return false;
      return true;
    }).toList();
  }

  static PromoterReplacementModel createReplacement({
    required int projectId,
    required int storeId,
    int? oldPromoterId,
    required String oldPromoterName,
    int? newPromoterId,
    required String newPromoterName,
    required String replacementPhase,
    required String effectiveDate,
    String? reason,
    bool swapFutureShifts = true,
    bool createBadgePass = false,
    int? replacedByUserId,
    String? replacedByName,
  }) {
    ensureSeeded();
    int updatedCount = 0;
    if (swapFutureShifts && oldPromoterId != null && newPromoterId != null) {
      for (int i = 0; i < _shifts.length; i++) {
        final s = _shifts[i];
        final d = s['shift_date']?.toString() ?? '';
        if (s['project_id'] == projectId &&
            s['store_id'] == storeId &&
            s['promoter_id'] == oldPromoterId &&
            d.compareTo(effectiveDate) >= 0) {
          _shifts[i] = {...s, 'promoter_id': newPromoterId};
          updatedCount++;
        }
      }
    }
    final store = _stores.where((s) => s.id == storeId).firstOrNull;
    final proj = _projects.where((p) => p.id == projectId).firstOrNull;
    int? badgeId;
    if (createBadgePass) {
      final b = createBadge(
        promoterName: newPromoterName,
        promoterId: newPromoterId,
        projectId: projectId,
        storeId: storeId,
        emirate: store?.emirate ?? 'Dubai',
        status: 'Pending from Recruitment',
        submittedBy: replacedByName ?? 'Operations Director',
        notes: 'Replacement for $oldPromoterName ($effectiveDate).',
      );
      badgeId = b.id;
    }
    final rec = PromoterReplacementModel(
      id: _nextId++,
      projectId: projectId,
      projectCode: proj?.projectCode,
      projectName: proj?.name ?? 'Campaign',
      storeId: storeId,
      storeName: store?.storeName ?? 'Store',
      emirate: store?.emirate ?? '',
      oldPromoterId: oldPromoterId,
      oldPromoterName: oldPromoterName,
      newPromoterId: newPromoterId,
      newPromoterName: newPromoterName,
      replacementPhase: replacementPhase,
      effectiveDate: effectiveDate,
      reason: reason,
      shiftsUpdatedCount: updatedCount,
      badgeId: badgeId,
      replacedByUserId: replacedByUserId,
      replacedByName: replacedByName ?? 'Operations Director',
      createdAt: DateTime.now().toIso8601String(),
    );
    _replacements.insert(0, rec);
    return rec;
  }

  static Map<String, dynamic> getMatrix({int? projectId, String? emirate, String? chain}) {
    ensureSeeded();
    final stores = _stores
        .where((s) {
          if (emirate != null && emirate != 'All' && s.emirate != emirate) return false;
          if (chain != null && chain != 'All' && (s.chain ?? s.retailer) != chain) return false;
          return true;
        })
        .map((s) => {
              'id': s.id,
              'store_name': s.storeName,
              'retailer': s.retailer,
              'emirate': s.emirate,
              'customer_code': s.customerCode,
              'chain': s.chain,
              'city': s.city,
              'smn_contact': s.smnContact,
              'merchandiser_lead': s.merchandiserLead,
              'branch_code': s.branchCode,
              'contact_person': s.contactPerson,
              'contact_phone': s.contactPhone,
            })
        .toList();

    final promById = {for (final p in _promoters) p.id: p};
    final projById = {for (final p in _projects) p.id: p};
    final shifts = _shifts
        .where((s) => projectId == null || s['project_id'] == projectId)
        .map((s) {
          final prom = promById[s['promoter_id']];
          final proj = projById[s['project_id']];
          return {
            ...s,
            'promoters': {
              'name': prom?.name ?? 'Unassigned',
              'phone': prom?.phone ?? '',
            },
            if (proj != null)
              'projects': {
                'id': proj.id,
                'project_code': proj.projectCode,
                'name': proj.name,
                'client_name': proj.clientName,
                'status': proj.status,
                'start_date': proj.startDate,
                'end_date': proj.endDate,
                'active_dates': proj.activeDates.isNotEmpty ? proj.activeDates : null,
              },
          };
        })
        .toList();

    final Map<String, Set<int>> dateCampaigns = {};
    for (final s in shifts) {
      final d = s['shift_date']?.toString();
      final pId = s['project_id'] as int? ?? 0;
      if (d != null && pId > 0) {
        dateCampaigns.putIfAbsent(d, () => <int>{}).add(pId);
      }
    }

    return {
      'stores': stores,
      'shifts': shifts,
      'campaign_counts': {for (final e in dateCampaigns.entries) e.key: e.value.length},
    };
  }

  static Map<String, int> getCampaignCountsForRange(String startDate, String endDate) {
    ensureSeeded();
    final Map<String, Set<int>> map = {};
    for (final s in _shifts) {
      final d = s['shift_date']?.toString();
      final p = s['project_id'] as int?;
      if (d == null || p == null || p <= 0) continue;
      if (d.compareTo(startDate) >= 0 && d.compareTo(endDate) <= 0) {
        map.putIfAbsent(d, () => <int>{}).add(p);
      }
    }
    return map.map((k, v) => MapEntry(k, v.length));
  }
}
