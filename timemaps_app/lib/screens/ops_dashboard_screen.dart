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

  static const double _stripItemWidth = 52.0;
  static const double _stripItemGap = 8.0;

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
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 220), () {
      if (mounted) setState(() => _searchQuery = val.trim());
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
      bottomClearance: false,
      onRefresh: () => _loadDashboardData(isUserPull: true),
      actions: [
        IconButton(
          icon: Icon(Icons.add_rounded, size: 24, color: t.textPrimary),
          tooltip: 'Create or dispatch',
          onPressed: _openQuickCreate,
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

        // Spacious 2x2 modern KPI grid (zero label truncation!)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: KpiStrip(
              items: [
                KpiStripItem(
                  label: 'Live stores',
                  value: '${filteredStores.length}',
                  icon: Icons.storefront_rounded,
                  valueColor: t.accent,
                ),
                KpiStripItem(
                  label: 'Active staff',
                  value: '${distinctStaff.length}',
                  icon: Icons.groups_rounded,
                  valueColor: t.success,
                ),
                KpiStripItem(
                  label: 'Drops due',
                  value: '$pendingDrops',
                  icon: Icons.local_shipping_rounded,
                  valueColor: pendingDrops > 0 ? t.warning : t.textPrimary,
                ),
                KpiStripItem(
                  label: 'Collections',
                  value: '$pendingCols',
                  icon: Icons.repeat_rounded,
                  valueColor: pendingCols > 0 ? t.accent : t.textPrimary,
                ),
              ],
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
              subtitle: _selectedEmirate == 'All'
                  ? '${filteredStores.length} stores across UAE'
                  : '${filteredStores.length} stores in $_selectedEmirate',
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
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (ctx, idx) => _buildLiveStoreCard(filteredStores[idx], t),
          ),
      ],
    );
  }

  Widget _buildCalendarDateStrip(DateTime today, AppTokens t) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final extraHeight = textScale > 1.0 ? (textScale - 1.0) * 84.0 : 0.0;
    final stripHeight = 72.0 + extraHeight;

    return SizedBox(
      height: stripHeight,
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
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: appMotionDuration(context, 160),
                width: _stripItemWidth,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? t.inkPrimary
                      : (isToday ? t.accentSoft : t.surface),
                  borderRadius: BorderRadius.circular(14),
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
                            ? t.onInkPrimary.withOpacity(0.75)
                            : (isToday ? t.accent : t.textMuted),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${day.day}',
                      style: AppText.bodyBold.copyWith(
                        fontSize: 15.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: isSelected
                            ? t.onInkPrimary
                            : (isToday ? t.accent : t.textPrimary),
                      ),
                    ),
                    const SizedBox(height: 5),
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Store Header (generous wrapping, zero truncation)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InitialsAvatar(name: store.retailer, size: 42),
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
                          style: AppText.label.copyWith(color: t.accent),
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
    );
  }

  // Dedicated 3-line layout so promoter name, shift, break, AND actions NEVER truncate!
  Widget _buildPromoterRow(LiveStoreHub store, int projectId, LivePromoterShift p, AppTokens t) {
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
            if (p.breakTimings != null && p.breakTimings!.isNotEmpty)
              Text(
                'Break ${p.breakTimings}',
                style: AppText.caption.copyWith(color: t.textMuted),
              ),
          ],
        ),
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
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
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
    );
  }
}
