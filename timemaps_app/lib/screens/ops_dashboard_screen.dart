import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import '../widgets/widgets.dart';
import 'badge_tracker_screen.dart';
import 'create_schedule_page.dart';
import 'promoter_audit_page.dart';
import 'store_management_screen.dart';
import 'supervisor_monitoring_screen.dart';
import 'timemap_calendar_screen.dart';

class OpsDashboardScreen extends StatefulWidget {
  final int initialTab;
  const OpsDashboardScreen({super.key, this.initialTab = 0});

  @override
  State<OpsDashboardScreen> createState() => _OpsDashboardScreenState();
}

class _OpsDashboardScreenState extends State<OpsDashboardScreen> {
  static const List<AppNavDestination> _destinations = [
    AppNavDestination(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Live',
    ),
    AppNavDestination(
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_month_rounded,
      label: 'Schedule',
    ),
    AppNavDestination(
      icon: Icons.badge_outlined,
      activeIcon: Icons.badge_rounded,
      label: 'Badges',
    ),
    AppNavDestination(
      icon: Icons.storefront_outlined,
      activeIcon: Icons.storefront_rounded,
      label: 'Stores',
    ),
  ];

  static const List<String> _emirates = [
    'All',
    'Dubai',
    'Abu Dhabi',
    'Sharjah',
    'Ajman',
    'Al Ain',
    'Ras Al Khaimah',
    'Fujairah',
    'Umm Al Quwain',
  ];

  late int _currentNavIndex;
  late PageController _pageController;
  String _selectedEmirate = 'All';
  int _selectedProjectId = 0; // 0 = All projects
  List<ProjectModel> _projects = [];
  late DateTime _selectedDate;
  bool _isLoading = true;
  String? _loadError;
  Map<String, dynamic> _kpis = {};
  List<LiveStoreHub> _allLiveStores = [];
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  Map<String, int> _weeklyCampaignCounts = {};
  late final ScrollController _dateStripController;
  late DateTime _anchorDate;
  late List<DateTime> _stripDays;
  final Map<String, Map<String, dynamic>> _dashboardCache = {};
  String? _loadedCountsRangeKey;
  int _dashboardRequestSeq = 0;
  int _projectFocusSeq = 0;
  final ValueNotifier<ProjectFocusRequest?> _calendarFocusRequest =
      ValueNotifier<ProjectFocusRequest?>(null);

  static const double _stripItemWidth = 58.0;
  static const double _stripItemGap = 8.0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _currentNavIndex = widget.initialTab.clamp(0, _destinations.length - 1);
    _pageController = PageController(initialPage: _currentNavIndex);
    _anchorDate = _selectedDate;
    _stripDays = List.generate(61, (i) => _anchorDate.add(Duration(days: i - 30)));
    // Seed scroll offset near Today (index 30) so the strip never opens stranded at index 0.
    _dateStripController = ScrollController(
      initialScrollOffset: 30 * (_stripItemWidth + _stripItemGap) - 140.0,
    );
    ApiService.schedulesVersion.addListener(_onExternalDataChanged);
    ApiService.storesVersion.addListener(_onExternalDataChanged);
    ApiService.masterDataVersion.addListener(_onMasterDataChanged);
    _loadProjects();
    _loadDashboardData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToSelectedDate(animate: false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollToSelectedDate(animate: false);
      });
    });
  }

  @override
  void dispose() {
    ApiService.schedulesVersion.removeListener(_onExternalDataChanged);
    ApiService.storesVersion.removeListener(_onExternalDataChanged);
    ApiService.masterDataVersion.removeListener(_onMasterDataChanged);
    _searchDebounce?.cancel();
    _pageController.dispose();
    _searchController.dispose();
    _dateStripController.dispose();
    _calendarFocusRequest.dispose();
    super.dispose();
  }

  void _onExternalDataChanged() {
    _dashboardCache.clear();
    _loadedCountsRangeKey = null;
    if (mounted) {
      _loadDashboardData(isUserPull: true, forceCounts: true);
    }
  }

  void _onMasterDataChanged() {
    if (mounted) _loadProjects();
  }

  Future<void> _loadProjects() async {
    try {
      final list = await ApiService.getProjects();
      if (mounted) setState(() => _projects = list);
    } catch (_) {
      // Fall back to projects visible in the live dashboard payload.
    }
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _ensureSelectedDateInStrip() {
    if (!_stripDays.any((d) => _isSameDay(d, _selectedDate))) {
      _anchorDate = _selectedDate;
      _stripDays = List.generate(61, (i) => _anchorDate.add(Duration(days: i - 30)));
    }
  }

  void _scrollToSelectedDate({bool animate = true}) {
    if (!_dateStripController.hasClients) return;
    final index = _stripDays.indexWhere((d) => _isSameDay(d, _selectedDate));
    if (index == -1) return;

    final viewportWidth = MediaQuery.sizeOf(context).width;
    final itemOffset = index * (_stripItemWidth + _stripItemGap);
    final targetOffset = itemOffset - (viewportWidth / 2) + (_stripItemWidth / 2);
    final clamped = targetOffset.clamp(0.0, _dateStripController.position.maxScrollExtent);

    final duration = appMotionDuration(context, 140);
    if (animate && duration > Duration.zero) {
      _dateStripController.animateTo(
        clamped,
        duration: duration,
        curve: Curves.easeOutCubic,
      );
    } else {
      _dateStripController.jumpTo(clamped);
    }
  }

  Future<void> _loadDashboardData({
    bool isUserPull = false,
    bool forceCounts = false,
  }) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final reqSeq = ++_dashboardRequestSeq;
    final cached = !isUserPull ? _dashboardCache[dateStr] : null;

    if (cached != null) {
      setState(() {
        _kpis = (cached['kpis'] as Map<String, dynamic>?) ?? {};
        _allLiveStores = (cached['live_stores'] as List<LiveStoreHub>?) ?? [];
        _isLoading = false;
        _loadError = null;
      });
    } else if (!isUserPull && _allLiveStores.isEmpty) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    } else {
      setState(() => _loadError = null);
    }

    final startStr = DateFormat('yyyy-MM-dd').format(_stripDays.first);
    final endStr = DateFormat('yyyy-MM-dd').format(_stripDays.last);
    final rangeKey = '${startStr}_$endStr';
    final shouldFetchCounts = forceCounts || isUserPull || _loadedCountsRangeKey != rangeKey;

    if (shouldFetchCounts) {
      ApiService.getCampaignCountsForRange(startStr, endStr)
          .catchError((_) => <String, int>{})
          .then((counts) {
        if (mounted && counts.isNotEmpty) {
          _loadedCountsRangeKey = rangeKey;
          setState(() => _weeklyCampaignCounts = counts);
        }
      });
    }

    try {
      final data = await ApiService.getLiveDashboard(
        date: dateStr,
        emirate: 'All',
      );
      _dashboardCache[dateStr] = data;

      if (!mounted || reqSeq != _dashboardRequestSeq) return;
      setState(() {
        _kpis = (data['kpis'] as Map<String, dynamic>?) ?? {};
        _allLiveStores = (data['live_stores'] as List<LiveStoreHub>?) ?? [];
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || reqSeq != _dashboardRequestSeq) return;
      setState(() {
        _isLoading = false;
        if (cached == null) _loadError = e.message;
      });
    } catch (_) {
      if (!mounted || reqSeq != _dashboardRequestSeq) return;
      setState(() {
        _isLoading = false;
        if (cached == null) {
          _loadError = 'Unable to reach operations server. Check your connection and retry.';
        }
      });
    }
  }

  void _selectDate(DateTime date, {bool scroll = true}) {
    final normalized = DateTime(date.year, date.month, date.day);
    if (_isSameDay(normalized, _selectedDate)) return;
    setState(() {
      _selectedDate = normalized;
      _ensureSelectedDateInStrip();
    });
    _loadDashboardData();
    if (scroll) _scrollToSelectedDate(animate: true);
  }

  void _onSearchChanged(String val) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 140), () {
      if (mounted) setState(() => _searchQuery = val.trim());
    });
  }

  void _switchTab(int idx) {
    if (idx == _currentNavIndex) return;
    setState(() => _currentNavIndex = idx);
    final duration = appMotionDuration(context, 130);
    if (duration == Duration.zero) {
      _pageController.jumpToPage(idx);
    } else {
      _pageController.animateToPage(
        idx,
        duration: duration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _openProjectInSchedule(int projectId, {bool openDetails = false}) {
    _calendarFocusRequest.value = ProjectFocusRequest(
      projectId: projectId,
      openDetails: openDetails,
      seq: ++_projectFocusSeq,
    );
    _switchTab(1);
  }

  Future<void> _openQuickCreate() async {
    await showQuickCreateSheet(context);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (picked != null) _selectDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    final isExpanded = MediaQuery.sizeOf(context).width >= 600;
    final pageView = PageView(
      controller: _pageController,
      physics: const NeverScrollableScrollPhysics(),
      onPageChanged: (idx) => setState(() => _currentNavIndex = idx),
      children: [
        _buildDashboardView(context),
        TimeMapCalendarScreen(
          isEmbedded: true,
          focusProjectRequest: _calendarFocusRequest,
        ),
        const BadgeTrackerScreen(isEmbedded: true),
        const StoreManagementScreen(isEmbedded: true),
      ],
    );

    if (isExpanded) {
      return Scaffold(
        backgroundColor: context.tokens.canvas,
        body: Row(
          children: [
            AppNavRail(
              currentIndex: _currentNavIndex,
              destinations: _destinations,
              onTap: _switchTab,
              onQuickCreate: _openQuickCreate,
            ),
            Expanded(child: pageView),
          ],
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      backgroundColor: context.tokens.canvas,
      body: pageView,
      bottomNavigationBar: AppBottomNav(
        currentIndex: _currentNavIndex,
        destinations: _destinations,
        onTap: _switchTab,
        onQuickCreate: _openQuickCreate,
      ),
    );
  }

  Widget _buildDashboardView(BuildContext context) {
    final t = context.tokens;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isToday = _isSameDay(_selectedDate, today);
    final dateShort = DateFormat('EEE, d MMM').format(_selectedDate);
    final query = _searchQuery.toLowerCase();

    final projectOptionsMap = <int, ({int id, String name, String client})>{};
    for (final p in _projects) {
      projectOptionsMap[p.id] = (id: p.id, name: p.name, client: p.clientName);
    }
    final liveStoreCountByProject = <int, int>{};
    for (final s in _allLiveStores) {
      for (final p in s.projects) {
        projectOptionsMap.putIfAbsent(
          p.projectId,
          () => (id: p.projectId, name: p.projectName, client: ''),
        );
        liveStoreCountByProject[p.projectId] =
            (liveStoreCountByProject[p.projectId] ?? 0) + 1;
      }
    }
    final projectOptions = projectOptionsMap.values.toList()
      ..sort((a, b) {
        final nameCmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        return nameCmp != 0 ? nameCmp : a.id.compareTo(b.id);
      });
    final nameCounts = <String, int>{};
    for (final p in projectOptions) {
      final key = p.name.trim().toLowerCase();
      nameCounts[key] = (nameCounts[key] ?? 0) + 1;
    }
    final selectedProjectName =
        _selectedProjectId == 0 ? null : projectOptionsMap[_selectedProjectId]?.name;

    final filteredStores = <LiveStoreHub>[];
    for (final s in _allLiveStores) {
      if (_selectedEmirate != 'All' &&
          !s.emirate.toLowerCase().contains(_selectedEmirate.toLowerCase())) {
        continue;
      }

      final matchingProjects = _selectedProjectId == 0
          ? s.projects
          : s.projects.where((p) => p.projectId == _selectedProjectId).toList();
      if (matchingProjects.isEmpty) continue;

      if (query.isNotEmpty) {
        final matchStore = s.storeName.toLowerCase().contains(query) ||
            s.retailer.toLowerCase().contains(query) ||
            s.supervisorName.toLowerCase().contains(query);
        final matchProject = matchingProjects.any((p) =>
            p.projectName.toLowerCase().contains(query) ||
            p.promoters.any((shift) => shift.promoterName.toLowerCase().contains(query)));
        if (!matchStore && !matchProject) continue;
      }

      filteredStores.add(
        _selectedProjectId == 0
            ? s
            : LiveStoreHub(
                storeId: s.storeId,
                storeName: s.storeName,
                retailer: s.retailer,
                emirate: s.emirate,
                branchCode: s.branchCode,
                storeContactPhone: s.storeContactPhone,
                supervisorId: s.supervisorId,
                supervisorName: s.supervisorName,
                supervisorPhone: s.supervisorPhone,
                projects: matchingProjects,
              ),
      );
    }

    final distinctStaff = <int>{};
    for (final s in filteredStores) {
      for (final p in s.projects) {
        for (final shift in p.promoters) {
          if (shift.promoterId > 0) distinctStaff.add(shift.promoterId);
        }
      }
    }

    final dropsByEmirate =
        (_kpis['pending_drops_by_emirate'] as Map?)?.cast<String, int>() ?? const <String, int>{};
    final colsByEmirate =
        (_kpis['pending_collections_by_emirate'] as Map?)?.cast<String, int>() ?? const <String, int>{};
    int countForEmirate(Map<String, int> byEm, String em) {
      final target = em.toLowerCase();
      int sum = 0;
      byEm.forEach((k, v) {
        if (k.toLowerCase().contains(target)) sum += v;
      });
      return sum;
    }
    final pendingDrops = _selectedEmirate == 'All'
        ? ((_kpis['pending_drops'] as num?)?.toInt() ?? 0)
        : countForEmirate(dropsByEmirate, _selectedEmirate);
    final pendingCols = _selectedEmirate == 'All'
        ? ((_kpis['pending_collections'] as num?)?.toInt() ?? 0)
        : countForEmirate(colsByEmirate, _selectedEmirate);

    return AppScreenScaffold(
      title: 'Live Ops',
      subtitle: '${isToday ? 'Today · $dateShort' : dateShort}${ApiService.isPreviewMode ? ' · Sample preview' : ''}',
      bottomClearance: true,
      onRefresh: () => _loadDashboardData(isUserPull: true),
      actions: [
        if (isToday)
          const Padding(
            padding: EdgeInsetsDirectional.only(end: 4),
            child: Center(
              child: StatusBadge(
                label: 'LIVE',
                variant: StatusVariant.success,
                showDot: true,
                livePulse: true,
              ),
            ),
          ),
        IconButton(
          icon: Icon(Icons.supervisor_account_rounded, size: 22, color: t.textPrimary),
          tooltip: 'Supervisor monitoring',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SupervisorMonitoringScreen()),
            );
          },
        ),
        const OperatorHeaderButton(),
      ],
      slivers: [
        // Month/date controls + horizontal day strip
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        DateFormat('MMMM yyyy').format(_selectedDate),
                        style: AppText.title.copyWith(color: t.textPrimary),
                      ),
                    ),
                    if (!isToday)
                      TextButton(
                        onPressed: () => _selectDate(today),
                        child: const Text('Back to today'),
                      ),
                    IconButton(
                      icon: Icon(Icons.calendar_month_outlined, size: 20, color: t.textSecondary),
                      tooltip: 'Choose date',
                      onPressed: _pickDate,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _buildCalendarDateStrip(today, t),
              ],
            ),
          ),
        ),

        // Bento Hero KPI section (dominant Live Coverage card + compact Logistics tiles)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildBentoKpis(
              storesCount: filteredStores.length,
              totalStores: _allLiveStores.length,
              staffCount: distinctStaff.length,
              pendingDrops: pendingDrops,
              pendingCols: pendingCols,
              t: t,
            ),
          ),
        ),

        // Clean modern search bar
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                boxShadow: t.cardShadow,
              ),
              child: TextField(
                controller: _searchController,
                style: AppText.body.copyWith(color: t.textPrimary),
                decoration: InputDecoration(
                  fillColor: t.surface,
                  hintText: 'Search stores, promoters, or leads...',
                  prefixIcon: Icon(Icons.search_rounded, size: 20, color: t.textMuted),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchDebounce?.cancel();
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
                onChanged: (val) {
                  setState(() {});
                  _onSearchChanged(val);
                },
              ),
            ),
          ),
        ),

        // Project filter dropdown (kept directly on Home page)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SearchableSelectField<int>.compact(
                  label: 'Project',
                  value: projectOptionsMap.containsKey(_selectedProjectId) ? _selectedProjectId : 0,
                  prefixIcon: Icon(Icons.campaign_outlined, size: 17, color: t.textMuted),
                  options: [
                    const SearchableOption<int>(value: 0, label: 'All projects'),
                    ...projectOptions.map((p) {
                      final isDup = (nameCounts[p.name.trim().toLowerCase()] ?? 0) > 1;
                      final todayStores = liveStoreCountByProject[p.id] ?? 0;
                      final projCode = _projects
                          .where((m) => m.id == p.id)
                          .firstOrNull
                          ?.projectCode;
                      final parts = <String>[
                        if (projCode != null && projCode.isNotEmpty) projCode
                        else if (isDup) '#${p.id}',
                        if (p.client.isNotEmpty) p.client,
                        if (isDup || todayStores > 0)
                          '$todayStores store${todayStores == 1 ? '' : 's'} today',
                      ];
                      return SearchableOption<int>(
                        value: p.id,
                        label: p.name,
                        subtitle: parts.isNotEmpty ? parts.join(' · ') : null,
                      );
                    }),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedProjectId = val);
                  },
                ),
                if (_selectedProjectId != 0 && projectOptionsMap.containsKey(_selectedProjectId)) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton.secondary(
                          label: 'Full schedule',
                          icon: Icons.calendar_view_month_outlined,
                          height: 40,
                          singleLine: true,
                          padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 8),
                          onPressed: () => _openProjectInSchedule(_selectedProjectId),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppButton.secondary(
                          label: 'All days & staff',
                          icon: Icons.people_outline_rounded,
                          height: 40,
                          singleLine: true,
                          padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 8),
                          onPressed: () => _openProjectInSchedule(
                            _selectedProjectId,
                            openDetails: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),

        // Emirate capsule filter row
        SliverToBoxAdapter(
          child: SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _emirates.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final em = _emirates[i];
                return FilterPill(
                  label: em,
                  isSelected: _selectedEmirate == em,
                  onTap: () => setState(() => _selectedEmirate = em),
                );
              },
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 8)),

        // Section heading
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SectionHeader(
              title: 'Deployed stores',
              subtitle: [
                '${filteredStores.length} store${filteredStores.length == 1 ? '' : 's'}',
                if (_selectedEmirate != 'All') 'in $_selectedEmirate' else 'across UAE',
                if (selectedProjectName != null) '· $selectedProjectName',
              ].join(' '),
              bottomGap: 0,
            ),
          ),
        ),

        // Lazy sliver store cards
        if (_isLoading)
          const SliverToBoxAdapter(child: AppSkeletonList(count: 3))
        else if (_loadError != null)
          SliverToBoxAdapter(
            child: EmptyState.error(
              message: _loadError!,
              onRetry: _loadDashboardData,
            ),
          )
        else if (filteredStores.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.storefront_outlined,
              title: 'No live stores for this view',
              description: _searchQuery.isNotEmpty ||
                      _selectedEmirate != 'All' ||
                      _selectedProjectId != 0
                  ? 'Clear your filters to see all scheduled deployments.'
                  : 'Schedule shifts for this date to populate live coverage.',
              actionLabel: _searchQuery.isNotEmpty ||
                      _selectedEmirate != 'All' ||
                      _selectedProjectId != 0
                  ? 'Clear filters'
                  : 'Schedule shifts',
              onAction: () async {
                if (_searchQuery.isNotEmpty ||
                    _selectedEmirate != 'All' ||
                    _selectedProjectId != 0) {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                    _selectedEmirate = 'All';
                    _selectedProjectId = 0;
                  });
                } else {
                  final res = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CreateSchedulePage()),
                  );
                  if (res == true && mounted) _loadDashboardData();
                }
              },
            ),
          )
        else
          SliverList.separated(
            itemCount: filteredStores.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (ctx, idx) => _buildLiveStoreCard(filteredStores[idx], t),
          ),
      ],
    );
  }

  Widget _buildCalendarDateStrip(DateTime today, AppTokens t) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final extraHeight = textScale > 1.0 ? (textScale - 1.0) * 84.0 : 0.0;
    final stripHeight = 80.0 + extraHeight;

    return SizedBox(
      height: stripHeight,
      child: ListView.separated(
        controller: _dateStripController,
        scrollDirection: Axis.horizontal,
        itemCount: _stripDays.length,
        separatorBuilder: (_, __) => const SizedBox(width: _stripItemGap),
        itemBuilder: (context, index) {
          final day = _stripDays[index];
          final isSelected = _isSameDay(day, _selectedDate);
          final isToday = _isSameDay(day, today);
          final dStr = DateFormat('yyyy-MM-dd').format(day);
          final count = _weeklyCampaignCounts[dStr] ?? 0;

          return Semantics(
            button: true,
            selected: isSelected,
            label: '${DateFormat('EEEE d MMMM').format(day)}${count > 0 ? ", $count campaigns" : ""}',
            child: PressScale(
              scale: 0.94,
              child: InkWell(
                onTap: () {
                  AppHaptics.tick();
                  _selectDate(day);
                },
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: appMotionDuration(context, 190),
                  curve: AppMotion.easeOutStrong,
                  width: _stripItemWidth,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? t.inkPrimary
                        : (isToday ? t.surfaceSubtle : t.surface),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: isSelected ? const <BoxShadow>[] : t.cardShadow,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormat('E').format(day),
                        style: AppText.caption.copyWith(
                          fontSize: 11.5,
                          color: isSelected
                              ? t.onInkPrimary.withValues(alpha: 0.72)
                              : t.textMuted,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${day.day}',
                        style: AppText.bodyBold.copyWith(
                          fontSize: 16,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: isSelected
                              ? t.onInkPrimary
                              : t.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (count > 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '$count Cmp',
                              maxLines: 1,
                              softWrap: false,
                              style: AppText.caption.copyWith(
                                fontSize: 11.0,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? t.onInkPrimary.withValues(alpha: 0.85)
                                    : t.accent,
                              ),
                            ),
                          ),
                        )
                      else
                        const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBentoKpis({
    required int storesCount,
    required int totalStores,
    required int staffCount,
    required int pendingDrops,
    required int pendingCols,
    required AppTokens t,
  }) {
    final coverageRatio = totalStores > 0 ? (storesCount / totalStores).clamp(0.0, 1.0) : 0.0;

    final heroCard = AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Live coverage',
                  style: AppText.caption.copyWith(color: t.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: AnimatedRollingNumber(
                    value: storesCount,
                    style: AppText.heroNumber.copyWith(color: t.textPrimary),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'stores live',
                      style: AppText.caption.copyWith(color: t.textSecondary),
                    ),
                    StatusBadge(
                      label: '$staffCount staff',
                      variant: StatusVariant.success,
                      showDot: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          ProgressRing(
            progress: coverageRatio,
            size: 62,
            strokeWidth: 4.5,
            color: t.inkPrimary,
            trackColor: t.surfaceSubtle,
            center: Padding(
              padding: const EdgeInsets.all(10),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${(coverageRatio * 100).round()}%',
                  maxLines: 1,
                  style: AppText.label.copyWith(
                    fontWeight: FontWeight.w700,
                    color: t.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    final dropsCard = _BentoSideTile(
      label: 'Drops due',
      value: pendingDrops,
      icon: Icons.local_shipping_outlined,
      color: pendingDrops > 0 ? t.warning : t.textPrimary,
    );

    final colsCard = _BentoSideTile(
      label: 'Collections',
      value: pendingCols,
      icon: Icons.repeat_rounded,
      color: t.textPrimary,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heroCard,
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: dropsCard),
              const SizedBox(width: 10),
              Expanded(child: colsCard),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLiveStoreCard(LiveStoreHub store, AppTokens t) {
    final primaryPhone = (store.storeContactPhone?.trim().isNotEmpty ?? false)
        ? store.storeContactPhone!
        : store.supervisorPhone;

    return RepaintBoundary(
      child: Dismissible(
      key: ValueKey<String>('store_swipe_${store.storeId}'),
      background: Container(
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsetsDirectional.only(start: 20),
        decoration: BoxDecoration(
          color: t.accentSoft,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.phone_rounded, color: t.accent, size: 20),
            const SizedBox(width: 6),
            Text('Call', style: AppText.label.copyWith(color: t.accent)),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 20),
        decoration: BoxDecoration(
          color: t.successSoft,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('WhatsApp', style: AppText.label.copyWith(color: t.success)),
            const SizedBox(width: 6),
            Icon(Icons.chat_bubble_rounded, color: t.success, size: 19),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        AppHaptics.confirm();
        if (direction == DismissDirection.startToEnd) {
          await _makeCall(primaryPhone);
        } else {
          await _openWhatsApp(primaryPhone);
        }
        return false; // Snap back non-destructively!
      },
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Store Header with restored chain brand avatar
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InitialsAvatar(
                  name: store.storeName.toLowerCase().contains('lulu') ? 'Lulu' : store.retailer,
                  brandKey: store.storeName,
                  size: 42,
                  useBrandColor: true,
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.storeName,
                      style: AppText.title.copyWith(color: t.textPrimary),
                      softWrap: true,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${store.retailer} · ${store.emirate}',
                      style: AppText.caption.copyWith(color: t.textSecondary),
                      softWrap: true,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Field lead: ${store.supervisorName}',
                      style: AppText.caption.copyWith(color: t.textMuted),
                      softWrap: true,
                    ),
                  ],
                ),
              ),
            ],
          ),

          for (final project in store.projects) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: t.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          project.projectName,
                          style: AppText.label.copyWith(color: t.textPrimary),
                          softWrap: true,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${project.promoters.length} staff',
                        style: AppText.caption.copyWith(
                          color: t.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (int i = 0; i < project.promoters.length; i++) ...[
                    if (i > 0) ...[
                      const SizedBox(height: 10),
                      Divider(height: 1, color: t.borderSubtle),
                      const SizedBox(height: 10),
                    ],
                    _buildPromoterRow(store, project.projectId, project.promoters[i], t),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    ),
    ),
    );
  }

  // Dedicated layout with Flighty-style live shift progress bar (zero truncation!)
  Widget _buildPromoterRow(LiveStoreHub store, int projectId, LivePromoterShift p, AppTokens t) {
    final shiftProgress = _computeShiftProgress(p.startTime, p.endTime);
    final now = DateTime.now();
    final isViewingToday = _isSameDay(_selectedDate, DateTime(now.year, now.month, now.day));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                p.promoterName,
                style: AppText.bodyBold.copyWith(color: t.textPrimary),
                softWrap: true,
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge.fromStatus(p.status),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 2,
          children: [
            Text(
              formatShiftRange(p.startTime, p.endTime),
              style: AppText.mono.copyWith(color: t.textSecondary),
            ),
            if (formatBreakTimings(p.breakTimings) case final breakLabel?)
              Text(
                'Break $breakLabel',
                style: AppText.caption.copyWith(color: t.textMuted),
              ),
          ],
        ),
        if (isViewingToday && shiftProgress != null) ...[
          const SizedBox(height: 8),
          _ShiftProgressTrack(
            progress: shiftProgress.ratio,
            label: shiftProgress.label,
            color: shiftProgress.isActive ? t.success : t.accent,
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _TonalActionChip(
                icon: Icons.phone_rounded,
                label: 'Call',
                color: t.textPrimary,
                bg: t.surface,
                onTap: () => _makeCall(p.promoterPhone),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _TonalActionChip(
                icon: Icons.chat_bubble_rounded,
                label: 'Chat',
                color: t.success,
                bg: t.surface,
                onTap: () => _openWhatsApp(p.promoterPhone),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _TonalActionChip(
                icon: Icons.star_rounded,
                label: 'Audit',
                color: t.accent,
                bg: t.surface,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PromoterAuditPage(
                        promoterId: p.promoterId,
                        promoterName: p.promoterName,
                        promoterPhone: p.promoterPhone,
                        projectId: projectId,
                        storeId: store.storeId,
                        storeName: store.storeName,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _makeCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleanPhone.isEmpty) {
      _showNotice('No phone number available.');
      return;
    }
    final uri = Uri.parse('tel:$cleanPhone');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        _showNotice('Unable to place call to $phone.');
      }
    } catch (_) {
      _showNotice('Unable to place call to $phone.');
    }
  }

  Future<void> _openWhatsApp(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.isEmpty) {
      _showNotice('No WhatsApp number available.');
      return;
    }
    final uri = Uri.parse('https://wa.me/$cleanPhone');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _showNotice('Unable to open WhatsApp for $phone.');
      }
    } catch (_) {
      _showNotice('Unable to open WhatsApp for $phone.');
    }
  }

  void _showNotice(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  ({double ratio, String label, bool isActive})? _computeShiftProgress(
    String startRaw,
    String endRaw,
  ) {
    int? toMinutes(String raw) {
      final parts = raw.trim().split(':');
      if (parts.length < 2) return null;
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h == null || m == null) return null;
      return h * 60 + m;
    }

    final start = toMinutes(startRaw);
    var end = toMinutes(endRaw);
    if (start == null || end == null || start == end) return null;
    if (end < start) end += 24 * 60;

    final now = DateTime.now();
    var current = now.hour * 60 + now.minute;
    if (current < start && end > 24 * 60) current += 24 * 60;

    if (current < start) {
      final minsUntil = start - current;
      final lbl = minsUntil >= 60 ? 'Starts in ${minsUntil ~/ 60}h' : 'Starts in ${minsUntil}m';
      return (ratio: 0.0, label: lbl, isActive: false);
    }
    if (current >= end) {
      return (ratio: 1.0, label: 'Completed', isActive: false);
    }
    final ratio = ((current - start) / (end - start)).clamp(0.0, 1.0);
    final left = end - current;
    final lbl = left >= 60 ? '${left ~/ 60}h ${left % 60}m left' : '${left}m left';
    return (ratio: ratio, label: lbl, isActive: true);
  }
}

class _BentoSideTile extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  const _BentoSideTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AppCard.compact(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(color: t.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          AnimatedRollingNumber(
            value: value,
            style: AppText.display.copyWith(fontSize: 22, color: color),
          ),
        ],
      ),
    );
  }
}

class _ShiftProgressTrack extends StatelessWidget {
  final double progress;
  final String label;
  final Color color;

  const _ShiftProgressTrack({
    required this.progress,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: SizedBox(
              height: 4,
              child: Stack(
                children: [
                  Positioned.fill(child: ColoredBox(color: t.borderStrong.withValues(alpha: 0.45))),
                  FractionallySizedBox(
                    widthFactor: progress.clamp(0.0, 1.0),
                    child: ColoredBox(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: AppText.caption.copyWith(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _TonalActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _TonalActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.95,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: () {
            AppHaptics.light();
            onTap();
          },
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label.copyWith(fontSize: 12, color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
