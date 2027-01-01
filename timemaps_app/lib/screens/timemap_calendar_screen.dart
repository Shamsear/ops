import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import '../widgets/widgets.dart';
import 'create_project_page.dart';
import 'create_schedule_page.dart';

enum _CalendarGranularity { day, week, month }

class ProjectFocusRequest {
  final int projectId;
  final bool openDetails;
  final int seq;

  const ProjectFocusRequest({
    required this.projectId,
    this.openDetails = false,
    required this.seq,
  });
}

class TimeMapCalendarScreen extends StatefulWidget {
  final bool isEmbedded;
  final ValueNotifier<ProjectFocusRequest?>? focusProjectRequest;

  const TimeMapCalendarScreen({
    super.key,
    this.isEmbedded = false,
    this.focusProjectRequest,
  });

  @override
  State<TimeMapCalendarScreen> createState() => _TimeMapCalendarScreenState();
}

class _TimeMapCalendarScreenState extends State<TimeMapCalendarScreen>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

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

  late TabController _tabController;
  bool _isLoading = true;
  bool _isExporting = false;
  String? _loadError;
  String? _matrixError;
  List<LiveStoreHub> _schedules = [];

  List<StoreModel> _matrixStores = [];
  final Map<int, StoreModel> _allStoresById = {};
  List<dynamic> _matrixShifts = [];
  List<String> _matrixDates = [];
  final Map<String, List<dynamic>> _shiftLookup = {};
  int _totalStoresCount = 0;

  String _selectedEmirate = 'All';
  String _selectedChain = 'All';
  int _selectedProjectId = 0; // 0 = All projects
  _CalendarGranularity _granularity = _CalendarGranularity.day;
  bool _showNamesInMatrix = false;
  int? _pendingOpenDetailsProjectId;
  List<String> _chains = ['All'];
  Map<String, int> _matrixCampaignCounts = {};
  List<_ProjectOption> _projectOptions = [];
  List<ProjectModel> _allProjects = [];
  int _matrixRequestSeq = 0;
  bool _chainsStale = false;
  bool _silentReloadQueued = false;
  final TextEditingController _projectNumberController = TextEditingController();
  String _projectNumberQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    ApiService.schedulesVersion.addListener(_onSchedulesChanged);
    ApiService.storesVersion.addListener(_onStoresChanged);
    ApiService.masterDataVersion.addListener(_onMasterDataChanged);
    widget.focusProjectRequest?.addListener(_onFocusProjectRequested);
    _loadAllData();
    if (widget.focusProjectRequest?.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onFocusProjectRequested();
      });
    }
  }

  @override
  void dispose() {
    _pendingOpenDetailsProjectId = null;
    widget.focusProjectRequest?.removeListener(_onFocusProjectRequested);
    ApiService.schedulesVersion.removeListener(_onSchedulesChanged);
    ApiService.storesVersion.removeListener(_onStoresChanged);
    ApiService.masterDataVersion.removeListener(_onMasterDataChanged);
    _projectNumberController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _onFocusProjectRequested() {
    final req = widget.focusProjectRequest?.value;
    if (req == null || !mounted) return;
    setState(() {
      _selectedProjectId = req.projectId;
      _tabController.index = 1; // Switch straight to Matrix view
    });
    if (!req.openDetails) return;
    if (_isLoading) {
      _pendingOpenDetailsProjectId = req.projectId;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showProjectDetailsSheet(req.projectId);
      });
    }
  }

  void _queueSilentReload() {
    if (!mounted || _silentReloadQueued) return;
    _silentReloadQueued = true;
    Future.microtask(() {
      _silentReloadQueued = false;
      if (mounted) _loadAllData(silent: true);
    });
  }

  void _onSchedulesChanged() => _queueSilentReload();

  void _onStoresChanged() {
    _chainsStale = true;
    _queueSilentReload();
  }

  void _onMasterDataChanged() => _queueSilentReload();

  Future<void> _loadAllData({bool silent = false}) async {
    final showSkeleton = !silent && _schedules.isEmpty && _matrixStores.isEmpty;
    if (showSkeleton) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    } else if (_loadError != null) {
      setState(() => _loadError = null);
    }
    try {
      await Future.wait([
        _loadTimelineData(),
        _loadMatrixData(),
      ]);
      if (mounted) {
        setState(() => _isLoading = false);
        final pendingId = _pendingOpenDetailsProjectId;
        if (pendingId != null) {
          _pendingOpenDetailsProjectId = null;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _showProjectDetailsSheet(pendingId);
          });
        }
      }
    } on ApiException catch (e) {
      _pendingOpenDetailsProjectId = null;
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (!silent || (_schedules.isEmpty && _matrixStores.isEmpty)) {
            _loadError = e.message;
          }
        });
      }
    } catch (_) {
      _pendingOpenDetailsProjectId = null;
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (!silent || (_schedules.isEmpty && _matrixStores.isEmpty)) {
            _loadError = 'Unable to load schedule data. Check your connection and retry.';
          }
        });
      }
    }
  }

  Future<void> _loadTimelineData() async {
    final res = await ApiService.getLiveDashboard();
    _schedules = (res['live_stores'] as List<LiveStoreHub>?) ?? [];
  }

  Future<void> _loadMatrixData() async {
    final reqSeq = ++_matrixRequestSeq;
    final isUnfiltered = _selectedEmirate == 'All' && _selectedChain == 'All';
    final needsExtraStores =
        !isUnfiltered && (_chainsStale || _chains.length <= 1 || _totalStoresCount == 0);
    final refreshStoresCache = _chainsStale;
    _chainsStale = false;

    final matrixFuture = ApiService.getMatrix(
      emirate: _selectedEmirate == 'All' ? null : _selectedEmirate,
      chain: _selectedChain == 'All' ? null : _selectedChain,
    );
    final projectsFuture = ApiService.getProjects().catchError((_) => _allProjects);
    final storesFuture = needsExtraStores
        ? ApiService.getStores(forceRefresh: refreshStoresCache)
        : null;

    final data = await matrixFuture;
    final fetchedProjects = await projectsFuture;
    final extraStores = storesFuture != null ? await storesFuture : null;
    if (reqSeq != _matrixRequestSeq) return;
    _allProjects = fetchedProjects;

    final rawStores = (data['stores'] as List<dynamic>?) ?? [];
    final rawShifts = (data['shifts'] as List<dynamic>?) ?? [];
    final counts = (data['campaign_counts'] as Map<dynamic, dynamic>?) ?? {};

    final parsedStores = rawStores
        .map((s) => StoreModel.fromJson(s as Map<String, dynamic>))
        .toList();

    if (isUnfiltered) {
      _totalStoresCount = parsedStores.length;
      _allStoresById
        ..clear()
        ..addEntries(parsedStores.map((s) => MapEntry(s.id, s)));
      final chainSet = <String>{};
      for (final s in parsedStores) {
        if (s.chain != null && s.chain!.trim().isNotEmpty) chainSet.add(s.chain!.trim());
        if (s.retailer.trim().isNotEmpty) chainSet.add(s.retailer.trim());
      }
      final sortedChains = chainSet.toList()..sort();
      _chains = ['All', ...sortedChains.where((c) => c != 'All')];
    } else if (extraStores != null) {
      _totalStoresCount = extraStores.length;
      _allStoresById
        ..clear()
        ..addEntries(extraStores.map((s) => MapEntry(s.id, s)));
      final chainSet = <String>{};
      for (final s in extraStores) {
        if (s.chain != null && s.chain!.trim().isNotEmpty) chainSet.add(s.chain!.trim());
        if (s.retailer.trim().isNotEmpty) chainSet.add(s.retailer.trim());
      }
      final sortedChains = chainSet.toList()..sort();
      _chains = ['All', ...sortedChains.where((c) => c != 'All')];
    } else {
      for (final s in parsedStores) {
        _allStoresById[s.id] = s;
      }
    }

    _matrixCampaignCounts = counts.map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
    _matrixStores = parsedStores;
    _matrixShifts = rawShifts;

    final dateSet = <String>{};
    final projectsMap = <int, _ProjectOption>{
      for (final p in _allProjects)
        p.id: _ProjectOption(
          id: p.id,
          projectCode: p.projectCode,
          name: p.name,
          clientName: p.clientName,
          status: p.status,
          shiftCount: 0,
        ),
    };
    _shiftLookup.clear();

    for (final s in _matrixShifts) {
      final pId = (s['project_id'] as num?)?.toInt() ?? 0;
      if (pId > 0) {
        final projObj = s['projects'] is Map ? s['projects'] as Map : null;
        final existing = projectsMap[pId];
        if (existing == null) {
          final code = projObj?['project_code']?.toString().trim();
          projectsMap[pId] = _ProjectOption(
            id: pId,
            projectCode: (code != null && code.isNotEmpty) ? code : null,
            name: projObj?['name']?.toString().trim().isNotEmpty == true
                ? projObj!['name'].toString().trim()
                : 'Campaign #$pId',
            clientName: projObj?['client_name']?.toString().trim() ?? '',
            status: projObj?['status']?.toString().trim() ?? 'ACTIVE',
            shiftCount: 1,
          );
        } else {
          existing.shiftCount++;
        }
      }

      final raw = s['shift_date'];
      if (raw == null) continue;
      final parsed = DateTime.tryParse(raw.toString());
      if (parsed == null) continue;
      final dStr = parsed.toIso8601String().split('T')[0];
      dateSet.add(dStr);
      final key = '${s['store_id']}_$dStr';
      _shiftLookup.putIfAbsent(key, () => []).add(s);
    }
    _matrixDates = dateSet.toList()..sort();
    _projectOptions = projectsMap.values.toList()
      ..sort((a, b) => b.shiftCount.compareTo(a.shiftCount));
    if (_selectedProjectId != 0 && !projectsMap.containsKey(_selectedProjectId)) {
      _selectedProjectId = 0;
    }
  }

  Future<void> _reloadMatrixOnly() async {
    setState(() {
      _isLoading = true;
      _matrixError = null;
    });
    try {
      await _loadMatrixData();
      if (mounted) {
        setState(() => _isLoading = false);
        final pendingId = _pendingOpenDetailsProjectId;
        if (pendingId != null) {
          _pendingOpenDetailsProjectId = null;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _showProjectDetailsSheet(pendingId);
          });
        }
      }
    } on ApiException catch (e) {
      _pendingOpenDetailsProjectId = null;
      if (mounted) {
        setState(() {
          _isLoading = false;
          _matrixError = e.message;
        });
      }
    } catch (_) {
      _pendingOpenDetailsProjectId = null;
      if (mounted) {
        setState(() {
          _isLoading = false;
          _matrixError = 'Unable to filter matrix data. Please retry.';
        });
      }
    }
  }

  Future<void> _exportCsv() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final data = await ApiService.getMatrix();
      final rawStores = (data['stores'] as List<dynamic>?) ?? [];
      final rawShifts = (data['shifts'] as List<dynamic>?) ?? [];
      final stores = rawStores
          .map((s) => StoreModel.fromJson(s as Map<String, dynamic>))
          .toList();
      final csv = ApiService.buildScheduleCsv(stores, rawShifts);
      await Clipboard.setData(ClipboardData(text: csv));

      final dates = rawShifts
          .map((s) => s['shift_date']?.toString().split('T').first ?? '')
          .where((d) => d.isNotEmpty)
          .toList()
        ..sort();
      final dateRange = dates.isEmpty
          ? 'No dated shifts'
          : (dates.first == dates.last ? dates.first : '${dates.first} to ${dates.last}');
      final previewLines = csv.split('\n').where((l) => l.isNotEmpty).take(8).join('\n');

      if (!mounted) return;
      setState(() => _isExporting = false);

      await showDialog<void>(
        context: context,
        builder: (ctx) {
          final t = ctx.tokens;
          return AlertDialog(
            title: const Text('Roster CSV copied'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${rawShifts.length} shifts across ${stores.length} stores ($dateRange). Paste into Excel, Google Sheets, or email.',
                    style: AppText.bodySmall.copyWith(color: t.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: t.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: SelectableText(
                      previewLines,
                      style: AppText.mono.copyWith(fontSize: 11.5, color: t.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: csv));
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('CSV copied to clipboard again.')),
                    );
                  }
                },
                child: const Text('Copy CSV'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Done'),
              ),
            ],
          );
        },
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _isExporting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: context.tokens.danger,
            content: Text(e.message),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isExporting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: context.tokens.danger,
            content: const Text('Failed to generate roster CSV. Please try again.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final t = context.tokens;

    return AppScreenScaffold(
      title: 'Schedule',
      subtitle: 'Timeline, shift matrix, and export',
      leading: widget.isEmbedded ? null : const BackButton(),
      bottomClearance: widget.isEmbedded,
      onRefresh: _loadAllData,
      actions: [
        if (!widget.isEmbedded)
          IconButton(
            icon: Icon(Icons.add_rounded, size: 24, color: t.textPrimary),
            tooltip: 'Create or dispatch',
            onPressed: () async {
              await showQuickCreateSheet(context);
            },
          ),
        const OperatorHeaderButton(),
      ],
      slivers: [
        // Modern pill segmented tab control
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: t.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: const [
                  Tab(text: 'Timeline'),
                  Tab(text: 'Matrix'),
                  Tab(text: 'Roster'),
                  Tab(text: 'Export'),
                ],
              ),
            ),
          ),
        ),
        if (_isLoading)
          const SliverToBoxAdapter(child: AppSkeletonList(count: 4))
        else if (_loadError != null)
          SliverToBoxAdapter(
            child: EmptyState.error(message: _loadError!, onRetry: _loadAllData),
          )
        else if (_tabController.index == 0)
          ..._buildTimelineSlivers(t)
        else if (_tabController.index == 1)
          SliverToBoxAdapter(
            child: _matrixError != null
                ? EmptyState.error(message: _matrixError!, onRetry: _reloadMatrixOnly)
                : _buildMatrixView(t),
          )
        else if (_tabController.index == 2)
          SliverToBoxAdapter(child: _buildProjectRosterTab(t))
        else
          SliverToBoxAdapter(child: _buildExcelExportView(t)),
      ],
    );
  }

  Widget _buildProjectFilterField(AppTokens t) {
    final nameCounts = <String, int>{};
    for (final p in _projectOptions) {
      final key = p.name.trim().toLowerCase();
      nameCounts[key] = (nameCounts[key] ?? 0) + 1;
    }
    return SearchableSelectField<int>.compact(
      label: 'Project',
      value: _projectOptions.any((p) => p.id == _selectedProjectId) ? _selectedProjectId : 0,
      prefixIcon: Icon(Icons.campaign_outlined, size: 17, color: t.textMuted),
      options: [
        const SearchableOption<int>(value: 0, label: 'All projects'),
        ..._projectOptions.map((p) {
          final isDup = (nameCounts[p.name.trim().toLowerCase()] ?? 0) > 1;
          final parts = <String>[
            if (p.projectCode?.isNotEmpty == true) p.projectCode!
            else if (isDup) '#${p.id}',
            if (p.clientName.isNotEmpty) p.clientName,
            '${p.shiftCount} shift${p.shiftCount == 1 ? '' : 's'}',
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

  List<Widget> _buildTimelineSlivers(AppTokens t) {
    if (_schedules.isEmpty) {
      return [
        if (_projectOptions.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildProjectFilterField(t),
            ),
          ),
        const SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.calendar_month_outlined,
            title: 'No shifts scheduled today',
            description: 'Use the + button to batch-schedule shifts for a store.',
          ),
        ),
      ];
    }

    final visibleStores = <LiveStoreHub>[];
    final activeCampaigns = <String>{};
    for (final s in _schedules) {
      final matchingProjects = _selectedProjectId == 0
          ? s.projects
          : s.projects.where((p) => p.projectId == _selectedProjectId).toList();
      if (matchingProjects.isEmpty) continue;
      for (final p in matchingProjects) {
        activeCampaigns.add('${p.projectId}:${p.projectName}');
      }
      visibleStores.add(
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

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildProjectFilterField(t),
        ),
      ),
      if (visibleStores.isEmpty)
        SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.event_busy_outlined,
            title: 'No shifts for this project today',
            description: 'Switch to Matrix to view all scheduled dates or clear the filter.',
            actionLabel: 'Show all projects',
            onAction: () => setState(() => _selectedProjectId = 0),
          ),
        )
      else ...[
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SectionHeader(
            title: 'Today\'s roster',
            subtitle:
                '${activeCampaigns.length} campaign${activeCampaigns.length == 1 ? '' : 's'} across ${visibleStores.length} store${visibleStores.length == 1 ? '' : 's'}',
            bottomGap: 0,
          ),
        ),
      ),
      SliverList.separated(
        itemCount: visibleStores.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (ctx, idx) {
          final store = visibleStores[idx];
          return AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InitialsAvatar(
                      name: store.storeName.toLowerCase().contains('lulu') ? 'Lulu' : store.retailer,
                      brandKey: store.storeName,
                      size: 40,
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
                          const SizedBox(height: 2),
                          Text(
                            '${store.retailer} · ${store.emirate}',
                            style: AppText.caption.copyWith(color: t.textMuted),
                            softWrap: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                for (final proj in store.projects) ...[
                  const SizedBox(height: 12),
                  Material(
                    color: t.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              AppHaptics.tick();
                              _showProjectDetailsSheet(proj.projectId, fallbackName: proj.projectName);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Text(
                                      proj.projectName,
                                      style: AppText.label.copyWith(color: t.accent),
                                      softWrap: true,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${proj.promoters.length} staff',
                                    style: AppText.caption.copyWith(color: t.textMuted),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(Icons.chevron_right_rounded, size: 17, color: t.accent),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        for (final p in proj.promoters)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final timePill = Container(
                                  padding: const EdgeInsetsDirectional.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: t.surface,
                                    borderRadius: BorderRadius.circular(AppRadius.full),
                                  ),
                                  child: Text(
                                    formatShiftRange(p.startTime, p.endTime),
                                    style: AppText.mono.copyWith(
                                      fontSize: 11.5,
                                      color: t.textSecondary,
                                    ),
                                  ),
                                );
                                final nameText = Text(
                                  p.promoterName,
                                  style: AppText.bodySmall.copyWith(
                                    color: t.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  softWrap: true,
                                );
                                if (constraints.maxWidth < 260 ||
                                    MediaQuery.textScalerOf(context).scale(1.0) >= 1.3) {
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      nameText,
                                      const SizedBox(height: 4),
                                      timePill,
                                    ],
                                  );
                                }
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: nameText),
                                    const SizedBox(width: 10),
                                    timePill,
                                  ],
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
      ],
    ];
  }

  List<_CalendarBucket> _buildBuckets(
    List<String> sortedDates, {
    Map<String, int>? campaignCountsOverride,
  }) {
    if (_granularity == _CalendarGranularity.day) {
      return sortedDates.map((d) {
        final dt = DateTime.tryParse(d);
        final label = dt != null ? DateFormat('d MMM').format(dt) : d;
        final dayTag = dt != null ? DateFormat('EEE').format(dt) : '';
        final campCount = _selectedProjectId > 0
            ? 1
            : (campaignCountsOverride?[d] ?? _matrixCampaignCounts[d] ?? 0);
        return _CalendarBucket(
          key: d,
          label: label,
          sublabel: campCount > 0 ? '$dayTag · ${campCount}c' : dayTag,
          dates: [d],
        );
      }).toList();
    }

    if (_granularity == _CalendarGranularity.week) {
      final byWeek = <String, List<String>>{};
      for (final d in sortedDates) {
        final dt = DateTime.tryParse(d);
        if (dt == null) continue;
        final monday = dt.subtract(Duration(days: dt.weekday - 1));
        final wKey = DateFormat('yyyy-MM-dd').format(monday);
        byWeek.putIfAbsent(wKey, () => []).add(d);
      }
      final keys = byWeek.keys.toList()..sort();
      return keys.map((wKey) {
        final start = DateTime.parse(wKey);
        final end = start.add(const Duration(days: 6));
        final label = start.month == end.month
            ? '${start.day}–${end.day} ${DateFormat('MMM').format(end)}'
            : '${DateFormat('d MMM').format(start)}–${DateFormat('d MMM').format(end)}';
        final dates = byWeek[wKey]!;
        return _CalendarBucket(
          key: wKey,
          label: label,
          sublabel: '${dates.length} day${dates.length == 1 ? '' : 's'}',
          dates: dates,
        );
      }).toList();
    }

    // Month granularity
    final byMonth = <String, List<String>>{};
    for (final d in sortedDates) {
      final mKey = d.length >= 7 ? d.substring(0, 7) : d;
      byMonth.putIfAbsent(mKey, () => []).add(d);
    }
    final keys = byMonth.keys.toList()..sort();
    return keys.map((mKey) {
      final dt = DateTime.tryParse('$mKey-01');
      final label = dt != null ? DateFormat('MMM yyyy').format(dt) : mKey;
      final dates = byMonth[mKey]!;
      return _CalendarBucket(
        key: mKey,
        label: label,
        sublabel: '${dates.length} active d',
        dates: dates,
      );
    }).toList();
  }

  _ProjectSummary? _computeProjectSummary(int projectId, {String fallbackName = ''}) {
    final matching = _matrixShifts.where((s) {
      return ((s['project_id'] as num?)?.toInt() ?? 0) == projectId;
    }).toList();
    final knownProj = _allProjects.where((p) => p.id == projectId).firstOrNull;
    if (matching.isEmpty && fallbackName.isEmpty && knownProj == null) return null;

    String name = knownProj?.name.trim().isNotEmpty == true
        ? knownProj!.name.trim()
        : (fallbackName.isNotEmpty ? fallbackName : 'Campaign #$projectId');
    String? projectCode = knownProj?.projectCode;
    String clientName = knownProj?.clientName.trim() ?? '';
    String status = knownProj?.status.trim().isNotEmpty == true
        ? knownProj!.status.trim()
        : 'ACTIVE';
    String? projectStartDate = knownProj?.startDate;
    String? projectEndDate = knownProj?.endDate;
    List<String> activeDates = knownProj?.activeDates ?? const [];
    double totalHours = 0;
    final dateSet = <String>{};
    final promoterMap = <String, _PromoterWorkSummary>{};
    final storeMap = <int, _StoreWorkSummary>{};

    for (final raw in matching) {
      if (raw is! Map) continue;
      final projObj = raw['projects'] is Map ? raw['projects'] as Map : null;
      if (projObj != null) {
        if ((projObj['name']?.toString().trim() ?? '').isNotEmpty) {
          name = projObj['name'].toString().trim();
        }
        if ((projectCode == null || projectCode.isEmpty) &&
            (projObj['project_code']?.toString().trim() ?? '').isNotEmpty) {
          projectCode = projObj['project_code'].toString().trim();
        }
        if ((projObj['client_name']?.toString().trim() ?? '').isNotEmpty) {
          clientName = projObj['client_name'].toString().trim();
        }
        if ((projObj['status']?.toString().trim() ?? '').isNotEmpty) {
          status = projObj['status'].toString().trim();
        }
        if (projectStartDate == null && (projObj['start_date']?.toString().trim() ?? '').isNotEmpty) {
          projectStartDate = projObj['start_date'].toString().split('T').first;
        }
        if (projectEndDate == null && (projObj['end_date']?.toString().trim() ?? '').isNotEmpty) {
          projectEndDate = projObj['end_date'].toString().split('T').first;
        }
        if (activeDates.isEmpty && projObj['active_dates'] is List) {
          activeDates = ProjectModel.parseActiveDates(projObj['active_dates']);
        }
      }

      final hours = (raw['total_hours'] as num?)?.toDouble() ?? 0.0;
      totalHours += hours;

      final dRaw = raw['shift_date']?.toString() ?? '';
      final dStr = dRaw.contains('T') ? dRaw.split('T').first : dRaw;
      if (dStr.isNotEmpty) dateSet.add(dStr);

      final startStr = raw['start_time']?.toString() ?? '';
      final endStr = raw['end_time']?.toString() ?? '';
      final timeRange = (startStr.isNotEmpty || endStr.isNotEmpty)
          ? formatShiftRange(startStr, endStr)
          : '';

      final storeId = (raw['store_id'] as num?)?.toInt() ?? 0;
      final store = _allStoresById[storeId];
      final storeName = store?.storeName ?? 'Store #$storeId';

      final promObj = raw['promoters'] is Map ? raw['promoters'] as Map : null;
      final promName = (promObj?['name']?.toString().trim() ?? '').isNotEmpty
          ? promObj!['name'].toString().trim()
          : 'Unassigned';
      final promPhone = promObj?['phone']?.toString().trim() ?? '';
      final promId = (raw['promoter_id'] as num?)?.toInt() ?? 0;
      final promKey = promId > 0 ? 'id:$promId' : 'name:${promName.toLowerCase()}';

      final ps = promoterMap.putIfAbsent(
        promKey,
        () => _PromoterWorkSummary(key: promKey, name: promName, phone: promPhone),
      );
      ps.shiftCount++;
      ps.totalHours += hours;
      ps.storeNames.add(storeName);
      final pSlot = ps.byStore.putIfAbsent(
        '$storeId',
        () => _SlotAssignment(label: storeName),
      );
      if (timeRange.isNotEmpty) pSlot.shiftTimes.add(timeRange);
      if (dStr.isNotEmpty) {
        pSlot.dates.add(dStr);
        if (ps.firstDate == null || dStr.compareTo(ps.firstDate!) < 0) ps.firstDate = dStr;
        if (ps.lastDate == null || dStr.compareTo(ps.lastDate!) > 0) ps.lastDate = dStr;
      }

      final ss = storeMap.putIfAbsent(
        storeId,
        () => _StoreWorkSummary(
          id: storeId,
          name: storeName,
          retailer: store?.retailer ?? '',
          emirate: store?.emirate ?? '',
        ),
      );
      ss.shiftCount++;
      ss.totalHours += hours;
      final sSlot = ss.byPromoter.putIfAbsent(
        promKey,
        () => _SlotAssignment(label: promName),
      );
      if (timeRange.isNotEmpty) sSlot.shiftTimes.add(timeRange);
      if (dStr.isNotEmpty) {
        ss.dates.add(dStr);
        sSlot.dates.add(dStr);
        if (ss.firstDate == null || dStr.compareTo(ss.firstDate!) < 0) ss.firstDate = dStr;
        if (ss.lastDate == null || dStr.compareTo(ss.lastDate!) > 0) ss.lastDate = dStr;
      }
    }

    final sortedDates = dateSet.toList()..sort();
    final promoters = promoterMap.values.toList()
      ..sort((a, b) => b.shiftCount.compareTo(a.shiftCount));
    final stores = storeMap.values.toList()
      ..sort((a, b) => b.shiftCount.compareTo(a.shiftCount));

    return _ProjectSummary(
      id: projectId,
      projectCode: projectCode,
      name: name,
      clientName: clientName,
      status: status,
      activeDates: activeDates,
      projectStartDate: projectStartDate,
      projectEndDate: projectEndDate,
      shiftCount: matching.length,
      totalHours: totalHours,
      firstDate: sortedDates.isNotEmpty ? sortedDates.first : projectStartDate,
      lastDate: sortedDates.isNotEmpty ? sortedDates.last : projectEndDate,
      promoters: promoters,
      stores: stores,
    );
  }

  /// Collapses consecutive ISO dates into readable chips (e.g. `10 Jan`, `15–17 Jan`, `20 Jan`).
  List<String> _formatActiveDateRuns(List<String> isoDates) {
    final parsed = <DateTime>[];
    for (final s in isoDates) {
      final dt = DateTime.tryParse(s);
      if (dt != null) parsed.add(DateTime.utc(dt.year, dt.month, dt.day));
    }
    if (parsed.isEmpty) return const [];
    parsed.sort();

    final runs = <String>[];
    DateTime runStart = parsed.first;
    DateTime runEnd = parsed.first;

    void flush() {
      if (runStart == runEnd) {
        runs.add(DateFormat('d MMM').format(runStart));
      } else if (runStart.month == runEnd.month && runStart.year == runEnd.year) {
        runs.add('${runStart.day}–${runEnd.day} ${DateFormat('MMM').format(runEnd)}');
      } else if (runStart.year == runEnd.year) {
        runs.add('${DateFormat('d MMM').format(runStart)}–${DateFormat('d MMM').format(runEnd)}');
      } else {
        runs.add(
          '${DateFormat('d MMM yyyy').format(runStart)}–${DateFormat('d MMM yyyy').format(runEnd)}',
        );
      }
    }

    for (int i = 1; i < parsed.length; i++) {
      final curr = parsed[i];
      if (curr.difference(runEnd).inDays == 1) {
        runEnd = curr;
      } else if (curr != runEnd) {
        flush();
        runStart = curr;
        runEnd = curr;
      }
    }
    flush();
    return runs;
  }

  String _formatDateSpan(String? start, String? end) {
    if (start == null || start.isEmpty) return 'Dates TBD';
    final sDt = DateTime.tryParse(start);
    final eDt = end != null ? DateTime.tryParse(end) : null;
    final sLbl = sDt != null ? DateFormat('d MMM yyyy').format(sDt) : start;
    if (eDt == null || end == start) return sLbl;
    final eLbl = DateFormat('d MMM yyyy').format(eDt);
    return sDt != null && sDt.year == eDt.year
        ? '${DateFormat('d MMM').format(sDt)} – $eLbl'
        : '$sLbl – $eLbl';
  }

  Future<void> _launchPhone(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (clean.isEmpty) return;
    final uri = Uri.parse('tel:$clean');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _launchWhatsApp(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.isEmpty) return;
    final uri = Uri.parse('https://wa.me/$clean');
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _buildGranularitySelector(AppTokens t) {
    final items = [
      (_CalendarGranularity.day, 'Days'),
      (_CalendarGranularity.week, 'Weeks'),
      (_CalendarGranularity.month, 'Months'),
    ];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: t.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.sm - 2),
                onTap: () {
                  if (_granularity == item.$1) return;
                  AppHaptics.tick();
                  setState(() => _granularity = item.$1);
                },
                child: AnimatedContainer(
                  duration: AppMotion.duration(context, AppMotion.quick),
                  curve: AppMotion.easeOutStrong,
                  constraints: const BoxConstraints(minHeight: 36),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  decoration: BoxDecoration(
                    color: _granularity == item.$1 ? t.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.sm - 2),
                    boxShadow: _granularity == item.$1 ? t.cardShadow : null,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.$2,
                      maxLines: 1,
                      softWrap: false,
                      style: AppText.label.copyWith(
                        fontSize: 12.5,
                        fontWeight: _granularity == item.$1 ? FontWeight.w700 : FontWeight.w500,
                        color: _granularity == item.$1 ? t.textPrimary : t.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProjectSummaryBanner(_ProjectSummary summary, AppTokens t) {
    final hoursLabel = summary.totalHours == summary.totalHours.roundToDouble()
        ? '${summary.totalHours.round()}'
        : summary.totalHours.toStringAsFixed(1);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBox(icon: Icons.campaign_rounded, color: t.accent, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.name,
                      style: AppText.title.copyWith(color: t.textPrimary),
                      softWrap: true,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${summary.clientName.isNotEmpty ? "${summary.clientName} · " : ""}${_formatDateSpan(summary.firstDate, summary.lastDate)}',
                      style: AppText.caption.copyWith(color: t.textMuted),
                      softWrap: true,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Clear project filter',
                icon: Icon(Icons.close_rounded, size: 18, color: t.textMuted),
                onPressed: () => setState(() => _selectedProjectId = 0),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MetricPill(label: '${summary.promoters.length} promoters', icon: Icons.people_outline_rounded),
              _MetricPill(label: '${summary.stores.length} stores', icon: Icons.storefront_outlined),
              _MetricPill(label: '${summary.shiftCount} shifts', icon: Icons.event_note_outlined),
              _MetricPill(label: '$hoursLabel hrs', icon: Icons.schedule_rounded),
            ],
          ),
          if (summary.activeDates.isNotEmpty) ...[
            const SizedBox(height: 10),
            Builder(
              builder: (_) {
                final runs = _formatActiveDateRuns(summary.activeDates);
                return Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final run in runs.take(8))
                      _MetricPill(label: run, icon: Icons.calendar_today_outlined),
                    if (runs.length > 8)
                      _MetricPill(
                        label: '+${runs.length - 8} more',
                        icon: Icons.more_horiz_rounded,
                      ),
                  ],
                );
              },
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton.secondary(
                  label: 'Edit dates',
                  icon: Icons.edit_calendar_outlined,
                  height: 44,
                  singleLine: true,
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 10),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CreateProjectPage(
                          projectToEdit: ProjectModel(
                            id: summary.id,
                            projectCode: summary.projectCode,
                            name: summary.name,
                            clientName: summary.clientName,
                            status: summary.status,
                            startDate: summary.projectStartDate ?? summary.firstDate,
                            endDate: summary.projectEndDate ?? summary.lastDate,
                            activeDates: summary.activeDates,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppButton.secondary(
                  label: 'Full details',
                  icon: Icons.open_in_new_rounded,
                  height: 44,
                  singleLine: true,
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 10),
                  onPressed: () =>
                      _showProjectDetailsSheet(summary.id, fallbackName: summary.name),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMatrixView(AppTokens t) {
    final screenW = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final double storeColWidth = screenW < 360 ? 128.0 : 164.0;
    final double baseColWidth = _showNamesInMatrix
        ? switch (_granularity) {
            _CalendarGranularity.day => textScale > 1.2 ? 128.0 : 112.0,
            _CalendarGranularity.week => textScale > 1.2 ? 132.0 : 114.0,
            _CalendarGranularity.month => textScale > 1.2 ? 124.0 : 108.0,
          }
        : switch (_granularity) {
            _CalendarGranularity.day => textScale > 1.2 ? 90.0 : 74.0,
            _CalendarGranularity.week => textScale > 1.2 ? 116.0 : 98.0,
            _CalendarGranularity.month => textScale > 1.2 ? 102.0 : 88.0,
          };
    final double headerHeight = 56.0 + (textScale > 1.0 ? (textScale - 1.0) * 56.0 : 0.0);
    final double rowHeight = 56.0 + (textScale > 1.0 ? (textScale - 1.0) * 52.0 : 0.0);

    // Client-side filter by selected project (instant 0ms switch!).
    final activeDatesSet = <String>{};
    final activeStoreIds = <int>{};
    final filteredLookup = <String, List<dynamic>>{};
    if (_selectedProjectId == 0) {
      activeDatesSet.addAll(_matrixDates);
      filteredLookup.addAll(_shiftLookup);
    } else {
      _shiftLookup.forEach((key, list) {
        final matching = list
            .where((s) => ((s['project_id'] as num?)?.toInt() ?? 0) == _selectedProjectId)
            .toList();
        if (matching.isEmpty) return;
        filteredLookup[key] = matching;
        final parts = key.split('_');
        if (parts.length >= 2) {
          activeStoreIds.add(int.tryParse(parts.first) ?? 0);
          activeDatesSet.add(parts.sublist(1).join('_'));
        }
      });
    }

    final displayStores = _selectedProjectId == 0
        ? _matrixStores
        : _matrixStores.where((s) => activeStoreIds.contains(s.id)).toList();
    final displayStoreIds = {for (final s in displayStores) s.id};
    final visibleCampaignSets = <String, Set<int>>{};
    if (_selectedProjectId == 0) {
      filteredLookup.forEach((key, list) {
        final sep = key.indexOf('_');
        if (sep <= 0) return;
        final sId = int.tryParse(key.substring(0, sep)) ?? 0;
        if (!displayStoreIds.contains(sId)) return;
        final dStr = key.substring(sep + 1);
        for (final raw in list) {
          final pId = raw is Map ? ((raw['project_id'] as num?)?.toInt() ?? 0) : 0;
          if (pId > 0) visibleCampaignSets.putIfAbsent(dStr, () => <int>{}).add(pId);
        }
      });
    }
    final filteredCampaignCounts = _selectedProjectId == 0
        ? {for (final e in visibleCampaignSets.entries) e.key: e.value.length}
        : null;
    final displayDates = activeDatesSet.toList()..sort();
    final buckets = _buildBuckets(
      displayDates,
      campaignCountsOverride: filteredCampaignCounts,
    );
    final selectedSummary =
        _selectedProjectId > 0 ? _computeProjectSummary(_selectedProjectId) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Project selector (full width so campaign names never truncate)
        _buildProjectFilterField(t),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: SearchableSelectField<String>.compact(
                label: 'Chain',
                value: _selectedChain,
                prefixIcon: Icon(Icons.storefront_outlined, size: 17, color: t.textMuted),
                options: _chains
                    .map(
                      (c) => SearchableOption<String>(
                        value: c,
                        label: c == 'All' ? 'All chains' : c,
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedChain = val);
                    _reloadMatrixOnly();
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SearchableSelectField<String>.compact(
                label: 'Emirate',
                value: _selectedEmirate,
                prefixIcon: Icon(Icons.location_on_outlined, size: 17, color: t.textMuted),
                options: _emirates
                    .map(
                      (e) => SearchableOption<String>(
                        value: e,
                        label: e == 'All' ? 'All emirates' : e,
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedEmirate = val);
                    _reloadMatrixOnly();
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _buildGranularitySelector(t),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Cells:', style: AppText.caption.copyWith(color: t.textMuted)),
            FilterPill(
              label: 'Counts',
              isSelected: !_showNamesInMatrix,
              onTap: () => setState(() => _showNamesInMatrix = false),
            ),
            FilterPill(
              label: 'Names',
              isSelected: _showNamesInMatrix,
              onTap: () => setState(() => _showNamesInMatrix = true),
            ),
          ],
        ),
        if (selectedSummary != null) ...[
          const SizedBox(height: 12),
          _buildProjectSummaryBanner(selectedSummary, t),
        ],
        const SizedBox(height: 12),

        if (displayStores.isEmpty || buckets.isEmpty)
          EmptyState(
            icon: Icons.grid_off_outlined,
            title: selectedSummary != null && selectedSummary.shiftCount == 0
                ? 'No shifts scheduled yet'
                : 'No matrix data for filter',
            description: selectedSummary != null && selectedSummary.shiftCount == 0
                ? 'Schedule shifts for "${selectedSummary.name}" to see promoters by store and day.'
                : 'Try clearing the project, chain, or emirate filter.',
            actionLabel: selectedSummary != null && selectedSummary.shiftCount == 0
                ? 'Schedule shifts'
                : null,
            onAction: selectedSummary != null && selectedSummary.shiftCount == 0
                ? () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CreateSchedulePage(
                          preselectedProjectId: selectedSummary.id,
                          preselectedDates: selectedSummary.activeDates.isNotEmpty
                              ? Set<String>.from(selectedSummary.activeDates)
                              : null,
                        ),
                      ),
                    );
                  }
                : null,
          )
        else
          Container(
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              boxShadow: t.cardShadow,
            ),
            clipBehavior: Clip.antiAlias,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Pinned store column with 2-line wrapping
                SizedBox(
                  width: storeColWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: headerHeight,
                        padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
                        alignment: AlignmentDirectional.centerStart,
                        color: t.surfaceSubtle,
                        child: Text('Store', style: AppText.label.copyWith(color: t.textSecondary)),
                      ),
                      for (int r = 0; r < displayStores.length; r++)
                        Container(
                          height: rowHeight,
                          padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 6),
                          alignment: AlignmentDirectional.centerStart,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: r < displayStores.length - 1
                                  ? BorderSide(color: t.borderSubtle)
                                  : BorderSide.none,
                            ),
                          ),
                          child: Text(
                            displayStores[r].storeName,
                            style: AppText.caption.copyWith(
                              color: t.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            softWrap: true,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: headerHeight + (displayStores.length * rowHeight),
                  color: t.borderSubtle,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: headerHeight,
                          color: t.surfaceSubtle,
                          child: Row(
                            children: [
                              for (final bucket in buckets)
                                SizedBox(
                                  width: baseColWidth,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            bucket.label,
                                            maxLines: 1,
                                            softWrap: false,
                                            style: AppText.mono.copyWith(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: t.textPrimary,
                                            ),
                                          ),
                                        ),
                                        if (bucket.sublabel.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              bucket.sublabel,
                                              maxLines: 1,
                                              softWrap: false,
                                              style: AppText.caption.copyWith(
                                                fontSize: 10.5,
                                                color: t.accent,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        for (int r = 0; r < displayStores.length; r++)
                          Container(
                            height: rowHeight,
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: r < displayStores.length - 1
                                    ? BorderSide(color: t.borderSubtle)
                                    : BorderSide.none,
                              ),
                            ),
                            child: Row(
                              children: [
                                for (final bucket in buckets)
                                  _buildMatrixCell(
                                    displayStores[r],
                                    bucket,
                                    [
                                      for (final d in bucket.dates)
                                        ...(filteredLookup['${displayStores[r].id}_$d'] ?? const []),
                                    ],
                                    baseColWidth,
                                    t,
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildMatrixCell(
    StoreModel store,
    _CalendarBucket bucket,
    List<dynamic> shifts,
    double width,
    AppTokens t,
  ) {
    final shiftCount = shifts.length;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highThreshold = switch (_granularity) {
      _CalendarGranularity.day => 3,
      _CalendarGranularity.week => 6,
      _CalendarGranularity.month => 12,
    };
    final midThreshold = switch (_granularity) {
      _CalendarGranularity.day => 2,
      _CalendarGranularity.week => 3,
      _CalendarGranularity.month => 6,
    };

    final cellBg = shiftCount < midThreshold
        ? t.accentSoft
        : (shiftCount < highThreshold
            ? t.accent.withValues(alpha: isDark ? 0.32 : 0.20)
            : t.inkPrimary);
    final cellFg = shiftCount >= highThreshold ? t.onInkPrimary : t.accent;

    String cellLabel = '$shiftCount';
    if (_showNamesInMatrix && shiftCount > 0) {
      final uniqueNames = <String>[];
      final seen = <String>{};
      for (final raw in shifts) {
        final promId = raw is Map ? ((raw['promoter_id'] as num?)?.toInt() ?? 0) : 0;
        final rawName = (raw is Map && raw['promoters'] is Map)
            ? (raw['promoters']['name']?.toString().trim() ?? '')
            : '';
        final fullName = rawName.isEmpty ? 'Staff' : rawName;
        final dedupeKey = promId > 0 ? 'id:$promId' : 'name:${fullName.toLowerCase()}';
        if (seen.add(dedupeKey)) uniqueNames.add(_shortPromoterName(fullName));
      }
      if (_granularity == _CalendarGranularity.day) {
        cellLabel = uniqueNames.length == 1
            ? uniqueNames.first
            : '${uniqueNames.first} +${uniqueNames.length - 1}';
      } else {
        cellLabel = uniqueNames.length == 1
            ? '${uniqueNames.first} · $shiftCount'
            : '${uniqueNames.length}p · $shiftCount';
      }
    }

    return SizedBox(
      width: width,
      child: Center(
        child: shiftCount == 0
            ? Text('—', style: AppText.caption.copyWith(color: t.textMuted.withValues(alpha: 0.45)))
            : PressScale(
                scale: 0.90,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    AppHaptics.tick();
                    _showMatrixCellSheet(store, bucket, shifts);
                  },
                  child: Container(
                    width: _showNamesInMatrix
                        ? (width - 10).clamp(64.0, 120.0)
                        : (width - 14).clamp(40.0, 62.0),
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: cellBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: shiftCount >= highThreshold
                            ? Colors.transparent
                            : t.accent.withValues(alpha: isDark ? 0.24 : 0.14),
                        width: 0.8,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      cellLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.mono.copyWith(
                        fontSize: _showNamesInMatrix ? 11.5 : 12.5,
                        fontWeight: FontWeight.w700,
                        color: cellFg,
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  String _shortPromoterName(String full) {
    final parts = full.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'Staff';
    if (parts.length == 1) return parts.first;
    return '${parts.first} ${parts.last[0].toUpperCase()}.';
  }

  void _showMatrixCellSheet(StoreModel store, _CalendarBucket bucket, List<dynamic> shifts) {
    final groupedByDate = <String, List<dynamic>>{};
    for (final raw in shifts) {
      final dRaw = raw is Map ? (raw['shift_date']?.toString() ?? '') : '';
      final dStr = dRaw.contains('T') ? dRaw.split('T').first : (dRaw.isEmpty ? bucket.key : dRaw);
      groupedByDate.putIfAbsent(dStr, () => []).add(raw);
    }
    final dates = groupedByDate.keys.toList()..sort();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final t = ctx.tokens;
        final maxH = MediaQuery.sizeOf(ctx).height * 0.82;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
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
                  Text(store.storeName, style: AppText.titleLarge.copyWith(color: t.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    '${store.emirate} · ${bucket.label} · ${shifts.length} shift${shifts.length == 1 ? '' : 's'}',
                    style: AppText.caption.copyWith(color: t.textMuted),
                  ),
                  const SizedBox(height: 14),
                  for (final d in dates) ...[
                    if (dates.length > 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 6),
                        child: Text(
                          () {
                            final dt = DateTime.tryParse(d);
                            return dt != null ? DateFormat('EEE, d MMM yyyy').format(dt) : d;
                          }(),
                          style: AppText.label.copyWith(color: t.textSecondary),
                        ),
                      ),
                    AppCard.grouped(
                      children: [
                        for (final raw in groupedByDate[d]!)
                          Padding(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        (raw is Map && raw['promoters'] is Map)
                                            ? (raw['promoters']['name']?.toString() ?? 'Staff')
                                            : 'Assigned staff',
                                        style: AppText.bodyBold.copyWith(color: t.textPrimary),
                                        softWrap: true,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      raw is Map
                                          ? formatShiftRange(
                                              raw['start_time']?.toString() ?? '',
                                              raw['end_time']?.toString() ?? '',
                                            )
                                          : '',
                                      style: AppText.mono.copyWith(color: t.accent),
                                    ),
                                  ],
                                ),
                                if (raw is Map && raw['projects'] is Map) ...[
                                  const SizedBox(height: 6),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(AppRadius.full),
                                    onTap: () {
                                      final pId = (raw['project_id'] as num?)?.toInt() ?? 0;
                                      final pName = raw['projects']['name']?.toString() ?? '';
                                      Navigator.pop(ctx);
                                      if (pId > 0) {
                                        _showProjectDetailsSheet(pId, fallbackName: pName);
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsetsDirectional.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: t.accentSoft,
                                        borderRadius: BorderRadius.circular(AppRadius.full),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              raw['projects']['name']?.toString() ?? 'Campaign',
                                              style: AppText.caption.copyWith(
                                                fontSize: 11.5,
                                                color: t.accent,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 2),
                                          Icon(
                                            Icons.chevron_right_rounded,
                                            size: 14,
                                            color: t.accent,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showProjectDetailsSheet(int projectId, {String fallbackName = ''}) {
    final summary = _computeProjectSummary(projectId, fallbackName: fallbackName);
    if (summary == null) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final t = ctx.tokens;
        final maxH = MediaQuery.sizeOf(ctx).height * 0.88;
        final intFmt = NumberFormat('#,##0');
        final hoursStr = summary.totalHours == summary.totalHours.roundToDouble()
            ? intFmt.format(summary.totalHours.round())
            : NumberFormat('#,##0.0').format(summary.totalHours);

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Pinned header so campaign title, status, and close button never scroll off.
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 12, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: t.borderStrong,
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  summary.name,
                                  style: AppText.titleLarge.copyWith(color: t.textPrimary),
                                  softWrap: true,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${summary.clientName.isNotEmpty ? "${summary.clientName} · " : ""}${_formatDateSpan(summary.firstDate, summary.lastDate)}',
                                  style: AppText.caption.copyWith(color: t.textMuted),
                                  softWrap: true,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: StatusBadge.fromStatus(summary.status),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(Icons.close_rounded, size: 20, color: t.textMuted),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: t.borderSubtle),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (summary.activeDates.isNotEmpty) ...[
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final run in _formatActiveDateRuns(summary.activeDates))
                                _MetricPill(label: run, icon: Icons.calendar_today_outlined),
                            ],
                          ),
                          const SizedBox(height: 14),
                        ],
                        KpiStrip(
                          items: [
                            KpiStripItem(
                              label: 'Promoters',
                              value: intFmt.format(summary.promoters.length),
                              icon: Icons.people_rounded,
                              valueColor: t.accent,
                            ),
                            KpiStripItem(
                              label: 'Stores',
                              value: intFmt.format(summary.stores.length),
                              icon: Icons.storefront_rounded,
                            ),
                            KpiStripItem(
                              label: 'Shifts',
                              value: intFmt.format(summary.shiftCount),
                              icon: Icons.event_note_rounded,
                            ),
                            KpiStripItem(
                              label: 'Total hours',
                              value: hoursStr,
                              icon: Icons.schedule_rounded,
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        SectionHeader(
                          title: 'Promoters working',
                          subtitle: '${summary.promoters.length} assigned staff',
                          bottomGap: 8,
                        ),
                        if (summary.promoters.isEmpty)
                          AppCard.flat(
                            child: Text(
                              'No promoters assigned to this project yet.',
                              style: AppText.bodySmall.copyWith(color: t.textSecondary),
                            ),
                          )
                        else
                          AppCard.grouped(
                            children: [
                              for (final p in summary.promoters)
                                Padding(
                                  padding: const EdgeInsetsDirectional.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          InitialsAvatar(name: p.name, size: 36),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  p.name,
                                                  style: AppText.bodyBold
                                                      .copyWith(color: t.textPrimary),
                                                  softWrap: true,
                                                ),
                                                Text(
                                                  '${intFmt.format(p.shiftCount)} shift${p.shiftCount == 1 ? '' : 's'} · ${p.totalHours == p.totalHours.roundToDouble() ? intFmt.format(p.totalHours.round()) : NumberFormat('#,##0.0').format(p.totalHours)} hrs',
                                                  style:
                                                      AppText.caption.copyWith(color: t.textMuted),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (p.phone.isNotEmpty) ...[
                                            IconButton(
                                              tooltip: 'Call ${p.name}',
                                              visualDensity: VisualDensity.compact,
                                              icon: Icon(
                                                Icons.phone_outlined,
                                                size: 19,
                                                color: t.accent,
                                              ),
                                              onPressed: () => _launchPhone(p.phone),
                                            ),
                                            IconButton(
                                              tooltip: 'WhatsApp ${p.name}',
                                              visualDensity: VisualDensity.compact,
                                              icon: Icon(
                                                Icons.chat_bubble_outline_rounded,
                                                size: 18,
                                                color: t.success,
                                              ),
                                              onPressed: () => _launchWhatsApp(p.phone),
                                            ),
                                          ],
                                        ],
                                      ),
                                      if (p.byStore.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        _ExpandableAssignmentList(
                                          nounSingular: 'store',
                                          nounPlural: 'stores',
                                          items: [
                                            for (final slot in (p.byStore.values.toList()
                                              ..sort((a, b) => b.dates.length.compareTo(a.dates.length))))
                                              _AssignmentDisplayItem(
                                                title: slot.label,
                                                shiftTime: slot.shiftTimeLabel,
                                                dateCount: slot.dates.length,
                                                dateRuns: _formatActiveDateRuns(
                                                  slot.dates.toList()..sort(),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                            ],
                          ),
                  const SizedBox(height: 18),
                  SectionHeader(
                    title: 'Stores covered',
                    subtitle: '${summary.stores.length} branch${summary.stores.length == 1 ? '' : 'es'}',
                    bottomGap: 8,
                  ),
                  if (summary.stores.isEmpty)
                    AppCard.flat(
                      child: Text(
                        'No stores scheduled for this campaign yet.',
                        style: AppText.bodySmall.copyWith(color: t.textSecondary),
                      ),
                    )
                  else
                  AppCard.grouped(
                    children: [
                      for (final st in summary.stores)
                        Padding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          st.name,
                                          style: AppText.bodyBold.copyWith(color: t.textPrimary),
                                          softWrap: true,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${st.retailer.isNotEmpty ? "${st.retailer} · " : ""}${st.emirate.isNotEmpty ? "${st.emirate} · " : ""}${st.byPromoter.length} promoter${st.byPromoter.length == 1 ? '' : 's'}',
                                          style: AppText.caption.copyWith(color: t.textMuted),
                                          softWrap: true,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${st.shiftCount} sh',
                                    style: AppText.mono.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: t.accent,
                                    ),
                                  ),
                                ],
                              ),
                              if (st.dates.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Builder(
                                  builder: (_) {
                                    final storeRuns = _formatActiveDateRuns(
                                      st.dates.toList()..sort(),
                                    );
                                    return Wrap(
                                      spacing: 5,
                                      runSpacing: 5,
                                      children: [
                                        for (final run in storeRuns.take(6))
                                          _MetricPill(
                                            label: run,
                                            icon: Icons.calendar_today_outlined,
                                          ),
                                        if (storeRuns.length > 6)
                                          _MetricPill(
                                            label: '+${storeRuns.length - 6} more',
                                            icon: Icons.more_horiz_rounded,
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                              if (st.byPromoter.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                _ExpandableAssignmentList(
                                  nounSingular: 'promoter',
                                  nounPlural: 'promoters',
                                  items: [
                                    for (final slot in (st.byPromoter.values.toList()
                                      ..sort((a, b) => b.dates.length.compareTo(a.dates.length))))
                                      _AssignmentDisplayItem(
                                        title: slot.label,
                                        shiftTime: slot.shiftTimeLabel,
                                        dateCount: slot.dates.length,
                                        dateRuns: _formatActiveDateRuns(
                                          slot.dates.toList()..sort(),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppButton.secondary(
                    label: 'Edit campaign & dates',
                    icon: Icons.edit_calendar_outlined,
                    singleLine: true,
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CreateProjectPage(
                            projectToEdit: ProjectModel(
                              id: summary.id,
                              projectCode: summary.projectCode,
                              name: summary.name,
                              clientName: summary.clientName,
                              status: summary.status,
                              startDate: summary.projectStartDate ?? summary.firstDate,
                              endDate: summary.projectEndDate ?? summary.lastDate,
                              activeDates: summary.activeDates,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  if (_selectedProjectId != summary.id) ...[
                    const SizedBox(height: 10),
                    AppButton(
                      label: 'Filter Matrix to this project',
                      icon: Icons.filter_alt_outlined,
                      singleLine: true,
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _selectedProjectId = summary.id;
                          _tabController.animateTo(1);
                        });
                      },
                    ),
                  ],
                ],
                ),
                ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProjectRosterTab(AppTokens t) {
    final q = _projectNumberQuery.trim().toLowerCase();
    final filteredOptions = _projectOptions.where((p) {
      if (_selectedProjectId != 0 && p.id != _selectedProjectId) return false;
      if (q.isEmpty) return true;
      final code = (p.projectCode ?? '').toLowerCase();
      return code.contains(q) ||
          '${p.id}' == q ||
          '#${p.id}'.contains(q) ||
          p.name.toLowerCase().contains(q) ||
          p.clientName.toLowerCase().contains(q);
    }).toList();

    final intFmt = NumberFormat('#,##0');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildProjectFilterField(t),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            boxShadow: t.cardShadow,
          ),
          child: TextField(
            controller: _projectNumberController,
            style: AppText.body.copyWith(color: t.textPrimary),
            decoration: InputDecoration(
              fillColor: t.surface,
              hintText: 'Filter by project number (e.g. IML-2026-001 or #10)',
              prefixIcon: Icon(Icons.tag_rounded, size: 20, color: t.textMuted),
              suffixIcon: _projectNumberQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      tooltip: 'Clear project number filter',
                      onPressed: () {
                        _projectNumberController.clear();
                        setState(() => _projectNumberQuery = '');
                      },
                    )
                  : null,
            ),
            onChanged: (v) => setState(() => _projectNumberQuery = v),
          ),
        ),
        const SizedBox(height: 12),
        if (filteredOptions.isEmpty)
          EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No matching projects',
            description: 'Clear the project number or dropdown filter to view all project rosters.',
            actionLabel: 'Clear filters',
            onAction: () {
              _projectNumberController.clear();
              setState(() {
                _projectNumberQuery = '';
                _selectedProjectId = 0;
              });
            },
          )
        else ...[
          for (final opt in filteredOptions) ...[
            Builder(
              builder: (_) {
                final summary = _computeProjectSummary(opt.id, fallbackName: opt.name);
                if (summary == null) return const SizedBox.shrink();
                final hoursStr = summary.totalHours == summary.totalHours.roundToDouble()
                    ? intFmt.format(summary.totalHours.round())
                    : NumberFormat('#,##0.0').format(summary.totalHours);
                final codeLabel = (summary.projectCode?.isNotEmpty ?? false)
                    ? summary.projectCode!
                    : '#${summary.id}';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      StatusBadge(label: codeLabel, variant: StatusVariant.info),
                                      StatusBadge.fromStatus(summary.status),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    summary.name,
                                    style: AppText.title.copyWith(color: t.textPrimary),
                                    softWrap: true,
                                  ),
                                  Text(
                                    '${summary.clientName.isNotEmpty ? "${summary.clientName} · " : ""}${_formatDateSpan(summary.firstDate, summary.lastDate)}',
                                    style: AppText.caption.copyWith(color: t.textMuted),
                                    softWrap: true,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _MetricPill(
                              label: '${summary.promoters.length} promoters',
                              icon: Icons.people_outline_rounded,
                            ),
                            _MetricPill(
                              label: '${summary.stores.length} stores',
                              icon: Icons.storefront_outlined,
                            ),
                            _MetricPill(
                              label: '${intFmt.format(summary.shiftCount)} shifts',
                              icon: Icons.event_note_outlined,
                            ),
                            _MetricPill(
                              label: '$hoursStr hrs',
                              icon: Icons.schedule_rounded,
                            ),
                          ],
                        ),
                        if (summary.promoters.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          _ExpandableAssignmentList(
                            nounSingular: 'promoter',
                            nounPlural: 'promoters',
                            items: [
                              for (final p in summary.promoters)
                                _AssignmentDisplayItem(
                                  title: p.name,
                                  shiftTime: '${p.shiftCount} shifts · ${p.storeNames.length} store${p.storeNames.length == 1 ? '' : 's'}',
                                  dateCount: p.byStore.values
                                      .expand((s) => s.dates)
                                      .toSet()
                                      .length,
                                  dateRuns: _formatActiveDateRuns(
                                    p.byStore.values.expand((s) => s.dates).toSet().toList()..sort(),
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton.secondary(
                                label: 'Open Matrix',
                                icon: Icons.grid_on_rounded,
                                height: 42,
                                singleLine: true,
                                padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 8),
                                onPressed: () {
                                  setState(() {
                                    _selectedProjectId = summary.id;
                                    _tabController.animateTo(1);
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: AppButton.secondary(
                                label: 'Full details',
                                icon: Icons.open_in_new_rounded,
                                height: 42,
                                singleLine: true,
                                padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 8),
                                onPressed: () => _showProjectDetailsSheet(
                                  summary.id,
                                  fallbackName: summary.name,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildExcelExportView(AppTokens t) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBox(icon: Icons.table_chart_rounded, color: t.success, size: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Master roster export',
                      style: AppText.title.copyWith(color: t.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _totalStoresCount > 0
                          ? 'Full UAE network ($_totalStoresCount stores)'
                          : 'All stores, shifts, and assignments',
                      style: AppText.caption.copyWith(color: t.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Builds a paginated CSV from the authenticated schedule feed and copies it to your clipboard for Excel or Google Sheets. Matrix filters do not limit this export.',
            style: AppText.bodySmall.copyWith(color: t.textSecondary),
          ),
          const SizedBox(height: 18),
          AppButton(
            label: _isExporting ? 'Preparing CSV...' : 'Generate & copy CSV',
            icon: Icons.file_download_rounded,
            loading: _isExporting,
            onPressed: _isExporting ? null : _exportCsv,
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  final String label;
  final IconData icon;

  const _MetricPill({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: t.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: t.textSecondary),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: AppText.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: t.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarBucket {
  final String key;
  final String label;
  final String sublabel;
  final List<String> dates;

  const _CalendarBucket({
    required this.key,
    required this.label,
    required this.sublabel,
    required this.dates,
  });
}

class _ProjectOption {
  final int id;
  final String? projectCode;
  final String name;
  final String clientName;
  final String status;
  int shiftCount;

  _ProjectOption({
    required this.id,
    this.projectCode,
    required this.name,
    required this.clientName,
    required this.status,
    required this.shiftCount,
  });
}

class _ProjectSummary {
  final int id;
  final String? projectCode;
  final String name;
  final String clientName;
  final String status;
  final List<String> activeDates;
  final String? projectStartDate;
  final String? projectEndDate;
  final int shiftCount;
  final double totalHours;
  final String? firstDate;
  final String? lastDate;
  final List<_PromoterWorkSummary> promoters;
  final List<_StoreWorkSummary> stores;

  const _ProjectSummary({
    required this.id,
    this.projectCode,
    required this.name,
    required this.clientName,
    required this.status,
    required this.activeDates,
    this.projectStartDate,
    this.projectEndDate,
    required this.shiftCount,
    required this.totalHours,
    required this.firstDate,
    required this.lastDate,
    required this.promoters,
    required this.stores,
  });
}

class _SlotAssignment {
  final String label;
  final Set<String> shiftTimes = {};
  final Set<String> dates = {};

  _SlotAssignment({required this.label});

  String get shiftTimeLabel {
    if (shiftTimes.isEmpty) return '';
    final sorted = shiftTimes.toList()..sort();
    return sorted.join(' · ');
  }
}

class _PromoterWorkSummary {
  final String key;
  final String name;
  final String phone;
  int shiftCount = 0;
  double totalHours = 0;
  final Set<String> storeNames = {};
  final Map<String, _SlotAssignment> byStore = {};
  String? firstDate;
  String? lastDate;

  _PromoterWorkSummary({
    required this.key,
    required this.name,
    required this.phone,
  });
}

class _StoreWorkSummary {
  final int id;
  final String name;
  final String retailer;
  final String emirate;
  int shiftCount = 0;
  double totalHours = 0;
  final Set<String> dates = {};
  final Map<String, _SlotAssignment> byPromoter = {};
  String? firstDate;
  String? lastDate;

  _StoreWorkSummary({
    required this.id,
    required this.name,
    required this.retailer,
    required this.emirate,
  });
}

class _AssignmentDisplayItem {
  final String title;
  final String shiftTime;
  final int dateCount;
  final List<String> dateRuns;

  const _AssignmentDisplayItem({
    required this.title,
    required this.shiftTime,
    required this.dateCount,
    required this.dateRuns,
  });
}

class _ExpandableAssignmentList extends StatefulWidget {
  final List<_AssignmentDisplayItem> items;
  final String nounSingular;
  final String nounPlural;

  const _ExpandableAssignmentList({
    required this.items,
    required this.nounSingular,
    required this.nounPlural,
  });

  @override
  State<_ExpandableAssignmentList> createState() => _ExpandableAssignmentListState();
}

class _ExpandableAssignmentListState extends State<_ExpandableAssignmentList> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final total = widget.items.length;
    final visible = _expanded ? widget.items : widget.items.take(1).toList();
    final remaining = total - visible.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < visible.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          Container(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: t.surfaceSubtle,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        visible[i].title,
                        style: AppText.caption.copyWith(
                          color: t.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        softWrap: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${visible[i].dateCount}d',
                      style: AppText.mono.copyWith(
                        fontSize: 11.5,
                        color: t.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                if (visible[i].shiftTime.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    visible[i].shiftTime,
                    style: AppText.mono.copyWith(fontSize: 11.0, color: t.textMuted),
                  ),
                ],
                if (visible[i].dateRuns.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final run in visible[i].dateRuns)
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: t.surface,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            run,
                            style: AppText.caption.copyWith(
                              fontSize: 11.0,
                              color: t.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
        if (remaining > 0 || (_expanded && total > 1)) ...[
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              button: true,
              expanded: _expanded,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _expanded = !_expanded),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: t.accentSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          _expanded
                              ? 'Hide schedule'
                              : 'Show all $total ${total == 1 ? widget.nounSingular : widget.nounPlural} & days',
                          style: AppText.caption.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: t.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
