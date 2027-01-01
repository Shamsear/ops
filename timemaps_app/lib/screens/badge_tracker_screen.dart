import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'create_badge_page.dart';

class BadgeTrackerScreen extends StatefulWidget {
  final bool isEmbedded;
  const BadgeTrackerScreen({super.key, this.isEmbedded = false});

  /// Maps a badge workflow status string onto the 3-step visual progress bar:
  /// `0` = Pending from Recruitment / Rejected, `1` = Docs ready / Submitted / HR,
  /// `2` = Security, `3` = Approved.
  static int stageIndexForStatus(String status) {
    final s = status.toLowerCase();
    if (s.contains('rejected') || s.contains('recruitment')) return 0;
    if (s.contains('approved')) return 3;
    if (s.contains('security')) return 2;
    return 1;
  }

  @override
  State<BadgeTrackerScreen> createState() => _BadgeTrackerScreenState();
}

class _BadgeTrackerScreenState extends State<BadgeTrackerScreen>
    with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  @override
  bool get wantKeepAlive => true;

  static const List<String> _stages = [
    'Pending from Recruitment',
    'Documents ready for collection',
    'Submitted',
    'Pending with HR',
    'Pending with security',
    'Approved',
    'Rejected',
  ];

  static const List<String> _filterTabs = [
    'All',
    'Pending from Recruitment',
    'Documents ready for collection',
    'Submitted',
    'Pending with HR',
    'Pending with security',
    'Approved',
    'Rejected',
  ];

  late final TabController _tabController;
  bool _isLoading = true;
  bool _silentReloadQueued = false;
  String? _loadError;
  List<BadgeModel> _allBadges = [];
  List<ProjectModel> _projects = [];
  List<StoreModel> _stores = [];
  List<PromoterModel> _promoters = [];
  List<PromoterReplacementModel> _replacements = [];
  Map<int, Set<int>> _promoterIdsByProject = {};
  int _selectedProjectId = 0; // 0 = All projects
  String _selectedFilter = 'All';
  String _replacementPhaseFilter = 'ALL'; // ALL, BEFORE_START, DURING_PROJECT
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    ApiService.badgesVersion.addListener(_queueSilentReload);
    ApiService.storesVersion.addListener(_queueSilentReload);
    ApiService.masterDataVersion.addListener(_queueSilentReload);
    ApiService.schedulesVersion.addListener(_queueSilentReload);
    ApiService.replacementsVersion.addListener(_queueSilentReload);
    _loadData();
  }

  @override
  void dispose() {
    ApiService.badgesVersion.removeListener(_queueSilentReload);
    ApiService.storesVersion.removeListener(_queueSilentReload);
    ApiService.masterDataVersion.removeListener(_queueSilentReload);
    ApiService.schedulesVersion.removeListener(_queueSilentReload);
    ApiService.replacementsVersion.removeListener(_queueSilentReload);
    _searchDebounce?.cancel();
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _queueSilentReload() {
    if (!mounted || _silentReloadQueued) return;
    _silentReloadQueued = true;
    Future.microtask(() {
      _silentReloadQueued = false;
      if (mounted) _loadData(silent: true);
    });
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent && _allBadges.isEmpty) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    } else if (_loadError != null) {
      setState(() => _loadError = null);
    }
    try {
      final results = await Future.wait([
        ApiService.getBadges(),
        ApiService.getProjects().catchError((_) => _projects),
        ApiService.getProjectAssignmentStats(),
        ApiService.getReplacements().catchError((_) => _replacements),
        ApiService.getStores().catchError((_) => _stores),
        ApiService.getPromoters().catchError((_) => _promoters),
      ]);
      if (!mounted) return;
      final stats = results[2] as ProjectAssignmentStats;
      setState(() {
        _allBadges = results[0] as List<BadgeModel>;
        _projects = results[1] as List<ProjectModel>;
        _promoterIdsByProject = stats.promoterIdsByProject;
        _replacements = results[3] as List<PromoterReplacementModel>;
        _stores = results[4] as List<StoreModel>;
        _promoters = results[5] as List<PromoterModel>;
        if (_selectedProjectId != 0 && !_projects.any((p) => p.id == _selectedProjectId)) {
          _selectedProjectId = 0;
        }
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (!silent || _allBadges.isEmpty) _loadError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (!silent || _allBadges.isEmpty) {
          _loadError = 'Unable to load store badge passes. Check your connection and retry.';
        }
      });
    }
  }

  void _onSearchChanged(String val) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 140), () {
      if (mounted) setState(() => _searchQuery = val.trim().toLowerCase());
    });
  }

  List<BadgeModel> get _projectScopedBadges => _selectedProjectId == 0
      ? _allBadges
      : _allBadges.where((b) => b.projectId == _selectedProjectId).toList();

  List<BadgeModel> get _filteredBadges {
    return _projectScopedBadges.where((b) {
      if (_selectedFilter != 'All' &&
          b.status.toLowerCase() != _selectedFilter.toLowerCase()) {
        return false;
      }
      if (_searchQuery.isEmpty) return true;
      return b.promoterName.toLowerCase().contains(_searchQuery) ||
          b.storeName.toLowerCase().contains(_searchQuery) ||
          b.projectName.toLowerCase().contains(_searchQuery) ||
          (b.projectCode ?? '').toLowerCase().contains(_searchQuery) ||
          (b.badgeNumber ?? '').toLowerCase().contains(_searchQuery);
    }).toList();
  }

  List<PromoterReplacementModel> get _filteredReplacements {
    return _replacements.where((r) {
      if (_selectedProjectId != 0 && r.projectId != _selectedProjectId) return false;
      if (_replacementPhaseFilter != 'ALL' && r.replacementPhase != _replacementPhaseFilter) {
        return false;
      }
      if (_searchQuery.isEmpty) return true;
      return r.oldPromoterName.toLowerCase().contains(_searchQuery) ||
          r.newPromoterName.toLowerCase().contains(_searchQuery) ||
          r.storeName.toLowerCase().contains(_searchQuery) ||
          r.projectName.toLowerCase().contains(_searchQuery) ||
          (r.projectCode ?? '').toLowerCase().contains(_searchQuery);
    }).toList();
  }

  int get _assignedPromotersCount {
    if (_selectedProjectId != 0) {
      return _promoterIdsByProject[_selectedProjectId]?.length ?? 0;
    }
    final allProms = <int>{};
    for (final set in _promoterIdsByProject.values) {
      allProms.addAll(set);
    }
    return allProms.length;
  }

  Future<void> _openUpdateSheet(BadgeModel badge) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _BadgeUpdateSheet(badge: badge, stages: _stages),
    );
  }

  Future<void> _openCreateBadge() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateBadgePage(
          preselectedProjectId: _selectedProjectId != 0 ? _selectedProjectId : null,
        ),
      ),
    );
  }

  Future<void> _openLogReplacement() async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _LogReplacementSheet(
        projects: _projects,
        stores: _stores,
        promoters: _promoters,
        preselectedProjectId: _selectedProjectId != 0 ? _selectedProjectId : null,
      ),
    );
  }

  Widget _buildProjectFilter(AppTokens t) {
    final nameCounts = <String, int>{};
    for (final p in _projects) {
      final k = p.name.trim().toLowerCase();
      nameCounts[k] = (nameCounts[k] ?? 0) + 1;
    }
    return SearchableSelectField<int>.compact(
      label: 'Project',
      value: _projects.any((p) => p.id == _selectedProjectId) ? _selectedProjectId : 0,
      prefixIcon: Icon(Icons.campaign_outlined, size: 17, color: t.textMuted),
      options: [
        const SearchableOption<int>(value: 0, label: 'All projects'),
        ..._projects.map((p) {
          final isDup = (nameCounts[p.name.trim().toLowerCase()] ?? 0) > 1;
          final assigned = _promoterIdsByProject[p.id]?.length ?? 0;
          final parts = <String>[
            if (p.projectCode?.isNotEmpty == true) p.projectCode!
            else if (isDup) '#${p.id}',
            if (p.clientName.isNotEmpty) p.clientName,
            '$assigned promoter${assigned == 1 ? '' : 's'}',
          ];
          return SearchableOption<int>(
            value: p.id,
            label: p.name,
            subtitle: parts.join(' · '),
          );
        }),
      ],
      onChanged: (val) {
        if (val != null) setState(() => _selectedProjectId = val);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final t = context.tokens;
    final scoped = _projectScopedBadges;
    final recruitmentCount =
        scoped.where((b) => b.status.toLowerCase().contains('recruitment')).length;
    final hrCount = scoped.where((b) => b.status.toLowerCase().contains('hr')).length;
    final securityCount = scoped.where((b) => b.status.toLowerCase().contains('security')).length;
    final approvedCount = scoped.where((b) => b.status.toLowerCase().contains('approved')).length;
    final assignedPromoters = _assignedPromotersCount;
    final isReplacementsTab = _tabController.index == 1;

    return AppScreenScaffold(
      title: 'Badges',
      subtitle: 'Gate passes, recruitment docs, and replacements',
      leading: widget.isEmbedded ? null : const BackButton(),
      bottomClearance: widget.isEmbedded,
      onRefresh: _loadData,
      actions: [
        IconButton(
          icon: Icon(
            isReplacementsTab ? Icons.swap_horiz_rounded : Icons.add_rounded,
            size: 24,
            color: t.textPrimary,
          ),
          tooltip: isReplacementsTab ? 'Log replacement' : 'New badge application',
          onPressed: isReplacementsTab ? _openLogReplacement : _openCreateBadge,
        ),
        const OperatorHeaderButton(),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: t.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    tabs: [
                      Tab(text: 'Passes (${scoped.length})'),
                      Tab(text: 'Replacements (${_filteredReplacements.length})'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _buildProjectFilter(t),
              ],
            ),
          ),
        ),
        if (!isReplacementsTab) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard.flat(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusBadge(
                      label: '$assignedPromoters assigned promoters',
                      icon: Icons.people_outline_rounded,
                      variant: StatusVariant.info,
                    ),
                    StatusBadge(
                      label: '$recruitmentCount pending from Recruitment',
                      icon: Icons.hourglass_bottom_rounded,
                      variant: recruitmentCount > 0 ? StatusVariant.warning : StatusVariant.success,
                      showDot: recruitmentCount > 0,
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: KpiStrip(
                items: [
                  KpiStripItem(
                    label: 'Recruitment',
                    value: '$recruitmentCount',
                    icon: Icons.person_search_rounded,
                    valueColor: recruitmentCount > 0 ? t.warning : t.textPrimary,
                    isSelected: _selectedFilter == 'Pending from Recruitment',
                    onTap: () => setState(() => _selectedFilter =
                        _selectedFilter == 'Pending from Recruitment'
                            ? 'All'
                            : 'Pending from Recruitment'),
                  ),
                  KpiStripItem(
                    label: 'HR review',
                    value: '$hrCount',
                    icon: Icons.business_rounded,
                    valueColor: hrCount > 0 ? t.warning : t.textPrimary,
                    isSelected: _selectedFilter == 'Pending with HR',
                    onTap: () => setState(() => _selectedFilter =
                        _selectedFilter == 'Pending with HR' ? 'All' : 'Pending with HR'),
                  ),
                  KpiStripItem(
                    label: 'Security check',
                    value: '$securityCount',
                    icon: Icons.shield_rounded,
                    valueColor: securityCount > 0 ? t.accent : t.textPrimary,
                    isSelected: _selectedFilter == 'Pending with security',
                    onTap: () => setState(() => _selectedFilter =
                        _selectedFilter == 'Pending with security'
                            ? 'All'
                            : 'Pending with security'),
                  ),
                  KpiStripItem(
                    label: 'Approved',
                    value: '$approvedCount',
                    icon: Icons.verified_rounded,
                    valueColor: approvedCount > 0 ? t.success : t.textPrimary,
                    isSelected: _selectedFilter == 'Approved',
                    onTap: () => setState(() => _selectedFilter =
                        _selectedFilter == 'Approved' ? 'All' : 'Approved'),
                  ),
                ],
              ),
            ),
          ),
        ] else ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppButton(
                    label: 'Log promoter replacement',
                    icon: Icons.swap_horiz_rounded,
                    onPressed: _openLogReplacement,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      FilterPill(
                        label: 'All',
                        isSelected: _replacementPhaseFilter == 'ALL',
                        onTap: () => setState(() => _replacementPhaseFilter = 'ALL'),
                      ),
                      FilterPill(
                        label: 'Before start',
                        isSelected: _replacementPhaseFilter == 'BEFORE_START',
                        onTap: () => setState(() => _replacementPhaseFilter = 'BEFORE_START'),
                      ),
                      FilterPill(
                        label: 'During project',
                        isSelected: _replacementPhaseFilter == 'DURING_PROJECT',
                        onTap: () => setState(() => _replacementPhaseFilter = 'DURING_PROJECT'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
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
                  hintText: isReplacementsTab
                      ? 'Search replaced staff, store, or project...'
                      : 'Search promoter, store, project code, or pass #...',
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
        if (!isReplacementsTab) ...[
          SliverToBoxAdapter(
            child: SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _filterTabs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, i) {
                  final tab = _filterTabs[i];
                  return FilterPill(
                    label: StatusBadge.formatStatusLabel(tab),
                    isSelected: _selectedFilter == tab,
                    onTap: () => setState(() => _selectedFilter = tab),
                  );
                },
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
        ],
        if (_isLoading)
          const SliverToBoxAdapter(child: AppSkeletonList(count: 3))
        else if (_loadError != null)
          SliverToBoxAdapter(
            child: EmptyState.error(message: _loadError!, onRetry: _loadData),
          )
        else if (!isReplacementsTab)
          ..._buildPassesSlivers(t)
        else
          ..._buildReplacementsSlivers(t),
      ],
    );
  }

  List<Widget> _buildPassesSlivers(AppTokens t) {
    final filtered = _filteredBadges;
    if (filtered.isEmpty) {
      final hasFilter =
          _searchQuery.isNotEmpty || _selectedFilter != 'All' || _selectedProjectId != 0;
      return [
        SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.badge_outlined,
            title: 'No badge passes found',
            description: hasFilter
                ? 'Clear filters to view all applications.'
                : 'Submit a store gate pass application to start tracking.',
            actionLabel: hasFilter ? 'Clear filters' : 'New pass',
            onAction: () {
              if (hasFilter) {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                  _selectedFilter = 'All';
                  _selectedProjectId = 0;
                });
              } else {
                _openCreateBadge();
              }
            },
          ),
        ),
      ];
    }
    return [
      SliverList.separated(
        itemCount: filtered.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (ctx, index) => _buildBadgeCard(filtered[index], t),
      ),
    ];
  }

  List<Widget> _buildReplacementsSlivers(AppTokens t) {
    final list = _filteredReplacements;
    if (list.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.swap_horiz_rounded,
            title: 'No promoter replacements logged',
            description: 'Track swaps before campaign launch or during active shifts.',
            actionLabel: 'Log replacement',
            onAction: _openLogReplacement,
          ),
        ),
      ];
    }
    return [
      SliverList.separated(
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (ctx, index) => _buildReplacementCard(list[index], t),
      ),
    ];
  }

  Widget _buildReplacementCard(PromoterReplacementModel r, AppTokens t) {
    final isBefore = r.replacementPhase == 'BEFORE_START';
    final dateDt = DateTime.tryParse(r.effectiveDate);
    final dateLabel = dateDt != null ? DateFormat('d MMM yyyy').format(dateDt) : r.effectiveDate;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBox(
                icon: Icons.swap_horiz_rounded,
                color: isBefore ? t.accent : t.warning,
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r.oldPromoterName} → ${r.newPromoterName}',
                      style: AppText.bodyBold.copyWith(color: t.textPrimary),
                      softWrap: true,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${r.projectCode?.isNotEmpty == true ? "${r.projectCode} · " : ""}${r.projectName}',
                      style: AppText.caption.copyWith(color: t.accent),
                      softWrap: true,
                    ),
                    const SizedBox(height: 6),
                    StatusBadge.fromStatus(r.replacementPhase),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${r.storeName}${r.emirate.isNotEmpty ? " · ${r.emirate}" : ""} · Effective $dateLabel',
            style: AppText.bodySmall.copyWith(color: t.textSecondary),
            softWrap: true,
          ),
          if (r.reason?.trim().isNotEmpty ?? false) ...[
            const SizedBox(height: 6),
            Text(r.reason!.trim(), style: AppText.caption.copyWith(color: t.textPrimary)),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (r.shiftsUpdatedCount > 0)
                StatusBadge(
                  label: '${r.shiftsUpdatedCount} shift${r.shiftsUpdatedCount == 1 ? '' : 's'} swapped',
                  variant: StatusVariant.success,
                ),
              if (r.badgeId != null)
                const StatusBadge(
                  label: 'Badge requested',
                  variant: StatusVariant.info,
                ),
              StatusBadge(label: 'By ${r.replacedByName}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBadgeCard(BadgeModel badge, AppTokens t) {
    final stage = BadgeTrackerScreen.stageIndexForStatus(badge.status);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InitialsAvatar(
                name: badge.storeName.toLowerCase().contains('lulu')
                    ? 'Lulu'
                    : (badge.retailer.isNotEmpty ? badge.retailer : badge.promoterName),
                brandKey: badge.storeName,
                size: 42,
                useBrandColor: badge.retailer.isNotEmpty || badge.storeName.isNotEmpty,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      badge.promoterName,
                      style: AppText.title.copyWith(color: t.textPrimary),
                      softWrap: true,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${badge.projectCode?.isNotEmpty == true ? "${badge.projectCode} · " : ""}${badge.projectName}',
                      style: AppText.caption.copyWith(color: t.accent),
                      softWrap: true,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge.fromStatus(badge.status),
                        if (badge.badgeNumber != null && badge.badgeNumber!.isNotEmpty)
                          Text(
                            '#${badge.badgeNumber}',
                            style: AppText.mono.copyWith(
                              fontSize: 12,
                              color: t.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${badge.storeName} · ${badge.emirate}',
            style: AppText.bodySmall.copyWith(
              color: t.textPrimary,
              fontWeight: FontWeight.w500,
            ),
            softWrap: true,
          ),
          const SizedBox(height: 2),
          Text(
            'Submitted by ${badge.submittedBy}',
            style: AppText.caption.copyWith(color: t.textMuted),
            softWrap: true,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (int step = 1; step <= 3; step++) ...[
                if (step > 1) const SizedBox(width: 6),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    child: SizedBox(
                      height: 6,
                      child: Stack(
                        children: [
                          Positioned.fill(child: ColoredBox(color: t.surfaceSubtle)),
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(end: stage >= step ? 1.0 : 0.0),
                            duration: AppMotion.duration(context, const Duration(milliseconds: 180)),
                            curve: AppMotion.easeOutStrong,
                            builder: (context, val, _) => FractionallySizedBox(
                              widthFactor: val,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: step == 1
                                      ? t.warning
                                      : (step == 2 ? t.accent : t.success),
                                  borderRadius: BorderRadius.circular(AppRadius.full),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'HR review',
                  textAlign: TextAlign.start,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    fontSize: 11.5,
                    color: stage >= 1 ? t.textPrimary : t.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Security',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    fontSize: 11.5,
                    color: stage >= 2 ? t.textPrimary : t.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Gate pass',
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    fontSize: 11.5,
                    color: stage >= 3 ? t.textPrimary : t.textMuted,
                  ),
                ),
              ),
            ],
          ),
          if (badge.notes != null && badge.notes!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.surfaceSubtle,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                badge.notes!,
                style: AppText.caption.copyWith(color: t.textSecondary),
                softWrap: true,
              ),
            ),
          ],
          const SizedBox(height: 12),
          AppButton.secondary(
            label: 'Update stage',
            icon: Icons.edit_rounded,
            height: 44,
            onPressed: () => _openUpdateSheet(badge),
          ),
        ],
      ),
    );
  }
}

class _LogReplacementSheet extends StatefulWidget {
  final List<ProjectModel> projects;
  final List<StoreModel> stores;
  final List<PromoterModel> promoters;
  final int? preselectedProjectId;

  const _LogReplacementSheet({
    required this.projects,
    required this.stores,
    required this.promoters,
    this.preselectedProjectId,
  });

  @override
  State<_LogReplacementSheet> createState() => _LogReplacementSheetState();
}

class _LogReplacementSheetState extends State<_LogReplacementSheet> {
  ProjectModel? _project;
  StoreModel? _store;
  String _oldName = '';
  String _newName = '';
  String _phase = 'DURING_PROJECT';
  DateTime _effectiveDate = DateTime.now();
  bool _swapFutureShifts = true;
  bool _createBadgePass = true;
  bool _isSaving = false;
  String? _error;
  final _reasonController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.preselectedProjectId != null) {
      _project = widget.projects.where((p) => p.id == widget.preselectedProjectId).firstOrNull;
    }
    _project ??= widget.projects.isNotEmpty ? widget.projects.first : null;
    _store = widget.stores.isNotEmpty ? widget.stores.first : null;
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_project == null || _store == null || _oldName.trim().isEmpty || _newName.trim().isEmpty) {
      setState(() => _error = 'Select project, store, previous promoter, and replacement promoter.');
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final oldMatch = widget.promoters
        .where((p) => p.name.trim().toLowerCase() == _oldName.trim().toLowerCase())
        .firstOrNull;
    final newMatch = widget.promoters
        .where((p) => p.name.trim().toLowerCase() == _newName.trim().toLowerCase())
        .firstOrNull;

    final rec = await ApiService.createReplacement(
      projectId: _project!.id,
      storeId: _store!.id,
      oldPromoterId: oldMatch?.id,
      oldPromoterName: _oldName.trim(),
      newPromoterId: newMatch?.id,
      newPromoterName: _newName.trim(),
      replacementPhase: _phase,
      effectiveDate: DateFormat('yyyy-MM-dd').format(_effectiveDate),
      reason: _reasonController.text.trim(),
      swapFutureShifts: _swapFutureShifts,
      createBadgePass: _createBadgePass,
      replacedByUserId: ApiService.currentUser?.id,
      replacedByName: ApiService.currentUser?.name,
    );
    if (!mounted) return;
    if (rec != null) {
      AppHaptics.confirm();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Replacement logged: ${rec.oldPromoterName} → ${rec.newPromoterName}'
            '${rec.shiftsUpdatedCount > 0 ? " (${rec.shiftsUpdatedCount} shifts updated)" : ""}.',
          ),
        ),
      );
      Navigator.pop(context, true);
    } else {
      setState(() {
        _isSaving = false;
        _error = 'Could not save replacement. Check connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final promoterOptions = widget.promoters
        .map((p) => SearchableOption<String>(value: p.name, label: p.name, subtitle: p.phone))
        .toList();

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.90),
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: t.borderStrong,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
              ),
              Text('Log promoter replacement', style: AppText.titleLarge.copyWith(color: t.textPrimary)),
              const SizedBox(height: 12),
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: t.dangerSoft,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(_error!, style: AppText.caption.copyWith(color: t.danger)),
                ),
                const SizedBox(height: 10),
              ],
              SearchableSelectField<ProjectModel>(
                label: 'Project',
                value: _project,
                options: widget.projects
                    .map((p) => SearchableOption<ProjectModel>(
                          value: p,
                          label: p.name,
                          subtitle: '${p.displayCode}${p.clientName.isNotEmpty ? " · ${p.clientName}" : ""}',
                        ))
                    .toList(),
                onChanged: (p) => setState(() => _project = p),
              ),
              const SizedBox(height: 12),
              SearchableSelectField<StoreModel>(
                label: 'Store',
                value: _store,
                options: widget.stores
                    .map((s) => SearchableOption<StoreModel>(
                          value: s,
                          label: s.storeName,
                          subtitle: '${s.retailer} · ${s.emirate}',
                        ))
                    .toList(),
                onChanged: (s) => setState(() => _store = s),
              ),
              const SizedBox(height: 12),
              SearchableSelectField<String>(
                label: 'Previous promoter',
                value: _oldName.isEmpty ? null : _oldName,
                allowCustomValue: true,
                options: promoterOptions,
                onChanged: (v) => setState(() => _oldName = v ?? ''),
                onCustomValueSubmitted: (v) => setState(() => _oldName = v),
              ),
              const SizedBox(height: 12),
              SearchableSelectField<String>(
                label: 'Replacement promoter',
                value: _newName.isEmpty ? null : _newName,
                allowCustomValue: true,
                options: promoterOptions,
                onChanged: (v) => setState(() => _newName = v ?? ''),
                onCustomValueSubmitted: (v) => setState(() => _newName = v),
              ),
              const SizedBox(height: 12),
              Text('When replaced', style: AppText.label.copyWith(color: t.textSecondary)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilterPill(
                    label: 'Before start',
                    isSelected: _phase == 'BEFORE_START',
                    onTap: () => setState(() => _phase = 'BEFORE_START'),
                  ),
                  FilterPill(
                    label: 'During project',
                    isSelected: _phase == 'DURING_PROJECT',
                    onTap: () => setState(() => _phase = 'DURING_PROJECT'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AppDateField(
                label: 'Effective date',
                value: _effectiveDate,
                onChanged: (d) => setState(() => _effectiveDate = d),
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _reasonController,
                label: 'Reason / remarks (optional)',
                hint: 'e.g. Medical leave, client request, no-show',
                maxLines: 2,
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text('Swap future scheduled shifts', style: AppText.bodySmall.copyWith(color: t.textPrimary)),
                subtitle: Text('Updates shifts from effective date onward when both exist in roster.', style: AppText.caption.copyWith(color: t.textMuted)),
                value: _swapFutureShifts,
                onChanged: (v) => setState(() => _swapFutureShifts = v),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text('Request badge pass', style: AppText.bodySmall.copyWith(color: t.textPrimary)),
                subtitle: Text('Creates a pass in Pending from Recruitment.', style: AppText.caption.copyWith(color: t.textMuted)),
                value: _createBadgePass,
                onChanged: (v) => setState(() => _createBadgePass = v),
              ),
              const SizedBox(height: 12),
              AppButton(
                label: _isSaving ? 'Saving...' : 'Save replacement',
                loading: _isSaving,
                onPressed: _isSaving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeUpdateSheet extends StatefulWidget {
  final BadgeModel badge;
  final List<String> stages;

  const _BadgeUpdateSheet({required this.badge, required this.stages});

  @override
  State<_BadgeUpdateSheet> createState() => _BadgeUpdateSheetState();
}

class _BadgeUpdateSheetState extends State<_BadgeUpdateSheet> {
  late String _selectedStatus;
  late final TextEditingController _badgeNoController;
  late final TextEditingController _notesController;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.stages.contains(widget.badge.status)
        ? widget.badge.status
        : widget.stages.first;
    _badgeNoController = TextEditingController(text: widget.badge.badgeNumber ?? '');
    _notesController = TextEditingController(text: widget.badge.notes ?? '');
  }

  @override
  void dispose() {
    _badgeNoController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _errorText = null;
    });
    final cleanBadgeNo = _badgeNoController.text.trim();
    final cleanNotes = _notesController.text.trim();
    bool ok = false;
    String? errMsg;
    try {
      ok = await ApiService.updateBadgeStatus(
        widget.badge.id,
        _selectedStatus,
        badgeNumber: cleanBadgeNo.isEmpty ? null : cleanBadgeNo,
        notes: cleanNotes.isEmpty ? null : cleanNotes,
        clearBadgeNumber: cleanBadgeNo.isEmpty,
        clearNotes: cleanNotes.isEmpty,
      );
    } on ApiException catch (e) {
      errMsg = e.message;
    } catch (_) {
      errMsg = 'Could not update pass status. Check connection and try again.';
    }
    if (!mounted) return;
    if (ok) {
      final statusLabel = StatusBadge.formatStatusLabel(_selectedStatus);
      unawaited(NotificationService.show(
        title: 'Badge pass updated',
        body: '${widget.badge.promoterName} is now $statusLabel.',
      ));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.badge.promoterName} updated to $statusLabel.'),
        ),
      );
      Navigator.pop(context, true);
    } else {
      setState(() {
        _isSaving = false;
        _errorText = errMsg ?? 'Could not update pass status. Check connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: t.borderStrong,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
            ),
            Text('Update pass stage', style: AppText.titleLarge.copyWith(color: t.textPrimary)),
            const SizedBox(height: 2),
            Text(
              '${widget.badge.promoterName} · ${widget.badge.storeName}',
              style: AppText.caption.copyWith(color: t.textMuted),
              softWrap: true,
            ),
            const SizedBox(height: 14),
            if (_errorText != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: t.dangerSoft,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(_errorText!, style: AppText.caption.copyWith(color: t.danger)),
              ),
              const SizedBox(height: 12),
            ],
            RadioGroup<String>(
              groupValue: _selectedStatus,
              onChanged: (val) {
                if (!_isSaving && val != null) {
                  AppHaptics.tick();
                  setState(() => _selectedStatus = val);
                }
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final stage in widget.stages)
                    RadioListTile<String>(
                      value: stage,
                      enabled: !_isSaving,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: t.accent,
                      title: Text(
                        StatusBadge.formatStatusLabel(stage),
                        style: AppText.body.copyWith(color: t.textPrimary),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            AppTextField(
              controller: _badgeNoController,
              label: 'Pass number (optional)',
              hint: 'e.g. LULU-DXB-9842',
              isMono: true,
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _notesController,
              label: 'Notes (optional)',
              hint: 'Clearance reference or remarks',
              maxLines: 2,
            ),
            const SizedBox(height: 18),
            AppButton(
              label: _isSaving ? 'Saving...' : 'Save update',
              loading: _isSaving,
              onPressed: _isSaving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
