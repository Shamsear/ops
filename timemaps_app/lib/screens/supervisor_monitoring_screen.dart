import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import '../widgets/widgets.dart';

class SupervisorMonitoringScreen extends StatefulWidget {
  const SupervisorMonitoringScreen({super.key});

  @override
  State<SupervisorMonitoringScreen> createState() => _SupervisorMonitoringScreenState();
}

class _SupervisorMonitoringScreenState extends State<SupervisorMonitoringScreen> {
  DateTime _selectedDate = DateTime.now();
  String _statusFilter = 'ALL'; // ALL, ATTENTION, COMPLETE
  bool _isLoading = true;
  bool _silentReloadQueued = false;
  String? _loadError;

  List<UserModel> _supervisors = [];
  List<LiveStoreHub> _liveStores = [];
  List<StoreDailyStatusModel> _dailyStatuses = [];
  List<EvaluationModel> _evaluations = [];
  List<LogisticsDropItem> _drops = [];
  List<LogisticsCollectionItem> _collections = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    ApiService.schedulesVersion.addListener(_queueSilentReload);
    ApiService.storesVersion.addListener(_queueSilentReload);
    ApiService.evaluationsVersion.addListener(_queueSilentReload);
    _loadData();
  }

  @override
  void dispose() {
    ApiService.schedulesVersion.removeListener(_queueSilentReload);
    ApiService.storesVersion.removeListener(_queueSilentReload);
    ApiService.evaluationsVersion.removeListener(_queueSilentReload);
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

  String get _dateIso => DateFormat('yyyy-MM-dd').format(_selectedDate);

  Future<void> _loadData({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    } else if (_loadError != null) {
      setState(() => _loadError = null);
    }
    try {
      final snap = await ApiService.getMonitoringSnapshot(date: _dateIso);
      if (!mounted) return;
      setState(() {
        _supervisors = snap['supervisors'] as List<UserModel>;
        _liveStores = snap['live_stores'] as List<LiveStoreHub>;
        _dailyStatuses = snap['daily_statuses'] as List<StoreDailyStatusModel>;
        _evaluations = snap['evaluations'] as List<EvaluationModel>;
        _drops = snap['drops'] as List<LogisticsDropItem>;
        _collections = snap['collections'] as List<LogisticsCollectionItem>;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (!silent) _loadError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (!silent) {
          _loadError = 'Unable to load supervisor monitoring data.';
        }
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = DateTime(picked.year, picked.month, picked.day));
      _loadData();
    }
  }

  Future<void> _call(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (clean.isEmpty) return;
    final uri = Uri.parse('tel:$clean');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _whatsApp(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.isEmpty) return;
    final uri = Uri.parse('https://wa.me/$clean');
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  List<_SupervisorReport> _buildReports() {
    final statusMap = <String, StoreDailyStatusModel>{
      for (final st in _dailyStatuses) '${st.projectId}_${st.storeId}': st,
    };
    final evalMap = <String, EvaluationModel>{};
    for (final ev in _evaluations) {
      evalMap.putIfAbsent('${ev.projectId}_${ev.storeId}_${ev.promoterId}', () => ev);
    }

    final byId = <int, UserModel>{for (final u in _supervisors) u.id: u};
    final supIds = <int>{...byId.keys};
    for (final s in _liveStores) {
      supIds.add(s.supervisorId);
    }

    final reports = <_SupervisorReport>[];
    for (final sid in supIds) {
      final user = byId[sid];
      final stores = _liveStores.where((s) => s.supervisorId == sid).toList();
      final name = user?.name ?? (stores.isNotEmpty ? stores.first.supervisorName : 'Supervisor #$sid');
      final phone = user?.phone ?? (stores.isNotEmpty ? stores.first.supervisorPhone : '');
      final drops = _drops.where((d) => d.supervisorName.toLowerCase() == name.toLowerCase()).toList();
      final cols = _collections.where((c) => c.supervisorName.toLowerCase() == name.toLowerCase()).toList();

      int storeProjTotal = 0;
      int storeProjLive = 0;
      int issueStores = 0;
      int shiftsTotal = 0;
      int reachedCount = 0;
      int auditsDone = 0;
      final completedEvals = <EvaluationModel>[];
      final pendingAudits = <({String storeName, String projectName, String promoterName, String phone})>[];
      final pendingTasks = <({String category, String title, String detail, bool urgent})>[];

      for (final s in stores) {
        for (final p in s.projects) {
          storeProjTotal++;
          final st = statusMap['${p.projectId}_${s.storeId}'];
          if (st?.isLive == true) {
            storeProjLive++;
          } else if (st?.status == 'ISSUE') {
            issueStores++;
            pendingTasks.add((
              category: 'Store issue',
              title: s.storeName,
              detail: '${p.projectName}${st?.notes?.isNotEmpty == true ? " · ${st!.notes}" : ""}',
              urgent: true,
            ));
          } else {
            pendingTasks.add((
              category: 'Store live pending',
              title: s.storeName,
              detail: p.projectName,
              urgent: false,
            ));
          }
          for (final sh in p.promoters) {
            shiftsTotal++;
            if (sh.promoterReached) {
              reachedCount++;
            } else {
              pendingTasks.add((
                category: 'Arrival pending',
                title: sh.promoterName,
                detail: '${s.storeName} · ${formatShiftRange(sh.startTime, sh.endTime)}',
                urgent: false,
              ));
            }
            final ev = evalMap['${p.projectId}_${s.storeId}_${sh.promoterId}'];
            if (ev != null) {
              auditsDone++;
              completedEvals.add(ev);
            } else {
              pendingAudits.add((
                storeName: s.storeName,
                projectName: p.projectName,
                promoterName: sh.promoterName,
                phone: sh.promoterPhone,
              ));
              pendingTasks.add((
                category: 'Audit required',
                title: sh.promoterName,
                detail: '${s.storeName} · ${p.projectName}',
                urgent: true,
              ));
            }
          }
        }
      }

      final pendingDrops = drops.where((d) => d.status != 'DELIVERED').toList();
      final pendingCols = cols.where((c) => c.status != 'COLLECTED').toList();
      for (final d in pendingDrops) {
        pendingTasks.add((
          category: 'Drop pending',
          title: d.storeName,
          detail: d.itemsManifest,
          urgent: false,
        ));
      }
      for (final c in pendingCols) {
        pendingTasks.add((
          category: 'Collection pending',
          title: c.storeName,
          detail: c.itemsToCollect,
          urgent: false,
        ));
      }

      reports.add(_SupervisorReport(
        supervisorId: sid,
        name: name,
        phone: phone,
        email: user?.email ?? '',
        stores: stores,
        statusMap: statusMap,
        evalMap: evalMap,
        completedEvals: completedEvals,
        pendingAudits: pendingAudits,
        pendingTasks: pendingTasks,
        storeProjTotal: storeProjTotal,
        storeProjLive: storeProjLive,
        issueStores: issueStores,
        shiftsTotal: shiftsTotal,
        reachedCount: reachedCount,
        auditsDone: auditsDone,
        pendingDropsCount: pendingDrops.length,
        pendingColsCount: pendingCols.length,
      ));
    }

    reports.sort((a, b) {
      final aHasWork = a.storeProjTotal > 0 || a.pendingTasks.isNotEmpty;
      final bHasWork = b.storeProjTotal > 0 || b.pendingTasks.isNotEmpty;
      if (aHasWork != bHasWork) return aHasWork ? -1 : 1;
      final taskCmp = b.pendingTasks.length.compareTo(a.pendingTasks.length);
      if (taskCmp != 0) return taskCmp;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return reports;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final reports = _buildReports();
    final activeReports = reports.where((r) => r.storeProjTotal > 0 || r.pendingTasks.isNotEmpty).toList();
    final totalStores = reports.fold<int>(0, (s, r) => s + r.storeProjTotal);
    final totalLive = reports.fold<int>(0, (s, r) => s + r.storeProjLive);
    final totalShifts = reports.fold<int>(0, (s, r) => s + r.shiftsTotal);
    final totalAudits = reports.fold<int>(0, (s, r) => s + r.auditsDone);
    final attentionCount = activeReports.where((r) => r.pendingTasks.isNotEmpty).length;

    final filtered = reports.where((r) {
      if (_statusFilter == 'ATTENTION') return r.pendingTasks.isNotEmpty;
      if (_statusFilter == 'COMPLETE') return r.storeProjTotal > 0 && r.pendingTasks.isEmpty;
      return true;
    }).toList();

    return AppScreenScaffold(
      bottomClearance: false,
      leading: const BackButton(),
      title: 'Supervisor Monitoring',
      subtitle: DateFormat('EEE, d MMM yyyy').format(_selectedDate),
      onRefresh: _loadData,
      actions: [
        IconButton(
          icon: Icon(Icons.calendar_month_outlined, size: 22, color: t.textPrimary),
          tooltip: 'Select date',
          onPressed: _pickDate,
        ),
        const OperatorHeaderButton(),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    tooltip: 'Previous day',
                    onPressed: () {
                      setState(() => _selectedDate = _selectedDate.subtract(const Duration(days: 1)));
                      _loadData();
                    },
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      child: Column(
                        children: [
                          Text(
                            DateFormat('d MMM yyyy').format(_selectedDate),
                            style: AppText.bodyBold.copyWith(color: t.textPrimary),
                          ),
                          Text(
                            DateFormat('EEEE').format(_selectedDate),
                            style: AppText.caption.copyWith(color: t.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    tooltip: 'Next day',
                    onPressed: () {
                      setState(() => _selectedDate = _selectedDate.add(const Duration(days: 1)));
                      _loadData();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: KpiStrip(
              items: [
                KpiStripItem(
                  label: 'Active sups',
                  value: '${activeReports.length}',
                  icon: Icons.supervisor_account_rounded,
                ),
                KpiStripItem(
                  label: 'Stores live',
                  value: '$totalLive/$totalStores',
                  valueColor: totalLive < totalStores ? t.warning : t.success,
                  icon: Icons.bolt_rounded,
                ),
                KpiStripItem(
                  label: 'Audits done',
                  value: '$totalAudits/$totalShifts',
                  valueColor: totalAudits < totalShifts ? t.danger : t.success,
                  icon: Icons.star_rounded,
                ),
                KpiStripItem(
                  label: 'Attention',
                  value: '$attentionCount',
                  valueColor: attentionCount > 0 ? t.danger : t.success,
                  icon: Icons.warning_amber_rounded,
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilterPill(
                  label: 'All (${reports.length})',
                  isSelected: _statusFilter == 'ALL',
                  onTap: () => setState(() => _statusFilter = 'ALL'),
                ),
                FilterPill(
                  label: 'Needs attention ($attentionCount)',
                  isSelected: _statusFilter == 'ATTENTION',
                  onTap: () => setState(() => _statusFilter = 'ATTENTION'),
                ),
                FilterPill(
                  label: 'Complete',
                  isSelected: _statusFilter == 'COMPLETE',
                  onTap: () => setState(() => _statusFilter = 'COMPLETE'),
                ),
              ],
            ),
          ),
        ),
        if (_isLoading)
          const SliverToBoxAdapter(child: AppSkeletonList(count: 4))
        else if (_loadError != null)
          SliverToBoxAdapter(
            child: EmptyState.error(message: _loadError!, onRetry: _loadData),
          )
        else if (filtered.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.verified_user_outlined,
              title: 'No supervisors match filter',
              description: 'Try switching date or clearing the status filter.',
            ),
          )
        else
          SliverList.separated(
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, idx) => _buildSupervisorCard(filtered[idx], t),
          ),
      ],
    );
  }

  Widget _buildSupervisorCard(_SupervisorReport r, AppTokens t) {
    final hasIssues = r.issueStores > 0;
    final hasPending = r.pendingTasks.isNotEmpty;
    final badgeVariant = hasIssues
        ? StatusVariant.danger
        : (hasPending
            ? StatusVariant.warning
            : (r.storeProjTotal > 0 ? StatusVariant.success : StatusVariant.neutral));
    final badgeLabel = hasIssues
        ? '${r.issueStores} issue${r.issueStores == 1 ? '' : 's'}'
        : (hasPending
            ? '${r.pendingTasks.length} pending'
            : (r.storeProjTotal > 0 ? 'All done' : 'No stores'));

    return AppCard(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _SupervisorDetailPage(
              report: r,
              dateLabel: DateFormat('EEE, d MMM yyyy').format(_selectedDate),
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InitialsAvatar(name: r.name, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.name,
                      style: AppText.title.copyWith(color: t.textPrimary),
                      softWrap: true,
                    ),
                    Text(
                      '${r.stores.length} store${r.stores.length == 1 ? '' : 's'} · ${r.shiftsTotal} promoter${r.shiftsTotal == 1 ? '' : 's'}',
                      style: AppText.caption.copyWith(color: t.textMuted),
                    ),
                    const SizedBox(height: 6),
                    StatusBadge(
                      label: badgeLabel,
                      variant: badgeVariant,
                      showDot: hasIssues || hasPending,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (r.storeProjTotal > 0) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                StatusBadge(
                  label: 'Reached ${r.reachedCount}/${r.shiftsTotal}',
                  variant: r.reachedCount < r.shiftsTotal ? StatusVariant.warning : StatusVariant.success,
                ),
                StatusBadge(
                  label: 'Live ${r.storeProjLive}/${r.storeProjTotal}',
                  variant: r.storeProjLive < r.storeProjTotal ? StatusVariant.warning : StatusVariant.success,
                ),
                StatusBadge(
                  label: 'Audits ${r.auditsDone}/${r.shiftsTotal}',
                  variant: r.auditsDone < r.shiftsTotal ? StatusVariant.danger : StatusVariant.success,
                ),
                if (r.pendingDropsCount + r.pendingColsCount > 0)
                  StatusBadge(
                    label: '${r.pendingDropsCount + r.pendingColsCount} logistics due',
                    variant: StatusVariant.info,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              if (r.phone.isNotEmpty) ...[
                Expanded(
                  child: AppButton.secondary(
                    label: 'Call',
                    icon: Icons.phone_rounded,
                    height: 40,
                    singleLine: true,
                    padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 8),
                    onPressed: () => _call(r.phone),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton.secondary(
                    label: 'Chat',
                    icon: Icons.chat_bubble_rounded,
                    height: 40,
                    singleLine: true,
                    padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 8),
                    onPressed: () => _whatsApp(r.phone),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: AppButton(
                  label: 'Details',
                  icon: Icons.chevron_right_rounded,
                  height: 40,
                  singleLine: true,
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 8),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _SupervisorDetailPage(
                          report: r,
                          dateLabel: DateFormat('EEE, d MMM yyyy').format(_selectedDate),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SupervisorReport {
  final int supervisorId;
  final String name;
  final String phone;
  final String email;
  final List<LiveStoreHub> stores;
  final Map<String, StoreDailyStatusModel> statusMap;
  final Map<String, EvaluationModel> evalMap;
  final List<EvaluationModel> completedEvals;
  final List<({String storeName, String projectName, String promoterName, String phone})> pendingAudits;
  final List<({String category, String title, String detail, bool urgent})> pendingTasks;
  final int storeProjTotal;
  final int storeProjLive;
  final int issueStores;
  final int shiftsTotal;
  final int reachedCount;
  final int auditsDone;
  final int pendingDropsCount;
  final int pendingColsCount;

  const _SupervisorReport({
    required this.supervisorId,
    required this.name,
    required this.phone,
    required this.email,
    required this.stores,
    required this.statusMap,
    required this.evalMap,
    required this.completedEvals,
    required this.pendingAudits,
    required this.pendingTasks,
    required this.storeProjTotal,
    required this.storeProjLive,
    required this.issueStores,
    required this.shiftsTotal,
    required this.reachedCount,
    required this.auditsDone,
    required this.pendingDropsCount,
    required this.pendingColsCount,
  });
}

class _SupervisorDetailPage extends StatefulWidget {
  final _SupervisorReport report;
  final String dateLabel;

  const _SupervisorDetailPage({required this.report, required this.dateLabel});

  @override
  State<_SupervisorDetailPage> createState() => _SupervisorDetailPageState();
}

class _SupervisorDetailPageState extends State<_SupervisorDetailPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _formatTimestamp(String? iso) {
    if (iso == null || iso.isEmpty) return 'Not yet';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    return DateFormat('HH:mm').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final r = widget.report;

    return AppScreenScaffold(
      bottomClearance: false,
      leading: const BackButton(),
      title: r.name,
      subtitle: widget.dateLabel,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (r.email.isNotEmpty || r.phone.isNotEmpty) ...[
                  AppCard.flat(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Supervisor login & contact', style: AppText.label.copyWith(color: t.textPrimary)),
                        const SizedBox(height: 4),
                        if (r.email.isNotEmpty)
                          Text(r.email, style: AppText.bodySmall.copyWith(color: t.textSecondary)),
                        if (r.phone.isNotEmpty)
                          Text(r.phone, style: AppText.mono.copyWith(fontSize: 12, color: t.textMuted)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: t.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    tabs: [
                      Tab(text: 'Stores (${r.stores.length})'),
                      Tab(text: 'Audits (${r.auditsDone}/${r.shiftsTotal})'),
                      Tab(text: 'Pending (${r.pendingTasks.length})'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_tabController.index == 0)
          SliverToBoxAdapter(child: _buildStoresTab(r, t))
        else if (_tabController.index == 1)
          SliverToBoxAdapter(child: _buildAuditsTab(r, t))
        else
          SliverToBoxAdapter(child: _buildPendingTab(r, t)),
      ],
    );
  }

  Widget _buildStoresTab(_SupervisorReport r, AppTokens t) {
    if (r.stores.isEmpty) {
      return const EmptyState(
        icon: Icons.storefront_outlined,
        title: 'No stores assigned',
        description: 'No scheduled stores for this supervisor on the selected date.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in r.stores) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(s.storeName, style: AppText.title.copyWith(color: t.textPrimary)),
                  Text(
                    '${s.retailer} · ${s.emirate}${s.branchCode != null ? " · Br ${s.branchCode}" : ""}',
                    style: AppText.caption.copyWith(color: t.textMuted),
                  ),
                  for (final p in s.projects) ...[
                    Builder(
                      builder: (_) {
                        final st = r.statusMap['${p.projectId}_${s.storeId}'];
                        return Container(
                          margin: const EdgeInsets.only(top: 10),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: t.surfaceSubtle,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      p.projectName,
                                      style: AppText.label.copyWith(color: t.accent),
                                    ),
                                  ),
                                  StatusBadge.fromStatus(st?.status ?? 'NOT_STARTED'),
                                ],
                              ),
                              if (st?.updatedAt != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Status updated ${_formatTimestamp(st!.updatedAt)}${st.notes?.isNotEmpty == true ? " · ${st.notes}" : ""}',
                                  style: AppText.caption.copyWith(color: t.textMuted),
                                ),
                              ],
                              const SizedBox(height: 8),
                              for (final sh in p.promoters) ...[
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              sh.promoterName,
                                              style: AppText.bodyBold.copyWith(color: t.textPrimary),
                                            ),
                                            Text(
                                              '${formatShiftRange(sh.startTime, sh.endTime)} · Check-in: ${sh.promoterReached ? _formatTimestamp(sh.reachedAt) : "Not reached"}',
                                              style: AppText.caption.copyWith(
                                                color: sh.promoterReached ? t.success : t.warning,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      StatusBadge(
                                        label: sh.promoterReached ? 'Reached' : 'Pending',
                                        variant: sh.promoterReached
                                            ? StatusVariant.success
                                            : StatusVariant.warning,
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
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAuditsTab(_SupervisorReport r, AppTokens t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Pending audits',
          subtitle: '${r.pendingAudits.length} missing',
          bottomGap: 8,
        ),
        if (r.pendingAudits.isEmpty)
          AppCard.flat(
            child: Text(
              'All assigned promoter audits are completed.',
              style: AppText.bodySmall.copyWith(color: t.success),
            ),
          )
        else
          ...r.pendingAudits.map((pa) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(pa.promoterName, style: AppText.bodyBold.copyWith(color: t.textPrimary)),
                            Text('${pa.storeName} · ${pa.projectName}',
                                style: AppText.caption.copyWith(color: t.textMuted)),
                          ],
                        ),
                      ),
                      const StatusBadge(label: 'Missing', variant: StatusVariant.danger, showDot: true),
                    ],
                  ),
                ),
              )),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Submitted audit reports',
          subtitle: '${r.completedEvals.length} completed',
          bottomGap: 8,
        ),
        if (r.completedEvals.isEmpty)
          AppCard.flat(
            child: Text(
              'No audit reports submitted yet for this date.',
              style: AppText.bodySmall.copyWith(color: t.textSecondary),
            ),
          )
        else
          ...r.completedEvals.map((ev) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ev.promoterName, style: AppText.bodyBold.copyWith(color: t.textPrimary)),
                                Text('${ev.storeName} · ${ev.projectName}',
                                    style: AppText.caption.copyWith(color: t.textMuted)),
                              ],
                            ),
                          ),
                          StatusBadge(
                            label: '${ev.overallRating.toStringAsFixed(1)}/5',
                            icon: Icons.star_rounded,
                            variant: ev.overallRating >= 4.0
                                ? StatusVariant.success
                                : StatusVariant.warning,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusBadge(label: 'Grooming ${ev.groomingScore}/5'),
                          StatusBadge(label: 'Pitch ${ev.pitchScore}/5'),
                          StatusBadge(label: 'Engage ${ev.engagementScore}/5'),
                          StatusBadge(label: 'Punctual ${ev.punctualityScore}/5'),
                        ],
                      ),
                      if (ev.feedbackNotes?.trim().isNotEmpty ?? false) ...[
                        const SizedBox(height: 8),
                        Text(
                          ev.feedbackNotes!.trim(),
                          style: AppText.bodySmall.copyWith(color: t.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
              )),
      ],
    );
  }

  Widget _buildPendingTab(_SupervisorReport r, AppTokens t) {
    if (r.pendingTasks.isEmpty) {
      return const EmptyState(
        icon: Icons.task_alt_rounded,
        title: 'Nothing pending',
        description: 'All store updates, arrivals, audits, and logistics are complete.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final task in r.pendingTasks)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(task.title, style: AppText.bodyBold.copyWith(color: t.textPrimary)),
                        Text(task.detail, style: AppText.caption.copyWith(color: t.textMuted)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(
                    label: task.category,
                    variant: task.urgent ? StatusVariant.danger : StatusVariant.warning,
                    showDot: task.urgent,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
