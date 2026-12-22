import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import '../widgets/widgets.dart';
import 'badge_tracker_screen.dart';
import 'create_schedule_page.dart';
import 'promoter_audit_page.dart';
import 'store_management_screen.dart';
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
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      label: 'Live',
    ),
    AppNavDestination(
      icon: Icons.calendar_month_outlined,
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
  late DateTime _selectedDate;
  bool _isLoading = true;
  String? _loadError;
  Map<String, dynamic> _kpis = {};
  List<LiveStoreHub> _allLiveStores = [];
  bool _searchOpen = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  Map<String, int> _weeklyCampaignCounts = {};
  late final ScrollController _dateStripController;
  late DateTime _anchorDate;
  late List<DateTime> _stripDays;

  static const double _stripItemWidth = 48.0;
  static const double _stripItemGap = 6.0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _currentNavIndex = widget.initialTab.clamp(0, _destinations.length - 1);
    _pageController = PageController(initialPage: _currentNavIndex);
    _dateStripController = ScrollController();
    _anchorDate = _selectedDate;
    _stripDays = List.generate(61, (i) => _anchorDate.add(Duration(days: i - 30)));
    _loadDashboardData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToSelectedDate(animate: false);
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _pageController.dispose();
    _searchController.dispose();
    _dateStripController.dispose();
    super.dispose();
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

    final duration = appMotionDuration(context, 240);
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

  Future<void> _loadDashboardData({bool isUserPull = false}) async {
    if (!isUserPull && _allLiveStores.isEmpty) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    } else {
      setState(() => _loadError = null);
    }

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final data = await ApiService.getLiveDashboard(
        date: dateStr,
        emirate: 'All',
      );

      final startStr = DateFormat('yyyy-MM-dd').format(_stripDays.first);
      final endStr = DateFormat('yyyy-MM-dd').format(_stripDays.last);
      ApiService.getCampaignCountsForRange(startStr, endStr)
          .catchError((_) => <String, int>{})
          .then((counts) {
        if (mounted) {
          setState(() => _weeklyCampaignCounts = counts);
        }
      });

      if (!mounted) return;
      setState(() {
        _kpis = (data['kpis'] as Map<String, dynamic>?) ?? {};
        _allLiveStores = (data['live_stores'] as List<LiveStoreHub>?) ?? [];
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Unable to reach operations server. Check your connection and retry.';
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
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 220), () {
      if (mounted) {
        setState(() => _searchQuery = val.trim());
      }
    });
  }

  void _switchTab(int idx) {
    if (idx == _currentNavIndex) return;
    setState(() => _currentNavIndex = idx);
    final duration = appMotionDuration(context, 220);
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

  Future<void> _openQuickCreate() async {
    final changed = await showQuickCreateSheet(context);
    if (changed == true && mounted) {
      _loadDashboardData(isUserPull: true);
    }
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
        const TimeMapCalendarScreen(isEmbedded: true),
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
            ),
            Expanded(child: pageView),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: context.tokens.canvas,
      body: pageView,
      bottomNavigationBar: AppBottomNav(
        currentIndex: _currentNavIndex,
        destinations: _destinations,
        onTap: _switchTab,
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

    final filteredStores = _allLiveStores.where((s) {
      if (_selectedEmirate != 'All' &&
          !s.emirate.toLowerCase().contains(_selectedEmirate.toLowerCase())) {
        return false;
      }
      if (query.isEmpty) return true;
      return s.storeName.toLowerCase().contains(query) ||
          s.retailer.toLowerCase().contains(query) ||
          s.supervisorName.toLowerCase().contains(query) ||
          s.projects.any((p) =>
              p.projectName.toLowerCase().contains(query) ||
              p.promoters.any((shift) => shift.promoterName.toLowerCase().contains(query)));
    }).toList();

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
    final dropsCount = _selectedEmirate == 'All'
        ? ((_kpis['pending_drops'] as num?)?.toInt() ?? 0)
        : (dropsByEmirate[_selectedEmirate] ?? 0);
    final colsCount = _selectedEmirate == 'All'
        ? ((_kpis['pending_collections'] as num?)?.toInt() ?? 0)
        : (colsByEmirate[_selectedEmirate] ?? 0);

    return AppScreenScaffold(
      title: 'Live Ops',
      subtitle: '${isToday ? 'Today · $dateShort' : dateShort}${ApiService.isPreviewMode ? ' · Sample preview' : ''}',
      bottomClearance: false,
      onRefresh: () => _loadDashboardData(isUserPull: true),
      actions: [
        if (!isToday)
          TextButton(
            onPressed: () => _selectDate(today),
            child: const Text('Today'),
          ),
        IconButton(
          icon: Icon(
            _searchOpen ? Icons.search_off_rounded : Icons.search_rounded,
            size: 21,
            color: _searchOpen ? t.accent : t.textPrimary,
          ),
          tooltip: _searchOpen ? 'Close search' : 'Search live ops',
          onPressed: () {
            setState(() {
              _searchOpen = !_searchOpen;
              if (!_searchOpen) {
                _searchController.clear();
                _searchQuery = '';
              }
            });
          },
        ),
        IconButton(
          icon: Icon(Icons.add_rounded, size: 23, color: t.textPrimary),
          tooltip: 'Create or dispatch',
          onPressed: _openQuickCreate,
        ),
        const OperatorHeaderButton(),
      ],
      slivers: [
        // Collapsible inline search bar
        if (_searchOpen || _searchQuery.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppTextField(
                controller: _searchController,
                autofocus: _searchOpen && _searchQuery.isEmpty,
                hint: 'Search stores, promoters, or leads...',
                prefixIcon: Icon(Icons.search_rounded, size: 18, color: t.textMuted),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                onChanged: _onSearchChanged,
              ),
            ),
          ),

        // Slim 1-row calendar date strip + date picker button
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(child: _buildCalendarDateStrip(today, t)),
                const SizedBox(width: 4),
                IconButton(
                  icon: Icon(Icons.calendar_today_outlined, size: 18, color: t.textSecondary),
                  tooltip: 'Pick a date',
                  onPressed: _pickDate,
                ),
              ],
            ),
          ),
        ),

        // Single hairline KPI strip
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: KpiStrip(
              items: [
                KpiStripItem(label: 'Stores', value: '${filteredStores.length}'),
                KpiStripItem(label: 'Staff', value: '${distinctStaff.length}'),
                KpiStripItem(
                  label: 'Drops',
                  value: '$dropsCount',
                  valueColor: dropsCount > 0 ? t.warning : t.textPrimary,
                ),
                KpiStripItem(
                  label: 'Collect',
                  value: '$colsCount',
                  valueColor: colsCount > 0 ? t.accent : t.textPrimary,
                ),
              ],
            ),
          ),
        ),

        // Compact emirate filter row (48dp touch height)
        SliverToBoxAdapter(
          child: SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _emirates.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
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

        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xs)),

        // Lazy sliver content
        if (_isLoading)
          const SliverToBoxAdapter(child: AppSkeletonList(count: 4))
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
              description: _searchQuery.isNotEmpty || _selectedEmirate != 'All'
                  ? 'Clear your filters to see all scheduled deployments.'
                  : 'Schedule shifts for this date to populate live coverage.',
              actionLabel: _searchQuery.isNotEmpty || _selectedEmirate != 'All'
                  ? 'Clear filters'
                  : 'Schedule shifts',
              onAction: () async {
                if (_searchQuery.isNotEmpty || _selectedEmirate != 'All') {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                    _selectedEmirate = 'All';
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
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (ctx, idx) => _buildLiveStoreCard(filteredStores[idx], t),
          ),
      ],
    );
  }

  Widget _buildCalendarDateStrip(DateTime today, AppTokens t) {
    return SizedBox(
      height: 58,
      child: ListView.separated(
        controller: _dateStripController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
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
            child: InkWell(
              onTap: () => _selectDate(day),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: AnimatedContainer(
                duration: appMotionDuration(context, 160),
                width: _stripItemWidth,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? t.inkPrimary : t.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: isSelected
                        ? t.inkPrimary
                        : (isToday ? t.accent : t.borderSubtle),
                    width: isSelected || isToday ? 1.5 : 1.0,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      DateFormat('E').format(day),
                      style: AppText.overline.copyWith(
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.0,
                        color: isSelected ? t.onInkPrimary.withOpacity(0.75) : t.textMuted,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${day.day}',
                      style: AppText.bodyBold.copyWith(
                        fontSize: 14.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: isSelected ? t.onInkPrimary : t.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: count > 0
                            ? (isSelected ? t.onInkPrimary : t.accent)
                            : Colors.transparent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLiveStoreCard(LiveStoreHub store, AppTokens t) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InitialsAvatar(name: store.retailer, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.storeName,
                        style: AppText.title.copyWith(color: t.textPrimary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${store.retailer} · ${store.emirate} · Lead: ${store.supervisorName}',
                        style: AppText.caption.copyWith(color: t.textSecondary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (final project in store.projects) ...[
            Divider(height: 1, thickness: 1, color: t.borderSubtle),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      project.projectName,
                      style: AppText.label.copyWith(color: t.accent),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${project.promoters.length} staff',
                    style: AppText.caption.copyWith(
                      color: t.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            for (final p in project.promoters)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(14, 2, 4, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  p.promoterName,
                                  style: AppText.bodyBold.copyWith(color: t.textPrimary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              StatusBadge.fromStatus(p.status),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${formatShiftRange(p.startTime, p.endTime)}'
                            '${(p.breakTimings != null && p.breakTimings!.isNotEmpty) ? " · Break ${p.breakTimings}" : ""}',
                            style: AppText.mono.copyWith(fontSize: 11.5, color: t.textMuted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.phone_outlined, size: 19, color: t.textSecondary),
                      tooltip: 'Call ${p.promoterName}',
                      onPressed: () => _makeCall(p.promoterPhone),
                    ),
                    IconButton(
                      icon: Icon(Icons.chat_bubble_outline_rounded, size: 19, color: t.success),
                      tooltip: 'WhatsApp ${p.promoterName}',
                      onPressed: () => _openWhatsApp(p.promoterPhone),
                    ),
                    IconButton(
                      icon: Icon(Icons.star_outline_rounded, size: 20, color: t.accent),
                      tooltip: 'Audit ${p.promoterName}',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PromoterAuditPage(
                              promoterId: p.promoterId,
                              promoterName: p.promoterName,
                              promoterPhone: p.promoterPhone,
                              projectId: project.projectId,
                              storeId: store.storeId,
                              storeName: store.storeName,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _makeCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleanPhone.isEmpty) {
      _showNotice('No phone number available.');
      return;
    }
    final uri = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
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
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      _showNotice('Unable to open WhatsApp for $phone.');
    }
  }

  void _showNotice(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}
