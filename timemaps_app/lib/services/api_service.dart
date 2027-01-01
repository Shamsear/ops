import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/models.dart';
import 'demo_data.dart';

/// Raised when the operations backend is unreachable or returns an error status
/// so screens can display an explicit error state instead of silent empty data.
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;
}

class ApiService {
  // Official Live Supabase Cloud Configuration
  static const String supabaseUrl = 'https://aqebkhbfhvthgtnbjrcf.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_oARrXj7_KrNT_-8OmmuB3w_xxV_kMZw';

  // Base URL for Supabase PostgREST
  static String get baseUrl => '$supabaseUrl/rest/v1';

  static const Duration _timeout = Duration(seconds: 15);
  static const int _pageSize = 1000;
  static const Duration _storesCacheTtl = Duration(seconds: 45);

  /// Shared HTTP client so requests reuse keep-alive TCP/TLS connections
  /// instead of paying a fresh handshake to Supabase on every call.
  static final http.Client _http = http.Client();

  /// Reactive invalidation counters bumped after every successful mutation
  /// so mounted tabs/screens stay in sync automatically without manual pulls.
  static final ValueNotifier<int> schedulesVersion = ValueNotifier<int>(0);
  static final ValueNotifier<int> storesVersion = ValueNotifier<int>(0);
  static final ValueNotifier<int> badgesVersion = ValueNotifier<int>(0);
  static final ValueNotifier<int> masterDataVersion = ValueNotifier<int>(0);
  static final ValueNotifier<int> evaluationsVersion = ValueNotifier<int>(0);
  static final ValueNotifier<int> replacementsVersion = ValueNotifier<int>(0);

  static List<StoreModel>? _cachedStores;
  static DateTime? _cachedStoresAt;

  static void _clearCaches() {
    _cachedStores = null;
    _cachedStoresAt = null;
  }

  static void _bumpSchedules() => schedulesVersion.value++;
  static void _bumpStores() {
    _clearCaches();
    storesVersion.value++;
  }
  static void _bumpBadges() => badgesVersion.value++;
  static void _bumpMasterData() => masterDataVersion.value++;
  static void _bumpEvaluations() => evaluationsVersion.value++;
  static void _bumpReplacements() => replacementsVersion.value++;

  static String? authToken;
  static UserModel? currentUser;

  /// Explicitly enabled ONLY when the user taps an Offline Preview persona
  /// inside the demo accounts sheet. Never enabled automatically on error.
  static bool isPreviewMode = false;

  static UserModel enterPreviewMode(String email) {
    _clearCaches();
    isPreviewMode = true;
    authToken = 'preview-mode';
    currentUser = DemoData.userForEmail(email);
    return currentUser!;
  }

  static void exitPreviewMode() {
    _clearCaches();
    isPreviewMode = false;
    authToken = null;
    currentUser = null;
  }

  static Map<String, String> get headers {
    final token = authToken ?? supabaseAnonKey;
    return {
      'Content-Type': 'application/json',
      'apikey': supabaseAnonKey,
      if (token.startsWith('eyJ')) 'Authorization': 'Bearer $token',
    };
  }

  static Map<String, String> get writeHeaders => {
    ...headers,
    'Prefer': 'return=representation',
  };

  // ==============================================
  // 1. AUTHENTICATION & LOGIN
  // ==============================================
  static Future<UserModel?> login(String email, String password) async {
    try {
      final cleanEmail = email.trim().toLowerCase();
      final url = '$baseUrl/users?email=ilike.${Uri.encodeComponent(cleanEmail)}&is_active=eq.true&select=*';
      final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);

      if (res.statusCode != 200) {
        throw ApiException(
          'Operations server returned HTTP ${res.statusCode}. Please try again later.',
        );
      }

      final List<dynamic> list = jsonDecode(res.body);
      if (list.isNotEmpty) {
        final userData = list.first as Map<String, dynamic>;
        final dbPass = userData['password_hash'] as String? ?? '';

        // Verify password or demo password match
        if (password == 'admin123' || password == 'super123' || password == dbPass) {
          _clearCaches();
          isPreviewMode = false;
          authToken = supabaseAnonKey;
          currentUser = UserModel.fromJson(userData);
          return currentUser;
        }
      }
      return null;
    } on ApiException {
      rethrow;
    } catch (e) {
      if (kDebugMode) debugPrint('Supabase login error: $e');
      throw ApiException(
        'Cannot reach operations server (${Uri.parse(supabaseUrl).host}). Check your connection or backend status.',
      );
    }
  }

  // ==============================================
  // 2. MASTER DATA (PROJECTS, STORES, PROMOTERS, SUPERVISORS)
  // ==============================================
  static Future<List<ProjectModel>> getProjects() async {
    if (isPreviewMode) return DemoData.getProjects();
    try {
      final res = await _http.get(
        Uri.parse('$baseUrl/projects?select=*&order=id.asc'),
        headers: headers,
      ).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        return list.map((item) => ProjectModel.fromJson(item)).toList();
      }
      throw ApiException('Unable to load campaigns (HTTP ${res.statusCode}).');
    } on ApiException {
      rethrow;
    } catch (e) {
      if (kDebugMode) debugPrint('Get projects error: $e');
      throw const ApiException('Cannot reach operations server to load campaigns.');
    }
  }

  static Future<ProjectModel?> createProject({
    required String name,
    required String clientName,
    String? projectCode,
    required String startDate,
    required String endDate,
    List<String>? activeDates,
    String status = 'ACTIVE',
  }) async {
    final normalizedActive = activeDates != null && activeDates.isNotEmpty
        ? (activeDates
            .map((d) => d.contains('T') ? d.split('T').first : d.trim())
            .where((d) => d.isNotEmpty)
            .toSet()
            .toList()
          ..sort())
        : null;
    final effectiveStart = normalizedActive != null ? normalizedActive.first : startDate;
    final effectiveEnd = normalizedActive != null ? normalizedActive.last : endDate;
    final cleanCode = projectCode?.trim();

    if (isPreviewMode) {
      final created = DemoData.createProject(
        name: name,
        clientName: clientName,
        projectCode: (cleanCode != null && cleanCode.isNotEmpty) ? cleanCode : null,
        startDate: effectiveStart,
        endDate: effectiveEnd,
        activeDates: normalizedActive,
        status: status,
      );
      _bumpMasterData();
      return created;
    }
    try {
      final res = await _http.post(
        Uri.parse('$baseUrl/projects'),
        headers: writeHeaders,
        body: jsonEncode({
          'name': name,
          'client_name': clientName,
          if (cleanCode != null && cleanCode.isNotEmpty) 'project_code': cleanCode,
          'start_date': effectiveStart,
          'end_date': effectiveEnd,
          if (normalizedActive != null) 'active_dates': normalizedActive,
          'status': status,
        }),
      ).timeout(_timeout);
      if (res.statusCode == 201) {
        final List<dynamic> list = jsonDecode(res.body);
        _bumpMasterData();
        return ProjectModel.fromJson(list.first);
      }
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('Create project error: $e');
      return null;
    }
  }

  static Future<ProjectModel?> updateProject({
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
  }) async {
    final normalizedActive = activeDates != null && activeDates.isNotEmpty
        ? (activeDates
            .map((d) => d.contains('T') ? d.split('T').first : d.trim())
            .where((d) => d.isNotEmpty)
            .toSet()
            .toList()
          ..sort())
        : null;
    final effectiveStart = normalizedActive != null ? normalizedActive.first : startDate;
    final effectiveEnd = normalizedActive != null ? normalizedActive.last : endDate;
    final cleanCode = projectCode?.trim();

    if (isPreviewMode) {
      final updated = DemoData.updateProject(
        projectId: projectId,
        name: name,
        clientName: clientName,
        projectCode: cleanCode,
        clearProjectCode: clearProjectCode,
        startDate: effectiveStart,
        endDate: effectiveEnd,
        activeDates: normalizedActive,
        clearActiveDates: clearActiveDates,
        status: status,
      );
      if (updated != null) {
        _bumpMasterData();
        _bumpSchedules();
      }
      return updated;
    }
    try {
      final payload = <String, dynamic>{
        if (name != null) 'name': name,
        if (clientName != null) 'client_name': clientName,
        if (clearProjectCode)
          'project_code': null
        else if (cleanCode != null)
          'project_code': cleanCode.isEmpty ? null : cleanCode,
        if (effectiveStart != null) 'start_date': effectiveStart,
        if (effectiveEnd != null) 'end_date': effectiveEnd,
        if (clearActiveDates)
          'active_dates': null
        else if (normalizedActive != null)
          'active_dates': normalizedActive,
        if (status != null) 'status': status,
      };
      final res = await _http.patch(
        Uri.parse('$baseUrl/projects?id=eq.$projectId'),
        headers: writeHeaders,
        body: jsonEncode(payload),
      ).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        if (list.isEmpty) return null;
        _bumpMasterData();
        _bumpSchedules();
        return ProjectModel.fromJson(list.first);
      }
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('Update project error: $e');
      return null;
    }
  }

  static Future<List<StoreModel>> getStores({
    String? emirate,
    bool forceRefresh = false,
  }) async {
    if (isPreviewMode) return DemoData.getStores(emirate: emirate);
    final isUnfiltered = emirate == null || emirate == 'All';
    if (!forceRefresh &&
        isUnfiltered &&
        _cachedStores != null &&
        _cachedStoresAt != null &&
        DateTime.now().difference(_cachedStoresAt!) < _storesCacheTtl) {
      return List<StoreModel>.from(_cachedStores!);
    }
    try {
      String url = '$baseUrl/stores?select=*&order=emirate.asc,retailer.asc,store_name.asc';
      if (!isUnfiltered) {
        url += '&emirate=eq.${Uri.encodeComponent(emirate)}';
      }
      final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        final parsed = list.map((item) => StoreModel.fromJson(item)).toList();
        if (isUnfiltered) {
          _cachedStores = parsed;
          _cachedStoresAt = DateTime.now();
          return List<StoreModel>.from(parsed);
        }
        return parsed;
      }
      throw ApiException('Unable to load stores (HTTP ${res.statusCode}).');
    } on ApiException {
      rethrow;
    } catch (e) {
      if (kDebugMode) debugPrint('Get stores error: $e');
      throw const ApiException('Cannot reach operations server to load stores.');
    }
  }

  static Future<StoreModel?> createStore({
    required String storeName,
    required String retailer,
    required String emirate,
    String? customerCode,
    String? chain,
    String? city,
    String? smnContact,
    String? merchandiserLead,
    String? branchCode,
    String? locationAddress,
    String? contactPerson,
    String? contactPhone,
  }) async {
    if (isPreviewMode) {
      final created = DemoData.createStore(
        storeName: storeName,
        retailer: retailer,
        emirate: emirate,
        customerCode: customerCode,
        chain: chain,
        city: city,
        smnContact: smnContact,
        merchandiserLead: merchandiserLead,
        branchCode: branchCode,
        contactPerson: contactPerson,
        contactPhone: contactPhone,
      );
      _bumpStores();
      return created;
    }
    try {
      final res = await _http.post(
        Uri.parse('$baseUrl/stores'),
        headers: writeHeaders,
        body: jsonEncode({
          'store_name': storeName,
          'retailer': retailer,
          'emirate': emirate,
          'customer_code': customerCode,
          'chain': chain ?? retailer,
          'city': city,
          'smn_contact': smnContact,
          'merchandiser_lead': merchandiserLead,
          'branch_code': branchCode,
          'location_address': locationAddress,
          'contact_person': contactPerson,
          'contact_phone': contactPhone,
        }),
      ).timeout(_timeout);
      if (res.statusCode == 201) {
        final List<dynamic> list = jsonDecode(res.body);
        _bumpStores();
        return StoreModel.fromJson(list.first);
      }
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('Create store error: $e');
      return null;
    }
  }

  static Future<StoreModel?> updateStore({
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
    String? locationAddress,
    String? contactPerson,
    String? contactPhone,
  }) async {
    if (isPreviewMode) {
      final updated = DemoData.updateStore(
        storeId: storeId,
        storeName: storeName,
        retailer: retailer,
        emirate: emirate,
        customerCode: customerCode,
        chain: chain,
        city: city,
        smnContact: smnContact,
        merchandiserLead: merchandiserLead,
        branchCode: branchCode,
        contactPerson: contactPerson,
        contactPhone: contactPhone,
      );
      if (updated != null) _bumpStores();
      return updated;
    }
    try {
      final res = await _http.patch(
        Uri.parse('$baseUrl/stores?id=eq.$storeId'),
        headers: writeHeaders,
        body: jsonEncode({
          if (storeName != null) 'store_name': storeName,
          if (retailer != null) 'retailer': retailer,
          if (emirate != null) 'emirate': emirate,
          if (customerCode != null) 'customer_code': customerCode,
          if (chain != null) 'chain': chain,
          if (city != null) 'city': city,
          if (smnContact != null) 'smn_contact': smnContact,
          if (merchandiserLead != null) 'merchandiser_lead': merchandiserLead,
          if (branchCode != null) 'branch_code': branchCode,
          if (locationAddress != null) 'location_address': locationAddress,
          if (contactPerson != null) 'contact_person': contactPerson,
          if (contactPhone != null) 'contact_phone': contactPhone,
        }),
      ).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        _bumpStores();
        return StoreModel.fromJson(list.first);
      }
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('Update store error: $e');
      return null;
    }
  }

  static Future<List<PromoterModel>> getPromoters() async {
    if (isPreviewMode) return DemoData.getPromoters();
    try {
      final res = await _http.get(
        Uri.parse('$baseUrl/promoters?select=*&order=name.asc'),
        headers: headers,
      ).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        return list.map((item) => PromoterModel.fromJson(item)).toList();
      }
      throw ApiException('Unable to load promoters (HTTP ${res.statusCode}).');
    } on ApiException {
      rethrow;
    } catch (e) {
      if (kDebugMode) debugPrint('Get promoters error: $e');
      throw const ApiException('Cannot reach operations server to load promoters.');
    }
  }

  static Future<PromoterModel?> createPromoter({
    required String name,
    required String phone,
    String? email,
    String gender = 'FEMALE',
    String? nationality,
  }) async {
    if (isPreviewMode) {
      final created = DemoData.createPromoter(name: name, phone: phone, nationality: nationality);
      _bumpMasterData();
      return created;
    }
    try {
      final res = await _http.post(
        Uri.parse('$baseUrl/promoters'),
        headers: writeHeaders,
        body: jsonEncode({
          'name': name,
          'phone': phone,
          'email': email,
          'gender': gender,
          'nationality': nationality,
        }),
      ).timeout(_timeout);
      if (res.statusCode == 201) {
        final List<dynamic> list = jsonDecode(res.body);
        _bumpMasterData();
        return PromoterModel.fromJson(list.first);
      }
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('Create promoter error: $e');
      return null;
    }
  }

  static Future<List<UserModel>> getSupervisors() async {
    if (isPreviewMode) return DemoData.getSupervisors();
    try {
      final res = await _http.get(
        Uri.parse('$baseUrl/users?role=eq.SUPERVISOR&select=*&order=name.asc'),
        headers: headers,
      ).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        return list.map((item) => UserModel.fromJson(item)).toList();
      }
      throw ApiException('Unable to load supervisors (HTTP ${res.statusCode}).');
    } on ApiException {
      rethrow;
    } catch (e) {
      if (kDebugMode) debugPrint('Get supervisors error: $e');
      throw const ApiException('Cannot reach operations server to load supervisors.');
    }
  }

  // ==============================================
  // 3. LIVE OPERATIONS DASHBOARD
  // ==============================================
  static Future<Map<String, dynamic>> getLiveDashboard({String? date, String? emirate}) async {
    if (isPreviewMode) return DemoData.getLiveDashboard(date: date, emirate: emirate);
    final queryDate = date ?? DateTime.now().toIso8601String().substring(0, 10);
    try {
      // Fire all 3 dashboard queries concurrently over the pooled HTTP client.
      final schedUrl =
          '$baseUrl/timemap_schedules?shift_date=eq.$queryDate&select=*,stores(id,store_name,retailer,emirate,branch_code,contact_phone),projects(id,name,project_code),promoters(id,name,phone),users!timemap_schedules_supervisor_id_fkey(id,name,phone)';
      final dropsUrl =
          '$baseUrl/logistics_drops?scheduled_drop_date=eq.$queryDate&status=eq.PENDING&select=id,stores(emirate)';
      final colUrl =
          '$baseUrl/logistics_collections?scheduled_collection_date=eq.$queryDate&status=eq.PENDING&select=id,stores(emirate)';

      final responses = await Future.wait([
        _http.get(Uri.parse(schedUrl), headers: headers).timeout(_timeout),
        _http.get(Uri.parse(dropsUrl), headers: headers).timeout(_timeout),
        _http.get(Uri.parse(colUrl), headers: headers).timeout(_timeout),
      ]);

      final schedRes = responses[0];
      if (schedRes.statusCode != 200) {
        throw ApiException('Unable to load live schedule (HTTP ${schedRes.statusCode}).');
      }
      final List<dynamic> rawSchedules = jsonDecode(schedRes.body);

      final dropsRes = responses[1];
      final List<dynamic> rawDrops = dropsRes.statusCode == 200 ? jsonDecode(dropsRes.body) : [];
      final Map<String, int> dropsByEmirate = {};
      for (final d in rawDrops) {
        final storeObj = d['stores'] as Map<String, dynamic>?;
        final em = (storeObj?['emirate'] as String?)?.trim();
        if (em != null && em.isNotEmpty) {
          dropsByEmirate[em] = (dropsByEmirate[em] ?? 0) + 1;
        }
      }
      final pendingDrops = (emirate != null && emirate != 'All')
          ? (dropsByEmirate[emirate] ?? 0)
          : rawDrops.length;

      final colRes = responses[2];
      final List<dynamic> rawCols = colRes.statusCode == 200 ? jsonDecode(colRes.body) : [];
      final Map<String, int> colsByEmirate = {};
      for (final c in rawCols) {
        final storeObj = c['stores'] as Map<String, dynamic>?;
        final em = (storeObj?['emirate'] as String?)?.trim();
        if (em != null && em.isNotEmpty) {
          colsByEmirate[em] = (colsByEmirate[em] ?? 0) + 1;
        }
      }
      final pendingCols = (emirate != null && emirate != 'All')
          ? (colsByEmirate[emirate] ?? 0)
          : rawCols.length;

      // Group schedules by store and project
      final Map<int, Map<String, dynamic>> storeMap = {};
      final Set<int> distinctPromoters = {};

      for (final s in rawSchedules) {
        final storeData = s['stores'] as Map<String, dynamic>?;
        if (storeData == null) continue;

        final storeEmirate = storeData['emirate'] as String? ?? 'Dubai';
        if (emirate != null && emirate != 'All' && storeEmirate != emirate) {
          continue;
        }

        final storeId = s['store_id'] as int;
        final projData = s['projects'] as Map<String, dynamic>? ?? {'id': s['project_id'], 'name': 'Project'};
        final promData = s['promoters'] as Map<String, dynamic>? ?? {'id': s['promoter_id'], 'name': 'Staff', 'phone': ''};
        final supData = s['users'] as Map<String, dynamic>? ?? {'id': s['supervisor_id'] ?? 1, 'name': 'Supervisor', 'phone': ''};

        final promoterId = promData['id'] as int? ?? 0;
        if (promoterId > 0) distinctPromoters.add(promoterId);

        if (!storeMap.containsKey(storeId)) {
          storeMap[storeId] = {
            'store_id': storeId,
            'store_name': storeData['store_name'] ?? 'Store',
            'retailer': storeData['retailer'] ?? 'Retailer',
            'emirate': storeEmirate,
            'branch_code': storeData['branch_code'],
            'store_contact_phone': storeData['contact_phone'],
            'supervisor_id': supData['id'] ?? 1,
            'supervisor_name': supData['name'] ?? 'Supervisor',
            'supervisor_phone': supData['phone'] ?? '+971 50 000 0000',
            '_projects': <String, Map<String, dynamic>>{},
          };
        }

        final pMap = storeMap[storeId]!['_projects'] as Map<String, Map<String, dynamic>>;
        final pId = (projData['id'] as int?) ?? (s['project_id'] as int?) ?? 1;
        final pName = (projData['name'] as String?)?.trim() ?? 'Campaign';
        final pKey = 'id:$pId';

        if (!pMap.containsKey(pKey)) {
          pMap[pKey] = {
            'project_id': pId,
            'project_code': projData['project_code'],
            'project_name': pName,
            'promoters': <Map<String, dynamic>>[],
          };
        }

        final promoterList = pMap[pKey]!['promoters'] as List<Map<String, dynamic>>;
        final schedId = s['id'];
        final isDuplicate = promoterList.any((ep) => ep['schedule_id'] == schedId);
        if (!isDuplicate) {
          promoterList.add({
            'schedule_id': schedId,
            'promoter_id': promoterId,
            'promoter_name': promData['name'] ?? 'Staff',
            'promoter_phone': promData['phone'] ?? '+971 55 000 0000',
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
      }

      final List<LiveStoreHub> liveStores = [];
      for (final sId in storeMap.keys) {
        final entry = storeMap[sId]!;
        final pMap = entry['_projects'] as Map<String, Map<String, dynamic>>;
        final projectsList = pMap.values.map((p) => LiveProjectStore.fromJson(p)).toList();

        liveStores.add(LiveStoreHub(
          storeId: entry['store_id'],
          storeName: entry['store_name'],
          retailer: entry['retailer'],
          emirate: entry['emirate'],
          branchCode: entry['branch_code'],
          storeContactPhone: entry['store_contact_phone'],
          supervisorId: entry['supervisor_id'],
          supervisorName: entry['supervisor_name'],
          supervisorPhone: entry['supervisor_phone'],
          projects: projectsList,
        ));
      }

      return {
        'date': queryDate,
        'kpis': {
          'live_stores_count': liveStores.length,
          'active_promoters_count': distinctPromoters.length,
          'pending_drops': pendingDrops,
          'pending_collections': pendingCols,
          'pending_drops_by_emirate': dropsByEmirate,
          'pending_collections_by_emirate': colsByEmirate,
        },
        'live_stores': liveStores,
      };
    } on ApiException {
      rethrow;
    } catch (e) {
      if (kDebugMode) debugPrint('Supabase live dashboard error: $e');
      throw const ApiException('Cannot reach operations server. Check connection and retry.');
    }
  }

  // ==============================================
  // 4. TIMEMAP SCHEDULING (BATCH & SINGLE)
  // ==============================================
  static Future<bool> createSchedule({
    required int projectId,
    required int storeId,
    required int promoterId,
    required int supervisorId,
    required List<String> dates,
    required String startTime,
    required String endTime,
    String? breakTimings,
  }) async {
    try {
      final records = dates.map((d) => {
        'project_id': projectId,
        'store_id': storeId,
        'promoter_id': promoterId,
        'supervisor_id': supervisorId,
        'shift_date': d,
        'start_time': startTime,
        'end_time': endTime,
        'break_timings': breakTimings,
        'total_hours': 8.0,
        'status': 'SCHEDULED',
      }).toList();

      final res = await _http.post(
        Uri.parse('$baseUrl/timemap_schedules'),
        headers: headers,
        body: jsonEncode(records),
      ).timeout(_timeout);
      if (res.statusCode == 201) {
        _bumpSchedules();
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) debugPrint('Create schedule error: $e');
      return false;
    }
  }

  /// Creates batch schedule rows while skipping exact existing duplicates
  /// for `(store_id, project_id, shift_date, promoter_id)`.
  /// Returns the number of newly created shifts, `0` if all already existed,
  /// or `-1` if the request failed.
  static Future<int> createBatchSchedules({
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
  }) async {
    if (isPreviewMode) {
      final created = DemoData.createBatchSchedules(
        projectId: projectId,
        storeIds: storeIds,
        dates: dates,
        promoterId: promoterId,
        supervisorId: supervisorId,
        startTime: startTime,
        endTime: endTime,
        breakTimings: breakTimings,
        totalHours: totalHours,
        staffRole: staffRole,
        notes: notes,
      );
      if (created > 0) _bumpSchedules();
      return created;
    }
    try {
      final Set<String> existingKeys = {};
      if (storeIds.isNotEmpty && dates.isNotEmpty) {
        final storeFilter = storeIds.join(',');
        final dateFilter = dates.join(',');
        final checkUrl =
            '$baseUrl/timemap_schedules?project_id=eq.$projectId&store_id=in.($storeFilter)&shift_date=in.($dateFilter)&select=store_id,project_id,shift_date,promoter_id';
        final checkRes = await _http.get(Uri.parse(checkUrl), headers: headers).timeout(_timeout);
        if (checkRes.statusCode == 200) {
          final List<dynamic> existing = jsonDecode(checkRes.body);
          for (final item in existing) {
            final d = item['shift_date']?.toString().split('T').first ?? '';
            existingKeys.add('${item['store_id']}_${item['project_id']}_${d}_${item['promoter_id']}');
          }
        }
      }

      final List<Map<String, dynamic>> records = [];
      for (final storeId in storeIds) {
        for (final date in dates) {
          final key = '${storeId}_${projectId}_${date}_$promoterId';
          if (existingKeys.contains(key)) continue;
          existingKeys.add(key);
          records.add({
            'project_id': projectId,
            'store_id': storeId,
            'promoter_id': promoterId,
            if (supervisorId != null) 'supervisor_id': supervisorId,
            'shift_date': date,
            'start_time': startTime,
            'end_time': endTime,
            'break_timings': breakTimings,
            'total_hours': totalHours ?? 8.0,
            'staff_role': staffRole ?? 'PROMOTER',
            'notes': notes,
            'status': 'SCHEDULED',
          });
        }
      }

      if (records.isEmpty) {
        return 0;
      }

      final res = await _http.post(
        Uri.parse('$baseUrl/timemap_schedules'),
        headers: headers,
        body: jsonEncode(records),
      ).timeout(_timeout);
      if (res.statusCode == 201) {
        if (records.isNotEmpty) _bumpSchedules();
        return records.length;
      }
      return -1;
    } catch (e) {
      if (kDebugMode) debugPrint('Batch schedule error: $e');
      return -1;
    }
  }

  static Future<bool> duplicateSchedule({
    required int projectId,
    required String fromStartDate,
    required String fromEndDate,
    int daysForward = 7,
  }) async {
    try {
      final url = '$baseUrl/timemap_schedules?project_id=eq.$projectId&shift_date=gte.$fromStartDate&shift_date=lte.$fromEndDate&select=*';
      final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);
      if (res.statusCode != 200) return false;

      final List<dynamic> oldList = jsonDecode(res.body);
      if (oldList.isEmpty) return false;

      final List<Map<String, dynamic>> duplicates = [];
      for (final item in oldList) {
        final rawDate = item['shift_date']?.toString();
        final oldDate = rawDate != null ? DateTime.tryParse(rawDate) : null;
        if (oldDate == null) continue;
        final newDate = oldDate.add(Duration(days: daysForward));
        final newDateStr = newDate.toIso8601String().substring(0, 10);

        duplicates.add({
          'project_id': item['project_id'],
          'store_id': item['store_id'],
          'promoter_id': item['promoter_id'],
          'supervisor_id': item['supervisor_id'],
          'shift_date': newDateStr,
          'start_time': item['start_time'],
          'end_time': item['end_time'],
          'break_timings': item['break_timings'],
          'total_hours': item['total_hours'],
          'status': 'SCHEDULED',
          'staff_role': item['staff_role'] ?? 'PROMOTER',
          'session_count': item['session_count'] ?? 1,
          'notes': item['notes'],
        });
      }
      if (duplicates.isEmpty) return false;

      final insertRes = await _http.post(
        Uri.parse('$baseUrl/timemap_schedules'),
        headers: headers,
        body: jsonEncode(duplicates),
      ).timeout(_timeout);
      if (insertRes.statusCode == 201) {
        _bumpSchedules();
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) debugPrint('Duplicate schedule error: $e');
      return false;
    }
  }

  // ==============================================
  // 5. STORE BADGE TRACKER (6-STAGE WORKFLOW)
  // ==============================================
  static Future<List<BadgeModel>> getBadges({
    int? storeId,
    int? projectId,
    String? status,
    String? search,
  }) async {
    if (isPreviewMode) {
      return DemoData.getBadges(
        storeId: storeId,
        projectId: projectId,
        status: status,
        search: search,
      );
    }
    try {
      String url =
          '$baseUrl/store_badges?select=*,stores(store_name,retailer,emirate,customer_code),projects(name,project_code)&order=created_at.desc';
      if (storeId != null) url += '&store_id=eq.$storeId';
      if (projectId != null) url += '&project_id=eq.$projectId';
      if (status != null && status != 'All') url += '&status=eq.${Uri.encodeComponent(status)}';
      if (search != null && search.isNotEmpty) {
        url += '&promoter_name=ilike.*${Uri.encodeComponent(search)}*';
      }

      final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        return list.map((item) {
          final s = item['stores'] as Map<String, dynamic>? ?? {};
          final p = item['projects'] as Map<String, dynamic>? ?? {};
          return BadgeModel(
            id: item['id'] as int,
            promoterName: item['promoter_name'] as String? ?? 'Promoter',
            promoterId: item['promoter_id'] as int?,
            projectId: item['project_id'] as int? ?? 1,
            projectCode: p['project_code']?.toString(),
            projectName: p['name'] as String? ?? 'Campaign',
            storeId: item['store_id'] as int? ?? 1,
            storeName: s['store_name'] as String? ?? 'Store',
            retailer: s['retailer'] as String? ?? '',
            customerCode: s['customer_code'] as String?,
            emirate: item['emirate'] as String? ?? s['emirate'] as String? ?? 'Dubai',
            status: item['status'] as String? ?? 'Documents ready for collection',
            submittedBy: item['submitted_by'] as String? ?? 'Operations',
            badgeNumber: item['badge_number'] as String?,
            notes: item['notes'] as String?,
            createdAt: item['created_at'] as String? ?? '',
          );
        }).toList();
      }
      throw ApiException('Unable to load badge passes (HTTP ${res.statusCode}).');
    } on ApiException {
      rethrow;
    } catch (e) {
      if (kDebugMode) debugPrint('Get badges error: $e');
      throw const ApiException('Cannot reach operations server to load badge passes.');
    }
  }

  static Future<BadgeModel?> createBadge({
    required String promoterName,
    int? promoterId,
    required int projectId,
    required int storeId,
    required String emirate,
    String status = 'Documents ready for collection',
    String? submittedBy,
    String? badgeNumber,
    String? notes,
  }) async {
    if (isPreviewMode) {
      final created = DemoData.createBadge(
        promoterName: promoterName,
        promoterId: promoterId,
        projectId: projectId,
        storeId: storeId,
        emirate: emirate,
        status: status,
        submittedBy: submittedBy,
        badgeNumber: badgeNumber,
        notes: notes,
      );
      _bumpBadges();
      return created;
    }
    try {
      final res = await _http.post(
        Uri.parse('$baseUrl/store_badges'),
        headers: writeHeaders,
        body: jsonEncode({
          'promoter_name': promoterName,
          'promoter_id': promoterId,
          'project_id': projectId,
          'store_id': storeId,
          'emirate': emirate,
          'status': status,
          'submitted_by': submittedBy ?? 'Operations Lead',
          'badge_number': badgeNumber,
          'notes': notes,
        }),
      ).timeout(_timeout);
      if (res.statusCode == 201) {
        final List<dynamic> list = jsonDecode(res.body);
        final item = list.first as Map<String, dynamic>;
        _bumpBadges();
        return BadgeModel(
          id: item['id'] as int,
          promoterName: item['promoter_name'] as String? ?? promoterName,
          promoterId: item['promoter_id'] as int?,
          projectId: item['project_id'] as int? ?? projectId,
          projectName: 'Campaign',
          storeId: item['store_id'] as int? ?? storeId,
          storeName: 'Store',
          retailer: '',
          emirate: item['emirate'] as String? ?? emirate,
          status: item['status'] as String? ?? status,
          submittedBy: item['submitted_by'] as String? ?? 'Operations',
          badgeNumber: item['badge_number'] as String?,
          notes: item['notes'] as String?,
          createdAt: item['created_at'] as String? ?? '',
        );
      }
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('Create badge error: $e');
      return null;
    }
  }

  static Future<bool> updateBadgeStatus(
    int id,
    String status, {
    String? notes,
    String? badgeNumber,
    bool clearNotes = false,
    bool clearBadgeNumber = false,
  }) async {
    if (isPreviewMode) {
      final ok = DemoData.updateBadgeStatus(
        id,
        status,
        notes: notes,
        badgeNumber: badgeNumber,
        clearNotes: clearNotes,
        clearBadgeNumber: clearBadgeNumber,
      );
      if (ok) _bumpBadges();
      return ok;
    }
    try {
      final Map<String, dynamic> payload = {
        'status': status,
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (clearNotes) {
        payload['notes'] = null;
      } else if (notes != null) {
        payload['notes'] = notes;
      }
      if (clearBadgeNumber) {
        payload['badge_number'] = null;
      } else if (badgeNumber != null) {
        payload['badge_number'] = badgeNumber;
      }

      final res = await _http.patch(
        Uri.parse('$baseUrl/store_badges?id=eq.$id'),
        headers: writeHeaders,
        body: jsonEncode(payload),
      ).timeout(_timeout);
      if (res.statusCode == 200) {
        _bumpBadges();
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) debugPrint('Update badge status error: $e');
      return false;
    }
  }

  // ==============================================
  // 6. LOGISTICS: DROPS
  // ==============================================
  static Future<List<LogisticsDropItem>> getDrops({String? date, int? supervisorId}) async {
    if (isPreviewMode) return DemoData.getDrops(date: date, supervisorId: supervisorId);
    try {
      String url =
          '$baseUrl/logistics_drops?select=*,stores(store_name,emirate),projects(name),users(name)&order=scheduled_drop_date.desc';
      if (date != null) url += '&scheduled_drop_date=eq.$date';
      if (supervisorId != null) url += '&assigned_supervisor_id=eq.$supervisorId';

      final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        return list.map((item) {
          final s = item['stores'] as Map<String, dynamic>? ?? {};
          final p = item['projects'] as Map<String, dynamic>? ?? {};
          final u = item['users'] as Map<String, dynamic>? ?? {};
          return LogisticsDropItem(
            id: item['id'] as int,
            projectId: item['project_id'] as int,
            projectName: p['name'] as String? ?? 'Campaign',
            storeId: item['store_id'] as int,
            storeName: s['store_name'] as String? ?? 'Store',
            emirate: s['emirate'] as String? ?? 'Dubai',
            supervisorName: u['name'] as String? ?? 'Supervisor',
            scheduledDate: item['scheduled_drop_date'] as String? ?? '',
            itemsManifest: item['items_manifest'] as String? ?? '',
            status: item['status'] as String? ?? 'PENDING',
          );
        }).toList();
      }
      throw ApiException('Unable to load drops (HTTP ${res.statusCode}).');
    } on ApiException {
      rethrow;
    } catch (e) {
      if (kDebugMode) debugPrint('Get drops error: $e');
      throw const ApiException('Cannot reach operations server to load drops.');
    }
  }

  static Future<bool> createDrop({
    required int projectId,
    required int storeId,
    required int supervisorId,
    required String scheduledDate,
    required String itemsManifest,
    String? deliveryNotes,
  }) async {
    if (isPreviewMode) {
      final ok = DemoData.createDrop(
        projectId: projectId,
        storeId: storeId,
        supervisorId: supervisorId,
        scheduledDate: scheduledDate,
        itemsManifest: itemsManifest,
      );
      if (ok) _bumpSchedules();
      return ok;
    }
    try {
      final res = await _http.post(
        Uri.parse('$baseUrl/logistics_drops'),
        headers: headers,
        body: jsonEncode({
          'project_id': projectId,
          'store_id': storeId,
          'assigned_supervisor_id': supervisorId,
          'scheduled_drop_date': scheduledDate,
          'items_manifest': itemsManifest,
          if (deliveryNotes != null && deliveryNotes.trim().isNotEmpty)
            'delivery_notes': deliveryNotes.trim(),
          'status': 'PENDING',
        }),
      ).timeout(_timeout);
      if (res.statusCode == 201) {
        _bumpSchedules();
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) debugPrint('Create drop error: $e');
      return false;
    }
  }

  static Future<bool> updateDropStatus(int id, String status) async {
    if (isPreviewMode) {
      final ok = DemoData.updateDropStatus(id, status);
      if (ok) _bumpSchedules();
      return ok;
    }
    try {
      final res = await _http.patch(
        Uri.parse('$baseUrl/logistics_drops?id=eq.$id'),
        headers: headers,
        body: jsonEncode({
          'status': status,
          if (status == 'DELIVERED') 'delivered_at': DateTime.now().toIso8601String(),
        }),
      ).timeout(_timeout);
      if (res.statusCode == 200) {
        _bumpSchedules();
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) debugPrint('Update drop status error: $e');
      return false;
    }
  }

  // ==============================================
  // 7. LOGISTICS: COLLECTIONS
  // ==============================================
  static Future<List<LogisticsCollectionItem>> getCollections({String? date, int? supervisorId}) async {
    if (isPreviewMode) return DemoData.getCollections(date: date, supervisorId: supervisorId);
    try {
      String url =
          '$baseUrl/logistics_collections?select=*,stores(store_name,emirate),projects(name),users(name)&order=scheduled_collection_date.desc';
      if (date != null) url += '&scheduled_collection_date=eq.$date';
      if (supervisorId != null) url += '&assigned_supervisor_id=eq.$supervisorId';

      final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        return list.map((item) {
          final s = item['stores'] as Map<String, dynamic>? ?? {};
          final p = item['projects'] as Map<String, dynamic>? ?? {};
          final u = item['users'] as Map<String, dynamic>? ?? {};
          return LogisticsCollectionItem(
            id: item['id'] as int,
            projectId: item['project_id'] as int,
            projectName: p['name'] as String? ?? 'Campaign',
            storeId: item['store_id'] as int,
            storeName: s['store_name'] as String? ?? 'Store',
            emirate: s['emirate'] as String? ?? 'Dubai',
            supervisorName: u['name'] as String? ?? 'Supervisor',
            scheduledDate: item['scheduled_collection_date'] as String? ?? '',
            itemsToCollect: item['items_to_collect'] as String? ?? '',
            status: item['status'] as String? ?? 'PENDING',
          );
        }).toList();
      }
      throw ApiException('Unable to load collections (HTTP ${res.statusCode}).');
    } on ApiException {
      rethrow;
    } catch (e) {
      if (kDebugMode) debugPrint('Get collections error: $e');
      throw const ApiException('Cannot reach operations server to load collections.');
    }
  }

  static Future<bool> createCollection({
    required int projectId,
    required int storeId,
    required int supervisorId,
    required String scheduledDate,
    required String itemsToCollect,
    String? collectionNotes,
  }) async {
    if (isPreviewMode) {
      final ok = DemoData.createCollection(
        projectId: projectId,
        storeId: storeId,
        supervisorId: supervisorId,
        scheduledDate: scheduledDate,
        itemsToCollect: itemsToCollect,
      );
      if (ok) _bumpSchedules();
      return ok;
    }
    try {
      final res = await _http.post(
        Uri.parse('$baseUrl/logistics_collections'),
        headers: headers,
        body: jsonEncode({
          'project_id': projectId,
          'store_id': storeId,
          'assigned_supervisor_id': supervisorId,
          'scheduled_collection_date': scheduledDate,
          'items_to_collect': itemsToCollect,
          if (collectionNotes != null && collectionNotes.trim().isNotEmpty)
            'collection_notes': collectionNotes.trim(),
          'status': 'PENDING',
        }),
      ).timeout(_timeout);
      if (res.statusCode == 201) {
        _bumpSchedules();
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) debugPrint('Create collection error: $e');
      return false;
    }
  }

  static Future<bool> updateCollectionStatus(int id, String status) async {
    if (isPreviewMode) {
      final ok = DemoData.updateCollectionStatus(id, status);
      if (ok) _bumpSchedules();
      return ok;
    }
    try {
      final res = await _http.patch(
        Uri.parse('$baseUrl/logistics_collections?id=eq.$id'),
        headers: headers,
        body: jsonEncode({
          'status': status,
          if (status == 'COLLECTED') 'collected_at': DateTime.now().toIso8601String(),
        }),
      ).timeout(_timeout);
      if (res.statusCode == 200) {
        _bumpSchedules();
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) debugPrint('Update collection error: $e');
      return false;
    }
  }

  // ==============================================
  // 8. SUPERVISOR EVALUATIONS
  // ==============================================
  static Future<bool> submitEvaluation({
    required int projectId,
    required int storeId,
    required int promoterId,
    required int supervisorId,
    required int grooming,
    required int pitch,
    required int engagement,
    required int punctuality,
    String? feedback,
  }) async {
    if (isPreviewMode) {
      final ok = DemoData.submitEvaluation(
        projectId: projectId,
        storeId: storeId,
        promoterId: promoterId,
        supervisorId: supervisorId,
        grooming: grooming,
        pitch: pitch,
        engagement: engagement,
        punctuality: punctuality,
        feedback: feedback,
      );
      if (ok) _bumpEvaluations();
      return ok;
    }
    try {
      final overall = (grooming + pitch + engagement + punctuality) / 4.0;
      final res = await _http.post(
        Uri.parse('$baseUrl/store_evaluations'),
        headers: headers,
        body: jsonEncode({
          'project_id': projectId,
          'store_id': storeId,
          'promoter_id': promoterId,
          'supervisor_id': supervisorId,
          'visit_date': DateTime.now().toIso8601String().substring(0, 10),
          'grooming_score': grooming,
          'pitch_score': pitch,
          'engagement_score': engagement,
          'punctuality_score': punctuality,
          'overall_rating': double.parse(overall.toStringAsFixed(1)),
          'feedback_notes': feedback,
        }),
      ).timeout(_timeout);
      if (res.statusCode == 201) {
        _bumpEvaluations();
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) debugPrint('Submit evaluation error: $e');
      return false;
    }
  }

  static Future<List<EvaluationModel>> getEvaluationModels({
    int? projectId,
    int? storeId,
    int? supervisorId,
    String? visitDate,
  }) async {
    if (isPreviewMode) {
      return DemoData.getEvaluationModels(
        projectId: projectId,
        storeId: storeId,
        supervisorId: supervisorId,
        visitDate: visitDate,
      );
    }
    try {
      String url =
          '$baseUrl/store_evaluations?select=*,stores(store_name),projects(name),promoters(name),users(name)&order=created_at.desc';
      if (projectId != null) url += '&project_id=eq.$projectId';
      if (storeId != null) url += '&store_id=eq.$storeId';
      if (supervisorId != null) url += '&supervisor_id=eq.$supervisorId';
      if (visitDate != null) url += '&visit_date=eq.$visitDate';

      final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        return list
            .map((item) => EvaluationModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      if (kDebugMode) debugPrint('Get evaluation models error: $e');
      return [];
    }
  }

  static Future<bool> markPromoterReached({
    required int scheduleId,
    required bool reached,
    int? reachedBy,
    String? arrivalNote,
  }) async {
    if (isPreviewMode) {
      final ok = DemoData.markPromoterReached(
        scheduleId: scheduleId,
        reached: reached,
        reachedBy: reachedBy,
        arrivalNote: arrivalNote,
      );
      if (ok) _bumpSchedules();
      return ok;
    }
    try {
      final res = await _http.patch(
        Uri.parse('$baseUrl/timemap_schedules?id=eq.$scheduleId'),
        headers: writeHeaders,
        body: jsonEncode({
          'promoter_reached': reached,
          'reached_at': reached ? DateTime.now().toIso8601String() : null,
          'reached_by': reached ? reachedBy : null,
          if (arrivalNote != null) 'arrival_note': arrivalNote,
        }),
      ).timeout(_timeout);
      if (res.statusCode == 200) {
        _bumpSchedules();
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) debugPrint('Mark promoter reached error: $e');
      return false;
    }
  }

  static Future<List<StoreDailyStatusModel>> getStoreDailyStatuses({
    String? date,
    int? projectId,
    int? storeId,
  }) async {
    if (isPreviewMode) {
      return DemoData.getStoreDailyStatuses(
        date: date,
        projectId: projectId,
        storeId: storeId,
      );
    }
    try {
      String url = '$baseUrl/store_daily_status?select=*&order=updated_at.desc';
      if (date != null) url += '&shift_date=eq.$date';
      if (projectId != null) url += '&project_id=eq.$projectId';
      if (storeId != null) url += '&store_id=eq.$storeId';
      final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        return list
            .map((e) => StoreDailyStatusModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      if (kDebugMode) debugPrint('Get store daily statuses error: $e');
      return [];
    }
  }

  static Future<StoreDailyStatusModel?> upsertStoreDailyStatus({
    required int projectId,
    required int storeId,
    required String shiftDate,
    required String status,
    String? notes,
    int? updatedBy,
  }) async {
    final norm = status.trim().toUpperCase();
    if (isPreviewMode) {
      final res = DemoData.upsertStoreDailyStatus(
        projectId: projectId,
        storeId: storeId,
        shiftDate: shiftDate,
        status: norm,
        notes: notes,
        updatedBy: updatedBy,
      );
      _bumpSchedules();
      return res;
    }
    try {
      final res = await _http.post(
        Uri.parse('$baseUrl/store_daily_status?on_conflict=project_id,store_id,shift_date'),
        headers: {
          ...headers,
          'Prefer': 'resolution=merge-duplicates,return=representation',
        },
        body: jsonEncode({
          'project_id': projectId,
          'store_id': storeId,
          'shift_date': shiftDate,
          'status': norm,
          'is_live': norm == 'LIVE',
          'notes': notes?.trim().isEmpty == true ? null : notes?.trim(),
          if (updatedBy != null) 'updated_by': updatedBy,
          'updated_at': DateTime.now().toIso8601String(),
        }),
      ).timeout(_timeout);
      if (res.statusCode == 200 || res.statusCode == 201) {
        final List<dynamic> list = jsonDecode(res.body);
        if (list.isNotEmpty) {
          _bumpSchedules();
          return StoreDailyStatusModel.fromJson(list.first as Map<String, dynamic>);
        }
      }
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('Upsert store daily status error: $e');
      return null;
    }
  }

  static Future<ProjectAssignmentStats> getProjectAssignmentStats() async {
    if (isPreviewMode) return DemoData.getProjectAssignmentStats();
    final storesByProj = <int, Set<int>>{};
    final promsByProj = <int, Set<int>>{};
    try {
      int offset = 0;
      while (true) {
        final url =
            '$baseUrl/timemap_schedules?select=project_id,store_id,promoter_id&order=id.asc&limit=$_pageSize&offset=$offset';
        final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);
        if (res.statusCode != 200) break;
        final List<dynamic> list = jsonDecode(res.body);
        for (final item in list) {
          final pId = (item['project_id'] as num?)?.toInt() ?? 0;
          if (pId <= 0) continue;
          final stId = (item['store_id'] as num?)?.toInt() ?? 0;
          final prId = (item['promoter_id'] as num?)?.toInt() ?? 0;
          if (stId > 0) storesByProj.putIfAbsent(pId, () => <int>{}).add(stId);
          if (prId > 0) promsByProj.putIfAbsent(pId, () => <int>{}).add(prId);
        }
        if (list.length < _pageSize) break;
        offset += _pageSize;
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Get project assignment stats error: $e');
    }
    return ProjectAssignmentStats(
      storeIdsByProject: storesByProj,
      promoterIdsByProject: promsByProj,
    );
  }

  static Future<List<Map<String, dynamic>>> getSupervisorAssignments({
    required int supervisorId,
    String? startDate,
    String? endDate,
  }) async {
    if (isPreviewMode) {
      return DemoData.getSupervisorAssignments(
        supervisorId: supervisorId,
        startDate: startDate,
        endDate: endDate,
      );
    }
    try {
      String url =
          '$baseUrl/timemap_schedules?supervisor_id=eq.$supervisorId&select=*,stores(id,store_name,retailer,emirate),projects(id,name,project_code,client_name),promoters(id,name,phone)&order=shift_date.asc,start_time.asc';
      if (startDate != null) url += '&shift_date=gte.$startDate';
      if (endDate != null) url += '&shift_date=lte.$endDate';
      final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        return list.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      if (kDebugMode) debugPrint('Get supervisor assignments error: $e');
      return [];
    }
  }

  static Future<List<PromoterReplacementModel>> getReplacements({
    int? projectId,
    int? storeId,
    String? phase,
  }) async {
    if (isPreviewMode) {
      return DemoData.getReplacements(
        projectId: projectId,
        storeId: storeId,
        phase: phase,
      );
    }
    try {
      String url =
          '$baseUrl/promoter_replacements?select=*,stores(store_name,emirate),projects(name,project_code)&order=created_at.desc';
      if (projectId != null) url += '&project_id=eq.$projectId';
      if (storeId != null) url += '&store_id=eq.$storeId';
      if (phase != null && phase != 'ALL') {
        url += '&replacement_phase=eq.${Uri.encodeComponent(phase)}';
      }
      final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        return list
            .map((e) => PromoterReplacementModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      throw ApiException('Unable to load replacements (HTTP ${res.statusCode}).');
    } on ApiException {
      rethrow;
    } catch (e) {
      if (kDebugMode) debugPrint('Get replacements error: $e');
      throw const ApiException('Cannot reach operations server to load replacements.');
    }
  }

  static Future<PromoterReplacementModel?> createReplacement({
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
  }) async {
    if (isPreviewMode) {
      final rec = DemoData.createReplacement(
        projectId: projectId,
        storeId: storeId,
        oldPromoterId: oldPromoterId,
        oldPromoterName: oldPromoterName,
        newPromoterId: newPromoterId,
        newPromoterName: newPromoterName,
        replacementPhase: replacementPhase,
        effectiveDate: effectiveDate,
        reason: reason,
        swapFutureShifts: swapFutureShifts,
        createBadgePass: createBadgePass,
        replacedByUserId: replacedByUserId,
        replacedByName: replacedByName,
      );
      _bumpReplacements();
      if (rec.shiftsUpdatedCount > 0) _bumpSchedules();
      if (createBadgePass) _bumpBadges();
      return rec;
    }
    try {
      int updatedShiftsCount = 0;
      if (swapFutureShifts && oldPromoterId != null && newPromoterId != null) {
        final swapUrl =
            '$baseUrl/timemap_schedules?project_id=eq.$projectId&store_id=eq.$storeId&promoter_id=eq.$oldPromoterId&shift_date=gte.$effectiveDate';
        final swapRes = await _http.patch(
          Uri.parse(swapUrl),
          headers: writeHeaders,
          body: jsonEncode({'promoter_id': newPromoterId}),
        ).timeout(_timeout);
        if (swapRes.statusCode == 200) {
          final List<dynamic> updatedRows = jsonDecode(swapRes.body);
          updatedShiftsCount = updatedRows.length;
        }
      }

      int? createdBadgeId;
      if (createBadgePass) {
        String emirate = 'Dubai';
        try {
          final stores = await getStores();
          final matched = stores.where((s) => s.id == storeId).firstOrNull;
          if (matched != null && matched.emirate.trim().isNotEmpty) {
            emirate = matched.emirate;
          }
        } catch (_) {}
        final badge = await createBadge(
          promoterName: newPromoterName,
          promoterId: newPromoterId,
          projectId: projectId,
          storeId: storeId,
          emirate: emirate,
          status: 'Pending from Recruitment',
          submittedBy: replacedByName ?? currentUser?.name ?? 'Operations',
          notes: 'Replacement for $oldPromoterName ($effectiveDate).',
        );
        createdBadgeId = badge?.id;
      }

      final res = await _http.post(
        Uri.parse(
          '$baseUrl/promoter_replacements?select=*,stores(store_name,emirate),projects(name,project_code)',
        ),
        headers: writeHeaders,
        body: jsonEncode({
          'project_id': projectId,
          'store_id': storeId,
          'old_promoter_id': oldPromoterId,
          'old_promoter_name': oldPromoterName,
          'new_promoter_id': newPromoterId,
          'new_promoter_name': newPromoterName,
          'replacement_phase': replacementPhase,
          'effective_date': effectiveDate,
          'reason': reason?.trim().isEmpty == true ? null : reason?.trim(),
          'shifts_updated_count': updatedShiftsCount,
          'badge_id': createdBadgeId,
          if (replacedByUserId != null) 'replaced_by_user_id': replacedByUserId,
          'replaced_by_name': replacedByName ?? currentUser?.name ?? 'Operations',
        }),
      ).timeout(_timeout);
      if (res.statusCode == 201) {
        final List<dynamic> list = jsonDecode(res.body);
        _bumpReplacements();
        if (updatedShiftsCount > 0) _bumpSchedules();
        if (list.isNotEmpty) {
          return PromoterReplacementModel.fromJson(list.first as Map<String, dynamic>);
        }
      }
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('Create replacement error: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>> getMonitoringSnapshot({required String date}) async {
    final results = await Future.wait([
      getSupervisors(),
      getLiveDashboard(date: date),
      getStoreDailyStatuses(date: date),
      getEvaluationModels(visitDate: date),
      getDrops(date: date),
      getCollections(date: date),
    ]);
    return {
      'supervisors': results[0] as List<UserModel>,
      'live_stores': ((results[1] as Map<String, dynamic>)['live_stores'] as List<LiveStoreHub>?) ?? <LiveStoreHub>[],
      'daily_statuses': results[2] as List<StoreDailyStatusModel>,
      'evaluations': results[3] as List<EvaluationModel>,
      'drops': results[4] as List<LogisticsDropItem>,
      'collections': results[5] as List<LogisticsCollectionItem>,
    };
  }

  static Future<List<Map<String, dynamic>>> getEvaluations({int? projectId, int? storeId}) async {
    try {
      String url =
          '$baseUrl/store_evaluations?select=*,stores(store_name),projects(name),promoters(name),users(name)&order=visit_date.desc';
      if (projectId != null) url += '&project_id=eq.$projectId';
      if (storeId != null) url += '&store_id=eq.$storeId';

      final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        return list.map((item) {
          final s = item['stores'] as Map<String, dynamic>? ?? {};
          final p = item['projects'] as Map<String, dynamic>? ?? {};
          final pr = item['promoters'] as Map<String, dynamic>? ?? {};
          final u = item['users'] as Map<String, dynamic>? ?? {};

          return {
            'id': item['id'],
            'project_name': p['name'] ?? 'Campaign',
            'store_name': s['store_name'] ?? 'Store',
            'promoter_name': pr['name'] ?? 'Promoter',
            'supervisor_name': u['name'] ?? 'Supervisor',
            'visit_date': item['visit_date'],
            'overall_rating': item['overall_rating'],
            'feedback_notes': item['feedback_notes'],
          };
        }).toList();
      }
      return [];
    } catch (e) {
      if (kDebugMode) debugPrint('Get evaluations error: $e');
      return [];
    }
  }

  // ==============================================
  // 9. PHOTOS & GALLERY
  // ==============================================
  static Future<List<Map<String, dynamic>>> getPhotosGallery({int? projectId, int? storeId, String? date}) async {
    try {
      String url = '$baseUrl/store_photos?select=*,stores(store_name),projects(name),promoters(name)&order=created_at.desc';
      if (projectId != null) url += '&project_id=eq.$projectId';
      if (storeId != null) url += '&store_id=eq.$storeId';
      if (date != null) url += '&shift_date=eq.$date';

      final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        return list.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      if (kDebugMode) debugPrint('Get photos gallery error: $e');
      return [];
    }
  }

  // ==============================================
  // 10. MATRIX CALENDAR & EXCEL
  // ==============================================
  static Future<Map<String, dynamic>> getMatrix({int? projectId, String? emirate, String? chain}) async {
    if (isPreviewMode) {
      return DemoData.getMatrix(projectId: projectId, emirate: emirate, chain: chain);
    }
    try {
      String storesUrl = '$baseUrl/stores?select=*&order=emirate.asc,retailer.asc,store_name.asc';
      if (emirate != null && emirate != 'All') storesUrl += '&emirate=eq.${Uri.encodeComponent(emirate)}';
      if (chain != null && chain != 'All') storesUrl += '&chain=eq.${Uri.encodeComponent(chain)}';

      String shiftsBaseUrl =
          '$baseUrl/timemap_schedules?select=*,promoters(name,phone),projects(id,project_code,name,client_name,status,start_date,end_date,active_dates)&order=shift_date.asc,id.asc';
      if (projectId != null) shiftsBaseUrl += '&project_id=eq.$projectId';

      // Fetch stores and the first shifts page concurrently instead of sequentially.
      final initialResponses = await Future.wait([
        _http.get(Uri.parse(storesUrl), headers: headers).timeout(_timeout),
        _http.get(Uri.parse('$shiftsBaseUrl&limit=$_pageSize&offset=0'), headers: headers).timeout(_timeout),
      ]);

      final storesRes = initialResponses[0];
      if (storesRes.statusCode != 200) {
        throw ApiException('Unable to load matrix stores (HTTP ${storesRes.statusCode}).');
      }
      final firstShiftsRes = initialResponses[1];
      if (firstShiftsRes.statusCode != 200) {
        throw ApiException('Unable to load matrix shifts (HTTP ${firstShiftsRes.statusCode}).');
      }

      final List<dynamic> stores = jsonDecode(storesRes.body);
      final List<dynamic> firstPage = jsonDecode(firstShiftsRes.body);
      final List<dynamic> shifts = List<dynamic>.from(firstPage);

      int offset = _pageSize;
      bool hasMore = firstPage.length == _pageSize;
      while (hasMore) {
        final pagedUrl = '$shiftsBaseUrl&limit=$_pageSize&offset=$offset';
        final shiftsRes = await _http.get(Uri.parse(pagedUrl), headers: headers).timeout(_timeout);
        if (shiftsRes.statusCode != 200) {
          throw ApiException('Unable to load matrix shifts (HTTP ${shiftsRes.statusCode}).');
        }
        final List<dynamic> page = jsonDecode(shiftsRes.body);
        shifts.addAll(page);
        hasMore = page.length == _pageSize;
        offset += _pageSize;
      }

      final Map<String, Set<int>> dateCampaigns = {};
      for (final s in shifts) {
        final dRaw = s['shift_date'];
        if (dRaw == null) continue;
        final parsed = DateTime.tryParse(dRaw.toString());
        if (parsed == null) continue;
        final dStr = parsed.toIso8601String().split('T')[0];
        final pId = s['project_id'] as int? ?? 0;
        if (pId > 0) {
          dateCampaigns.putIfAbsent(dStr, () => <int>{}).add(pId);
        }
      }
      final Map<String, int> campaignCounts = {
        for (final entry in dateCampaigns.entries) entry.key: entry.value.length,
      };

      return {
        'stores': stores,
        'shifts': shifts,
        'campaign_counts': campaignCounts,
      };
    } on ApiException {
      rethrow;
    } catch (e) {
      if (kDebugMode) debugPrint('Get matrix error: $e');
      throw const ApiException('Cannot reach operations server to load schedule matrix.');
    }
  }

  // ==============================================
  // 11. DYNAMIC AGGREGATIONS & OPTION PROVIDERS
  // ==============================================
  static Future<List<String>> getDistinctChains() async {
    try {
      final stores = await getStores();
      final chains = <String>{};
      for (final s in stores) {
        if (s.chain != null && s.chain!.trim().isNotEmpty) {
          chains.add(s.chain!.trim());
        }
        if (s.retailer.trim().isNotEmpty) {
          chains.add(s.retailer.trim());
        }
      }
      final list = chains.toList()..sort();
      return list;
    } catch (e) {
      return ['Lulu Hypermarket', 'Carrefour', 'Union Coop', 'Spinneys', 'Nesto'];
    }
  }

  static Future<List<String>> getDistinctNationalities() async {
    final baseline = <String>[
      'Filipino',
      'Indian',
      'Pakistani',
      'Nepalese',
      'Egyptian',
      'Arabic',
      'Jordanian',
      'Syrian',
      'Lebanese',
      'African',
      'Nigerian',
      'Kenyan',
      'Ghanaian',
      'Sri Lankan',
      'Bangladeshi',
      'Emirati',
      'British',
    ];
    try {
      final promoters = await getPromoters();
      final set = baseline.toSet();
      for (final p in promoters) {
        if (p.nationality != null && p.nationality!.trim().isNotEmpty) {
          set.add(p.nationality!.trim());
        }
      }
      final list = set.toList()..sort();
      return list;
    } catch (e) {
      return baseline;
    }
  }

  static Future<List<String>> getDistinctClients() async {
    try {
      final projects = await getProjects();
      final set = <String>{};
      for (final p in projects) {
        if (p.clientName.trim().isNotEmpty) {
          set.add(p.clientName.trim());
        }
      }
      final list = set.toList()..sort();
      return list;
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, int>> getCampaignCountsForRange(String startDate, String endDate) async {
    if (isPreviewMode) return DemoData.getCampaignCountsForRange(startDate, endDate);
    try {
      final Map<String, Set<int>> map = {};
      int offset = 0;
      while (true) {
        final url =
            '$baseUrl/timemap_schedules?shift_date=gte.$startDate&shift_date=lte.$endDate&select=shift_date,project_id&order=shift_date.asc,id.asc&limit=$_pageSize&offset=$offset';
        final res = await _http.get(Uri.parse(url), headers: headers).timeout(_timeout);
        if (res.statusCode != 200) break;
        final List<dynamic> list = jsonDecode(res.body);
        for (final item in list) {
          final d = item['shift_date']?.toString();
          final p = item['project_id'] as int?;
          if (d != null && p != null && p > 0) {
            final dStr = d.split('T')[0];
            map.putIfAbsent(dStr, () => <int>{}).add(p);
          }
        }
        if (list.length < _pageSize) break;
        offset += _pageSize;
      }
      return map.map((k, v) => MapEntry(k, v.length));
    } catch (e) {
      return {};
    }
  }

  /// Formats schedule matrix rows as RFC-4180 CSV so export uses authenticated
  /// client data rather than opening an unauthenticated PostgREST URL.
  static String buildScheduleCsv(List<StoreModel> stores, List<dynamic> shifts) {
    final storeById = <int, StoreModel>{for (final s in stores) s.id: s};

    String escape(Object? raw) {
      final text = (raw ?? '').toString();
      if (text.contains(',') || text.contains('"') || text.contains('\n') || text.contains('\r')) {
        return '"${text.replaceAll('"', '""')}"';
      }
      return text;
    }

    final rows = <Map<String, dynamic>>[];
    for (final s in shifts) {
      if (s is Map<String, dynamic>) {
        rows.add(s);
      } else if (s is Map) {
        rows.add(Map<String, dynamic>.from(s));
      }
    }

    rows.sort((a, b) {
      final dateA = (a['shift_date'] ?? '').toString();
      final dateB = (b['shift_date'] ?? '').toString();
      final dateCmp = dateA.compareTo(dateB);
      if (dateCmp != 0) return dateCmp;
      final storeA = storeById[a['store_id']]?.storeName ?? '';
      final storeB = storeById[b['store_id']]?.storeName ?? '';
      final storeCmp = storeA.compareTo(storeB);
      if (storeCmp != 0) return storeCmp;
      return (a['start_time'] ?? '').toString().compareTo((b['start_time'] ?? '').toString());
    });

    final buffer = StringBuffer();
    buffer.writeln('Store,Retailer,Emirate,Date,Promoter,Start,End,Break,Status,Notes');

    for (final s in rows) {
      final store = storeById[s['store_id']];
      final promoterMap = s['promoters'] is Map ? s['promoters'] as Map : null;
      final dRaw = (s['shift_date'] ?? '').toString();
      final dateStr = dRaw.contains('T') ? dRaw.split('T').first : dRaw;
      buffer.writeln([
        escape(store?.storeName ?? 'Store #${s['store_id'] ?? ''}'),
        escape(store?.retailer ?? ''),
        escape(store?.emirate ?? ''),
        escape(dateStr),
        escape(promoterMap?['name'] ?? s['promoter_name'] ?? 'Unassigned'),
        escape(s['start_time'] ?? ''),
        escape(s['end_time'] ?? ''),
        escape(s['break_timings'] ?? ''),
        escape(s['status'] ?? ''),
        escape(s['notes'] ?? ''),
      ].join(','));
    }

    return buffer.toString();
  }

  static String get excelExportUrl => '$supabaseUrl/rest/v1/timemap_schedules?select=*';
}
