import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import '../widgets/widgets.dart';

class TimeMapCalendarScreen extends StatefulWidget {
  final bool isEmbedded;
  const TimeMapCalendarScreen({super.key, this.isEmbedded = false});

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
  List<dynamic> _matrixShifts = [];
  List<String> _matrixDates = [];
  final Map<String, List<dynamic>> _shiftLookup = {};
  int _totalStoresCount = 0;

  String _selectedEmirate = 'All';
  String _selectedChain = 'All';
  List<String> _chains = ['All'];
  Map<String, int> _matrixCampaignCounts = {};
  int _matrixRequestSeq = 0;
  bool _chainsStale = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    ApiService.schedulesVersion.addListener(_onSchedulesChanged);
    ApiService.storesVersion.addListener(_onStoresChanged);
    _loadAllData();
  }

  @override
  void dispose() {
    ApiService.schedulesVersion.removeListener(_onSchedulesChanged);
    ApiService.storesVersion.removeListener(_onStoresChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onSchedulesChanged() {
    if (mounted) _loadAllData(silent: true);
  }

  void _onStoresChanged() {
    _chainsStale = true;
    if (mounted) _loadAllData(silent: true);
  }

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
      if (mounted) setState(() => _isLoading = false);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (!silent || (_schedules.isEmpty && _matrixStores.isEmpty)) {
            _loadError = e.message;
          }
        });
      }
    } catch (_) {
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
    final storesFuture = needsExtraStores
        ? ApiService.getStores(forceRefresh: refreshStoresCache)
        : null;

    final data = await matrixFuture;
    final extraStores = storesFuture != null ? await storesFuture : null;
    if (reqSeq != _matrixRequestSeq) return;

    final rawStores = (data['stores'] as List<dynamic>?) ?? [];
    final rawShifts = (data['shifts'] as List<dynamic>?) ?? [];
    final counts = (data['campaign_counts'] as Map<dynamic, dynamic>?) ?? {};

    final parsedStores = rawStores
        .map((s) => StoreModel.fromJson(s as Map<String, dynamic>))
        .toList();

    if (isUnfiltered) {
      _totalStoresCount = parsedStores.length;
      final chainSet = <String>{};
      for (final s in parsedStores) {
        if (s.chain != null && s.chain!.trim().isNotEmpty) chainSet.add(s.chain!.trim());
        if (s.retailer.trim().isNotEmpty) chainSet.add(s.retailer.trim());
      }
      final sortedChains = chainSet.toList()..sort();
      _chains = ['All', ...sortedChains.where((c) => c != 'All')];
    } else if (extraStores != null) {
      _totalStoresCount = extraStores.length;
      final chainSet = <String>{};
      for (final s in extraStores) {
        if (s.chain != null && s.chain!.trim().isNotEmpty) chainSet.add(s.chain!.trim());
        if (s.retailer.trim().isNotEmpty) chainSet.add(s.retailer.trim());
      }
      final sortedChains = chainSet.toList()..sort();
      _chains = ['All', ...sortedChains.where((c) => c != 'All')];
    }

    _matrixCampaignCounts = counts.map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
    _matrixStores = parsedStores;
    _matrixShifts = rawShifts;

    final dateSet = <String>{};
    _shiftLookup.clear();

    for (final s in _matrixShifts) {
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
  }

  Future<void> _reloadMatrixOnly() async {
    setState(() {
      _isLoading = true;
      _matrixError = null;
    });
    try {
      await _loadMatrixData();
      if (mounted) setState(() => _isLoading = false);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _matrixError = e.message;
        });
      }
    } catch (_) {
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
                tabs: const [
                  Tab(text: 'Timeline'),
                  Tab(text: 'Matrix'),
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
        else
          SliverToBoxAdapter(child: _buildExcelExportView(t)),
      ],
    );
  }

  List<Widget> _buildTimelineSlivers(AppTokens t) {
    if (_schedules.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.calendar_month_outlined,
            title: 'No shifts scheduled today',
            description: 'Use the + button to batch-schedule shifts for a store.',
          ),
        ),
      ];
    }

    final activeCampaigns = <String>{};
    for (final s in _schedules) {
      for (final p in s.projects) {
        activeCampaigns.add(p.projectName);
      }
    }

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SectionHeader(
            title: 'Today\'s roster',
            subtitle: '${activeCampaigns.length} campaigns across ${_schedules.length} stores',
            bottomGap: 0,
          ),
        ),
      ),
      SliverList.separated(
        itemCount: _schedules.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (ctx, idx) {
          final store = _schedules[idx];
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
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: t.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                proj.projectName,
                                style: AppText.label.copyWith(color: t.textPrimary),
                                softWrap: true,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${proj.promoters.length} staff',
                              style: AppText.caption.copyWith(color: t.textMuted),
                            ),
                          ],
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
                ],
              ],
            ),
          );
        },
      ),
    ];
  }

  Widget _buildMatrixView(AppTokens t) {
    final screenW = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final double storeColWidth = screenW < 360 ? 128.0 : 164.0;
    final double dateColWidth = textScale > 1.2 ? 84.0 : 66.0;
    final double headerHeight = 56.0 + (textScale > 1.0 ? (textScale - 1.0) * 60.0 : 0.0);
    final double rowHeight = 56.0 + (textScale > 1.0 ? (textScale - 1.0) * 52.0 : 0.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
        const SizedBox(height: 12),

        if (_matrixStores.isEmpty || _matrixDates.isEmpty)
          const EmptyState(
            icon: Icons.grid_off_outlined,
            title: 'No matrix data for filter',
            description: 'Try clearing the chain or emirate filter.',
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
                      for (int r = 0; r < _matrixStores.length; r++)
                        Container(
                          height: rowHeight,
                          padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 6),
                          alignment: AlignmentDirectional.centerStart,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: r < _matrixStores.length - 1
                                  ? BorderSide(color: t.borderSubtle)
                                  : BorderSide.none,
                            ),
                          ),
                          child: Text(
                            _matrixStores[r].storeName,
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
                  height: headerHeight + (_matrixStores.length * rowHeight),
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
                              for (final d in _matrixDates)
                                SizedBox(
                                  width: dateColWidth,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          d.length >= 10 ? d.substring(5) : d,
                                          style: AppText.mono.copyWith(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: t.textPrimary,
                                          ),
                                        ),
                                        if ((_matrixCampaignCounts[d] ?? 0) > 0) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            '${_matrixCampaignCounts[d]}',
                                            style: AppText.caption.copyWith(
                                              fontSize: 11.5,
                                              color: t.accent,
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
                        for (int r = 0; r < _matrixStores.length; r++)
                          Container(
                            height: rowHeight,
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: r < _matrixStores.length - 1
                                    ? BorderSide(color: t.borderSubtle)
                                    : BorderSide.none,
                              ),
                            ),
                            child: Row(
                              children: [
                                for (final d in _matrixDates)
                                  _buildMatrixCell(
                                    _matrixStores[r],
                                    d,
                                    _shiftLookup['${_matrixStores[r].id}_$d'] ?? const [],
                                    dateColWidth,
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
    String date,
    List<dynamic> shifts,
    double width,
    AppTokens t,
  ) {
    final shiftCount = shifts.length;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cellBg = shiftCount == 1
        ? t.accentSoft
        : (shiftCount == 2
            ? t.accent.withValues(alpha: isDark ? 0.32 : 0.20)
            : t.inkPrimary);
    final cellFg = shiftCount >= 3 ? t.onInkPrimary : t.accent;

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
                    _showMatrixCellSheet(store, date, shifts);
                  },
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 30),
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(
                      color: cellBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$shiftCount',
                      style: AppText.mono.copyWith(
                        fontSize: 12.5,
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

  void _showMatrixCellSheet(StoreModel store, String date, List<dynamic> shifts) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final t = ctx.tokens;
        return SafeArea(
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
                  '${store.emirate} · $date · ${shifts.length} shift${shifts.length == 1 ? '' : 's'}',
                  style: AppText.caption.copyWith(color: t.textMuted),
                ),
                const SizedBox(height: 14),
                AppCard.grouped(
                  children: [
                    for (final raw in shifts)
                      Padding(
                        padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                (raw is Map && raw['promoters'] is Map)
                                    ? (raw['promoters']['name']?.toString() ?? 'Staff')
                                    : 'Assigned staff',
                                style: AppText.bodyBold.copyWith(color: t.textPrimary),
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
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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
