import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import '../widgets/widgets.dart';
import 'promoter_audit_page.dart';

class SupervisorHubScreen extends StatefulWidget {
  final UserModel supervisor;

  const SupervisorHubScreen({super.key, required this.supervisor});

  @override
  State<SupervisorHubScreen> createState() => _SupervisorHubScreenState();
}

class _SupervisorHubScreenState extends State<SupervisorHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  bool _calendarLoading = false;
  bool _silentReloadQueued = false;
  String? _loadError;
  List<LiveStoreHub> _myStores = [];
  List<LogisticsDropItem> _myDrops = [];
  List<LogisticsCollectionItem> _myCollections = [];
  Map<String, StoreDailyStatusModel> _dailyStatusByKey = {};
  Map<String, EvaluationModel> _todayAuditByKey = {};
  List<Map<String, dynamic>> _calendarAssignments = [];
  DateTime _selectedCalendarDate = DateTime.now();
  final Set<int> _pendingDropIds = {};
  final Set<int> _pendingCollectionIds = {};
  final Set<int> _pendingReachedScheduleIds = {};
  final Set<String> _pendingStatusKeys = {};
  final ImagePicker _picker = ImagePicker();

  String get _todayStr => DateFormat('yyyy-MM-dd').format(DateTime.now());

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedCalendarDate = DateTime(now.year, now.month, now.day);
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    ApiService.schedulesVersion.addListener(_queueSilentReload);
    ApiService.storesVersion.addListener(_queueSilentReload);
    ApiService.evaluationsVersion.addListener(_queueSilentReload);
    _loadSupervisorData();
    _loadCalendarData();
  }

  @override
  void dispose() {
    ApiService.schedulesVersion.removeListener(_queueSilentReload);
    ApiService.storesVersion.removeListener(_queueSilentReload);
    ApiService.evaluationsVersion.removeListener(_queueSilentReload);
    _tabController.dispose();
    super.dispose();
  }

  void _queueSilentReload() {
    if (!mounted || _silentReloadQueued) return;
    _silentReloadQueued = true;
    Future.microtask(() {
      _silentReloadQueued = false;
      if (mounted) {
        _loadSupervisorData(silent: true);
        _loadCalendarData(silent: true);
      }
    });
  }

  String _statusKey(int projectId, int storeId) => '${projectId}_$storeId';
  String _auditKey(int projectId, int storeId, int promoterId) =>
      '${projectId}_${storeId}_$promoterId';

  Future<void> _loadSupervisorData({bool silent = false}) async {
    if (!silent && _myStores.isEmpty && _myDrops.isEmpty && _myCollections.isEmpty) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    } else if (_loadError != null) {
      setState(() => _loadError = null);
    }
    try {
      final today = _todayStr;
      final isAdmin = widget.supervisor.role == 'OPS_ADMIN';
      final supFilter = isAdmin ? null : widget.supervisor.id;
      final results = await Future.wait([
        ApiService.getLiveDashboard(date: today),
        ApiService.getDrops(date: today, supervisorId: supFilter),
        ApiService.getCollections(date: today, supervisorId: supFilter),
        ApiService.getStoreDailyStatuses(date: today),
        ApiService.getEvaluationModels(
          visitDate: today,
          supervisorId: supFilter,
        ),
      ]);

      final dashData = results[0] as Map<String, dynamic>;
      final allStores = (dashData['live_stores'] as List<LiveStoreHub>?) ?? [];
      final filteredStores = allStores
          .where((s) => s.supervisorId == widget.supervisor.id || isAdmin)
          .toList();
      final statuses = results[3] as List<StoreDailyStatusModel>;
      final evals = results[4] as List<EvaluationModel>;

      final statusMap = <String, StoreDailyStatusModel>{
        for (final st in statuses) _statusKey(st.projectId, st.storeId): st,
      };
      final evalMap = <String, EvaluationModel>{};
      for (final ev in evals) {
        evalMap.putIfAbsent(_auditKey(ev.projectId, ev.storeId, ev.promoterId), () => ev);
      }

      if (!mounted) return;
      setState(() {
        _myStores = filteredStores;
        _myDrops = results[1] as List<LogisticsDropItem>;
        _myCollections = results[2] as List<LogisticsCollectionItem>;
        _dailyStatusByKey = statusMap;
        _todayAuditByKey = evalMap;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (!silent || (_myStores.isEmpty && _myDrops.isEmpty && _myCollections.isEmpty)) {
          _loadError = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (!silent || (_myStores.isEmpty && _myDrops.isEmpty && _myCollections.isEmpty)) {
          _loadError = 'Unable to load field hub data. Check connection and retry.';
        }
      });
    }
  }

  Future<void> _loadCalendarData({bool silent = false}) async {
    if (!silent) setState(() => _calendarLoading = true);
    try {
      final now = DateTime.now();
      final start = DateFormat('yyyy-MM-dd').format(now.subtract(const Duration(days: 14)));
      final end = DateFormat('yyyy-MM-dd').format(now.add(const Duration(days: 30)));
      final rows = await ApiService.getSupervisorAssignments(
        supervisorId: widget.supervisor.id,
        startDate: start,
        endDate: end,
      );
      if (!mounted) return;
      setState(() {
        _calendarAssignments = rows;
        _calendarLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _calendarLoading = false);
    }
  }

  Future<void> _togglePromoterReached(LivePromoterShift shift) async {
    final target = !shift.promoterReached;
    setState(() => _pendingReachedScheduleIds.add(shift.scheduleId));
    final ok = await ApiService.markPromoterReached(
      scheduleId: shift.scheduleId,
      reached: target,
      reachedBy: widget.supervisor.id,
    );
    if (!mounted) return;
    setState(() => _pendingReachedScheduleIds.remove(shift.scheduleId));
    if (ok) {
      AppHaptics.confirm();
      _showSnack(
        target
            ? '${shift.promoterName} marked reached store.'
            : '${shift.promoterName} arrival unmarked.',
      );
    } else {
      _showSnack('Could not update promoter arrival.', isError: true);
    }
  }

  Future<void> _setStoreStatus({
    required int projectId,
    required int storeId,
    required String storeName,
    required String status,
  }) async {
    String? notes;
    if (status == 'ISSUE') {
      notes = await _promptIssueNote(storeName);
      if (notes == null) return;
    }
    final key = _statusKey(projectId, storeId);
    setState(() => _pendingStatusKeys.add(key));
    final updated = await ApiService.upsertStoreDailyStatus(
      projectId: projectId,
      storeId: storeId,
      shiftDate: _todayStr,
      status: status,
      notes: notes,
      updatedBy: widget.supervisor.id,
    );
    if (!mounted) return;
    setState(() => _pendingStatusKeys.remove(key));
    if (updated != null) {
      AppHaptics.confirm();
      setState(() => _dailyStatusByKey[key] = updated);
      _showSnack(
        status == 'LIVE'
            ? '$storeName marked live & operational.'
            : (status == 'ISSUE'
                ? '$storeName flagged with issue.'
                : '$storeName reset to not started.'),
      );
    } else {
      _showSnack('Could not update store status.', isError: true);
    }
  }

  Future<String?> _promptIssueNote(String storeName) async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report store issue'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(storeName, style: AppText.caption.copyWith(color: ctx.tokens.textMuted)),
            const SizedBox(height: 10),
            AppTextField(
              controller: ctrl,
              label: 'What happened?',
              hint: 'e.g. Stand delayed, mall gate pass issue',
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim().isEmpty ? 'Issue reported' : ctrl.text.trim()),
            child: const Text('Save issue'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return res;
  }

  Future<void> _openAudit({
    required LiveStoreHub store,
    required LiveProjectStore proj,
    required LivePromoterShift shift,
  }) async {
    final res = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PromoterAuditPage(
          promoterId: shift.promoterId,
          promoterName: shift.promoterName,
          promoterPhone: shift.promoterPhone,
          projectId: proj.projectId,
          storeId: store.storeId,
          storeName: store.storeName,
        ),
      ),
    );
    if (res == true && mounted) {
      await _loadSupervisorData(silent: true);
    }
  }

  Future<void> _makeCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleanPhone.isEmpty) {
      _showSnack('No phone number available.');
      return;
    }
    final uri = Uri.parse('tel:$cleanPhone');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        _showSnack('Unable to place call to $phone.');
      }
    } catch (_) {
      _showSnack('Unable to place call to $phone.', isError: true);
    }
  }

  Future<void> _openWhatsApp(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.isEmpty) {
      _showSnack('No WhatsApp number available.');
      return;
    }
    final uri = Uri.parse('https://wa.me/$cleanPhone');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _showSnack('Unable to open WhatsApp for $phone.');
      }
    } catch (_) {
      _showSnack('Unable to open WhatsApp for $phone.', isError: true);
    }
  }

  Future<void> _captureStandPhoto(LiveStoreHub store) async {
    try {
      XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 85,
      );
      photo ??= await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (photo != null && mounted) {
        _showSnack('Photo saved locally for ${store.storeName}. Cloud upload is not yet enabled.');
      }
    } catch (_) {
      if (mounted) _showSnack('Camera unavailable on this device.', isError: true);
    }
  }

  Future<void> _confirmMarkDropDelivered(LogisticsDropItem drop) async {
    final ok = await _confirmDialog(
      title: 'Confirm drop delivery?',
      body: 'Mark POSM drop-off at ${drop.storeName} as delivered.',
      confirmLabel: 'Mark delivered',
    );
    if (!ok || !mounted) return;

    setState(() => _pendingDropIds.add(drop.id));
    final success = await ApiService.updateDropStatus(drop.id, 'DELIVERED');
    if (!mounted) return;
    setState(() => _pendingDropIds.remove(drop.id));

    if (success) {
      AppHaptics.confirm();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Drop delivered to ${drop.storeName}.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              final reverted = await ApiService.updateDropStatus(drop.id, 'PENDING');
              if (mounted && !reverted) {
                _showSnack('Could not undo drop update.', isError: true);
              }
            },
          ),
        ),
      );
    } else {
      _showSnack('Could not update drop status. Please try again.', isError: true);
    }
  }

  Future<void> _confirmMarkCollectionComplete(LogisticsCollectionItem col) async {
    final ok = await _confirmDialog(
      title: 'Confirm stand retrieval?',
      body: 'Mark return collection from ${col.storeName} as collected.',
      confirmLabel: 'Mark collected',
    );
    if (!ok || !mounted) return;

    setState(() => _pendingCollectionIds.add(col.id));
    final success = await ApiService.updateCollectionStatus(col.id, 'COLLECTED');
    if (!mounted) return;
    setState(() => _pendingCollectionIds.remove(col.id));

    if (success) {
      AppHaptics.confirm();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Collection retrieved from ${col.storeName}.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              final reverted = await ApiService.updateCollectionStatus(col.id, 'PENDING');
              if (mounted && !reverted) {
                _showSnack('Could not undo collection update.', isError: true);
              }
            },
          ),
        ),
      );
    } else {
      _showSnack('Could not update collection status. Please try again.', isError: true);
    }
  }

  Future<bool> _confirmDialog({
    required String title,
    required String body,
    required String confirmLabel,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(confirmLabel)),
        ],
      ),
    );
    return res == true;
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? context.tokens.danger : context.tokens.inkPrimary,
        content: Text(
          msg,
          style: AppText.bodySmall.copyWith(
            color: isError ? context.tokens.onAccent : context.tokens.onInkPrimary,
          ),
        ),
      ),
    );
  }

  String _formatReachedTime(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    return DateFormat('HH:mm').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    int totalShifts = 0;
    int reachedShifts = 0;
    int completedAudits = 0;
    int totalStoreProjSlots = 0;
    int liveStoreProjSlots = 0;

    final pendingAudits = <({LiveStoreHub store, LiveProjectStore proj, LivePromoterShift shift})>[];
    final pendingArrivals = <({LiveStoreHub store, LiveProjectStore proj, LivePromoterShift shift})>[];
    final pendingStoreLive = <({LiveStoreHub store, LiveProjectStore proj, StoreDailyStatusModel? status})>[];

    for (final s in _myStores) {
      for (final p in s.projects) {
        totalStoreProjSlots++;
        final st = _dailyStatusByKey[_statusKey(p.projectId, s.storeId)];
        if (st?.isLive == true) {
          liveStoreProjSlots++;
        } else {
          pendingStoreLive.add((store: s, proj: p, status: st));
        }
        for (final sh in p.promoters) {
          totalShifts++;
          if (sh.promoterReached) {
            reachedShifts++;
          } else {
            pendingArrivals.add((store: s, proj: p, shift: sh));
          }
          if (_todayAuditByKey.containsKey(_auditKey(p.projectId, s.storeId, sh.promoterId))) {
            completedAudits++;
          } else {
            pendingAudits.add((store: s, proj: p, shift: sh));
          }
        }
      }
    }

    final pendingDrops = _myDrops.where((d) => d.status != 'DELIVERED').toList();
    final pendingCols = _myCollections.where((c) => c.status != 'COLLECTED').toList();
    final totalPendingCount = pendingAudits.length +
        pendingArrivals.length +
        pendingStoreLive.length +
        pendingDrops.length +
        pendingCols.length;

    return AppScreenScaffold(
      title: 'Field Hub',
      subtitle: DateFormat('EEE, d MMM').format(DateTime.now()),
      onRefresh: () async {
        await Future.wait([
          _loadSupervisorData(),
          _loadCalendarData(silent: true),
        ]);
      },
      actions: [
        const OperatorHeaderButton(),
        IconButton(
          icon: Icon(Icons.logout_rounded, size: 20, color: t.textSecondary),
          tooltip: 'Sign out',
          onPressed: () => confirmAndSignOut(context),
        ),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  child: Row(
                    children: [
                      InitialsAvatar(name: widget.supervisor.name, size: 46),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.supervisor.name,
                              style: AppText.title.copyWith(color: t.textPrimary),
                              softWrap: true,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatRoleLabel(widget.supervisor.role),
                              style: AppText.caption.copyWith(color: t.textMuted),
                            ),
                          ],
                        ),
                      ),
                      const StatusBadge(
                        label: 'On duty',
                        variant: StatusVariant.success,
                        showDot: true,
                        livePulse: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                KpiStrip(
                  items: [
                    KpiStripItem(
                      label: 'Reached',
                      value: '$reachedShifts/$totalShifts',
                      valueColor: reachedShifts < totalShifts ? t.warning : t.success,
                    ),
                    KpiStripItem(
                      label: 'Stores live',
                      value: '$liveStoreProjSlots/$totalStoreProjSlots',
                      valueColor: liveStoreProjSlots < totalStoreProjSlots ? t.warning : t.success,
                    ),
                    KpiStripItem(
                      label: 'Audits',
                      value: '$completedAudits/$totalShifts',
                      valueColor: completedAudits < totalShifts ? t.danger : t.success,
                    ),
                    KpiStripItem(
                      label: 'Pending',
                      value: '$totalPendingCount',
                      valueColor: totalPendingCount > 0 ? t.warning : t.success,
                      onTap: () => _tabController.animateTo(0),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: t.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    tabs: [
                      Tab(text: 'Pending ($totalPendingCount)'),
                      Tab(text: 'Stores (${_myStores.length})'),
                      const Tab(text: 'Calendar'),
                      Tab(text: 'Logistics (${_myDrops.length + _myCollections.length})'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_isLoading)
          const SliverToBoxAdapter(child: AppSkeletonList(count: 3))
        else if (_loadError != null)
          SliverToBoxAdapter(
            child: EmptyState.error(message: _loadError!, onRetry: _loadSupervisorData),
          )
        else if (_tabController.index == 0)
          SliverToBoxAdapter(
            child: _buildPendingTasksTab(
              pendingAudits: pendingAudits,
              pendingArrivals: pendingArrivals,
              pendingStoreLive: pendingStoreLive,
              pendingDrops: pendingDrops,
              pendingCols: pendingCols,
              t: t,
            ),
          )
        else if (_tabController.index == 1)
          ..._buildStoresSlivers(t)
        else if (_tabController.index == 2)
          SliverToBoxAdapter(child: _buildCalendarTab(t))
        else
          SliverToBoxAdapter(child: _buildLogisticsTab(t)),
      ],
    );
  }

  Widget _buildPendingTasksTab({
    required List<({LiveStoreHub store, LiveProjectStore proj, LivePromoterShift shift})>
        pendingAudits,
    required List<({LiveStoreHub store, LiveProjectStore proj, LivePromoterShift shift})>
        pendingArrivals,
    required List<({LiveStoreHub store, LiveProjectStore proj, StoreDailyStatusModel? status})>
        pendingStoreLive,
    required List<LogisticsDropItem> pendingDrops,
    required List<LogisticsCollectionItem> pendingCols,
    required AppTokens t,
  }) {
    if (pendingAudits.isEmpty &&
        pendingArrivals.isEmpty &&
        pendingStoreLive.isEmpty &&
        pendingDrops.isEmpty &&
        pendingCols.isEmpty) {
      return const EmptyState(
        icon: Icons.task_alt_rounded,
        title: 'All daily tasks completed',
        description: 'Every promoter arrival, store status, audit, and dispatch is updated.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pendingAudits.isNotEmpty) ...[
          SectionHeader(
            title: 'Mandatory promoter audits',
            subtitle: '${pendingAudits.length} required today',
            bottomGap: 8,
            trailing: const StatusBadge(
              label: 'Required',
              variant: StatusVariant.danger,
              showDot: true,
            ),
          ),
          ...pendingAudits.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconBox(icon: Icons.star_outline_rounded, color: t.danger, size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.shift.promoterName,
                                  style: AppText.bodyBold.copyWith(color: t.textPrimary),
                                  softWrap: true,
                                ),
                                Text(
                                  '${item.store.storeName} · ${item.proj.projectName}',
                                  style: AppText.caption.copyWith(color: t.textMuted),
                                  softWrap: true,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      AppButton(
                        label: 'Complete mandatory audit',
                        icon: Icons.star_rounded,
                        height: 44,
                        singleLine: true,
                        onPressed: () => _openAudit(
                          store: item.store,
                          proj: item.proj,
                          shift: item.shift,
                        ),
                      ),
                    ],
                  ),
                ),
              )),
          const SizedBox(height: 14),
        ],
        if (pendingArrivals.isNotEmpty) ...[
          SectionHeader(
            title: 'Promoter arrival checks',
            subtitle: '${pendingArrivals.length} not yet marked reached',
            bottomGap: 8,
          ),
          ...pendingArrivals.map((item) {
            final busy = _pendingReachedScheduleIds.contains(item.shift.scheduleId);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      item.shift.promoterName,
                      style: AppText.bodyBold.copyWith(color: t.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.store.storeName} · ${formatShiftRange(item.shift.startTime, item.shift.endTime)}',
                      style: AppText.caption.copyWith(color: t.textMuted),
                    ),
                    const SizedBox(height: 10),
                    AppButton.secondary(
                      label: busy ? 'Saving...' : 'Mark reached store',
                      icon: Icons.where_to_vote_rounded,
                      height: 44,
                      singleLine: true,
                      loading: busy,
                      onPressed: busy ? null : () => _togglePromoterReached(item.shift),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 14),
        ],
        if (pendingStoreLive.isNotEmpty) ...[
          SectionHeader(
            title: 'Store live status pending',
            subtitle: '${pendingStoreLive.length} store updates owed',
            bottomGap: 8,
          ),
          ...pendingStoreLive.map((item) {
            final key = _statusKey(item.proj.projectId, item.store.storeId);
            final busy = _pendingStatusKeys.contains(key);
            final hasIssue = item.status?.status == 'ISSUE';
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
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
                              Text(
                                item.store.storeName,
                                style: AppText.bodyBold.copyWith(color: t.textPrimary),
                              ),
                              Text(
                                item.proj.projectName,
                                style: AppText.caption.copyWith(color: t.textMuted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge.fromStatus(hasIssue ? 'ISSUE' : 'NOT_STARTED'),
                      ],
                    ),
                    if (hasIssue && (item.status?.notes?.isNotEmpty ?? false)) ...[
                      const SizedBox(height: 6),
                      Text(
                        item.status!.notes!,
                        style: AppText.caption.copyWith(color: t.danger),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'Mark live',
                            icon: Icons.bolt_rounded,
                            height: 44,
                            singleLine: true,
                            loading: busy,
                            onPressed: busy
                                ? null
                                : () => _setStoreStatus(
                                      projectId: item.proj.projectId,
                                      storeId: item.store.storeId,
                                      storeName: item.store.storeName,
                                      status: 'LIVE',
                                    ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AppButton.secondary(
                            label: 'Issue',
                            icon: Icons.warning_amber_rounded,
                            height: 44,
                            singleLine: true,
                            onPressed: busy
                                ? null
                                : () => _setStoreStatus(
                                      projectId: item.proj.projectId,
                                      storeId: item.store.storeId,
                                      storeName: item.store.storeName,
                                      status: 'ISSUE',
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 14),
        ],
        if (pendingDrops.isNotEmpty || pendingCols.isNotEmpty) ...[
          SectionHeader(
            title: 'Logistics pending',
            subtitle: '${pendingDrops.length} drops · ${pendingCols.length} collections',
            bottomGap: 8,
          ),
          ...pendingDrops.map((d) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Drop · ${d.storeName}',
                          style: AppText.bodyBold.copyWith(color: t.textPrimary)),
                      Text(d.itemsManifest, style: AppText.caption.copyWith(color: t.textMuted)),
                      const SizedBox(height: 8),
                      AppButton.secondary(
                        label: 'Confirm delivery',
                        icon: Icons.check_circle_outline_rounded,
                        height: 42,
                        singleLine: true,
                        onPressed: () => _confirmMarkDropDelivered(d),
                      ),
                    ],
                  ),
                ),
              )),
          ...pendingCols.map((c) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Collection · ${c.storeName}',
                          style: AppText.bodyBold.copyWith(color: t.textPrimary)),
                      Text(c.itemsToCollect, style: AppText.caption.copyWith(color: t.textMuted)),
                      const SizedBox(height: 8),
                      AppButton.secondary(
                        label: 'Mark collected',
                        icon: Icons.inventory_2_outlined,
                        height: 42,
                        singleLine: true,
                        onPressed: () => _confirmMarkCollectionComplete(c),
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ],
    );
  }

  Widget _buildCalendarTab(AppTokens t) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = List.generate(45, (i) => today.add(Duration(days: i - 14)));
    final selectedIso = DateFormat('yyyy-MM-dd').format(_selectedCalendarDate);

    final byDate = <String, List<Map<String, dynamic>>>{};
    for (final row in _calendarAssignments) {
      final rawD = row['shift_date']?.toString() ?? '';
      final dStr = rawD.contains('T') ? rawD.split('T').first : rawD;
      if (dStr.isEmpty) continue;
      byDate.putIfAbsent(dStr, () => []).add(row);
    }
    final selectedRows = byDate[selectedIso] ?? const [];
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final stripHeight = 82.0 + (textScale > 1.0 ? (textScale - 1.0) * 68.0 : 0.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: DateFormat('MMMM yyyy').format(_selectedCalendarDate),
          subtitle: 'Assigned stores across dates',
          bottomGap: 8,
        ),
        SizedBox(
          height: stripHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final d = days[idx];
              final iso = DateFormat('yyyy-MM-dd').format(d);
              final isSelected = iso == selectedIso;
              final count = byDate[iso]?.map((r) => r['store_id']).toSet().length ?? 0;
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  AppHaptics.tick();
                  setState(() => _selectedCalendarDate = d);
                },
                child: AnimatedContainer(
                  duration: AppMotion.duration(context, AppMotion.quick),
                  width: 58,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  decoration: BoxDecoration(
                    color: isSelected ? t.inkPrimary : t.surface,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: isSelected ? const [] : t.cardShadow,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('E').format(d),
                        style: AppText.caption.copyWith(
                          color: isSelected
                              ? t.onInkPrimary.withValues(alpha: 0.72)
                              : t.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${d.day}',
                        style: AppText.bodyBold.copyWith(
                          fontSize: 16,
                          color: isSelected ? t.onInkPrimary : t.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      if (count > 0)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$count st',
                            maxLines: 1,
                            style: AppText.caption.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? t.onInkPrimary.withValues(alpha: 0.9)
                                  : t.accent,
                            ),
                          ),
                        )
                      else
                        const SizedBox(height: 14),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        if (_calendarLoading)
          const AppSkeletonList(count: 2)
        else if (selectedRows.isEmpty)
          EmptyState(
            icon: Icons.event_available_outlined,
            title: 'No stores assigned',
            description: 'No shifts assigned to you on ${DateFormat('EEE, d MMM').format(_selectedCalendarDate)}.',
          )
        else ...[
          for (final row in selectedRows) ...[
            Builder(
              builder: (_) {
                final storeMap = row['stores'] is Map ? row['stores'] as Map : const {};
                final projMap = row['projects'] is Map ? row['projects'] as Map : const {};
                final promMap = row['promoters'] is Map ? row['promoters'] as Map : const {};
                final reached = row['promoter_reached'] == true;
                final storeName = storeMap['store_name']?.toString() ?? 'Store';
                final projName = projMap['name']?.toString() ?? 'Campaign';
                final promName = promMap['name']?.toString() ?? 'Promoter';
                final emirate = storeMap['emirate']?.toString() ?? '';
                final timeStr = formatShiftRange(
                  row['start_time']?.toString() ?? '',
                  row['end_time']?.toString() ?? '',
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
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
                                  Text(
                                    storeName,
                                    style: AppText.bodyBold.copyWith(color: t.textPrimary),
                                    softWrap: true,
                                  ),
                                  Text(
                                    '$projName${emirate.isNotEmpty ? " · $emirate" : ""}',
                                    style: AppText.caption.copyWith(color: t.textMuted),
                                    softWrap: true,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(
                              label: reached ? 'Reached' : 'Scheduled',
                              variant: reached ? StatusVariant.success : StatusVariant.info,
                              showDot: reached,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(promName, style: AppText.bodySmall.copyWith(color: t.textPrimary)),
                            Text(timeStr, style: AppText.mono.copyWith(fontSize: 12, color: t.textMuted)),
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

  List<Widget> _buildStoresSlivers(AppTokens t) {
    if (_myStores.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.storefront_outlined,
            title: 'No stores assigned today',
            description: 'Assigned inspections will appear here once scheduled.',
          ),
        ),
      ];
    }

    return [
      SliverList.separated(
        itemCount: _myStores.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (ctx, i) => _buildSupervisorStoreCard(_myStores[i], t),
      ),
    ];
  }

  Widget _buildLogisticsTab(AppTokens t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'POSM drop-offs',
          subtitle: '${_myDrops.length} scheduled today',
          bottomGap: 10,
        ),
        if (_myDrops.isEmpty)
          AppCard.flat(
            child: Text(
              'No drop-offs assigned today.',
              style: AppText.bodySmall.copyWith(color: t.textSecondary),
            ),
          )
        else
          ..._myDrops.map((drop) {
            final isDelivered = drop.status == 'DELIVERED';
            final isPending = _pendingDropIds.contains(drop.id);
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
                              Text(
                                drop.storeName,
                                style: AppText.title.copyWith(color: t.textPrimary),
                                softWrap: true,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${drop.projectName} · ${drop.scheduledDate}',
                                style: AppText.caption.copyWith(color: t.textMuted),
                                softWrap: true,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge.fromStatus(drop.status),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      drop.itemsManifest.isNotEmpty
                          ? drop.itemsManifest
                          : 'Standard display stand',
                      style: AppText.bodySmall.copyWith(color: t.textSecondary),
                    ),
                    if (!isDelivered) ...[
                      const SizedBox(height: 14),
                      AppButton(
                        label: isPending ? 'Updating...' : 'Confirm delivery',
                        icon: Icons.check_circle_rounded,
                        loading: isPending,
                        onPressed: isPending ? null : () => _confirmMarkDropDelivered(drop),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: AppSpacing.sectionGap),
        SectionHeader(
          title: 'Return collections',
          subtitle: '${_myCollections.length} scheduled today',
          bottomGap: 10,
        ),
        if (_myCollections.isEmpty)
          AppCard.flat(
            child: Text(
              'No return collections assigned today.',
              style: AppText.bodySmall.copyWith(color: t.textSecondary),
            ),
          )
        else
          ..._myCollections.map((col) {
            final isCollected = col.status == 'COLLECTED';
            final isPending = _pendingCollectionIds.contains(col.id);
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
                              Text(
                                col.storeName,
                                style: AppText.title.copyWith(color: t.textPrimary),
                                softWrap: true,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${col.projectName} · ${col.scheduledDate}',
                                style: AppText.caption.copyWith(color: t.textMuted),
                                softWrap: true,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge.fromStatus(col.status),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      col.itemsToCollect.isNotEmpty ? col.itemsToCollect : 'Full stand teardown',
                      style: AppText.bodySmall.copyWith(color: t.textSecondary),
                    ),
                    if (!isCollected) ...[
                      const SizedBox(height: 14),
                      AppButton.secondary(
                        label: isPending ? 'Updating...' : 'Mark collected',
                        icon: Icons.inventory_2_rounded,
                        loading: isPending,
                        onPressed: isPending ? null : () => _confirmMarkCollectionComplete(col),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildSupervisorStoreCard(LiveStoreHub store, AppTokens t) {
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
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Tooltip(
                  message: 'Capture stand photo',
                  child: AppButton.secondary(
                    label: 'Photo',
                    icon: Icons.camera_alt_rounded,
                    height: 44,
                    singleLine: true,
                    padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 10),
                    onPressed: () => _captureStandPhoto(store),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Tooltip(
                  message: (store.storeContactPhone?.trim().isNotEmpty ?? false)
                      ? 'Call store'
                      : 'Call supervisor',
                  child: AppButton.secondary(
                    label: 'Call',
                    icon: Icons.phone_rounded,
                    height: 44,
                    singleLine: true,
                    padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 10),
                    onPressed: () => _makeCall(
                      (store.storeContactPhone?.trim().isNotEmpty ?? false)
                          ? store.storeContactPhone!
                          : store.supervisorPhone,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Tooltip(
                  message: (store.storeContactPhone?.trim().isNotEmpty ?? false)
                      ? 'WhatsApp store'
                      : 'WhatsApp supervisor',
                  child: AppButton.secondary(
                    label: 'Chat',
                    icon: Icons.chat_bubble_rounded,
                    height: 44,
                    singleLine: true,
                    padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 10),
                    onPressed: () => _openWhatsApp(
                      (store.storeContactPhone?.trim().isNotEmpty ?? false)
                          ? store.storeContactPhone!
                          : store.supervisorPhone,
                    ),
                  ),
                ),
              ),
            ],
          ),
          for (final proj in store.projects) ...[
            Builder(
              builder: (_) {
                final stKey = _statusKey(proj.projectId, store.storeId);
                final st = _dailyStatusByKey[stKey];
                final statusStr = st?.status ?? 'NOT_STARTED';
                final statusBusy = _pendingStatusKeys.contains(stKey);
                return Container(
                  margin: const EdgeInsets.only(top: 12),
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
                              proj.projectName,
                              style: AppText.label.copyWith(color: t.accent),
                              softWrap: true,
                            ),
                          ),
                          const SizedBox(width: 6),
                          StatusBadge.fromStatus(statusStr),
                        ],
                      ),
                      if (st?.notes?.isNotEmpty ?? false) ...[
                        const SizedBox(height: 4),
                        Text(
                          st!.notes!,
                          style: AppText.caption.copyWith(
                            color: statusStr == 'ISSUE' ? t.danger : t.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: st?.isLive == true ? 'Live' : 'Mark live',
                              icon: Icons.bolt_rounded,
                              height: 40,
                              singleLine: true,
                              loading: statusBusy && st?.isLive != true,
                              padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 8),
                              onPressed: statusBusy
                                  ? null
                                  : () => _setStoreStatus(
                                        projectId: proj.projectId,
                                        storeId: store.storeId,
                                        storeName: store.storeName,
                                        status: st?.isLive == true ? 'NOT_STARTED' : 'LIVE',
                                      ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: AppButton.secondary(
                              label: 'Issue',
                              icon: Icons.warning_amber_rounded,
                              height: 40,
                              singleLine: true,
                              padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 8),
                              onPressed: statusBusy
                                  ? null
                                  : () => _setStoreStatus(
                                        projectId: proj.projectId,
                                        storeId: store.storeId,
                                        storeName: store.storeName,
                                        status: 'ISSUE',
                                      ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Divider(height: 1, color: t.borderSubtle),
                      const SizedBox(height: 10),
                      for (final p in proj.promoters) ...[
                        Builder(
                          builder: (_) {
                            final reachedBusy =
                                _pendingReachedScheduleIds.contains(p.scheduleId);
                            final eval = _todayAuditByKey[
                                _auditKey(proj.projectId, store.storeId, p.promoterId)];
                            final breakLabel = formatBreakTimings(p.breakTimings);
                            final reachedTime = _formatReachedTime(p.reachedAt);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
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
                                            Text(
                                              p.promoterName,
                                              style: AppText.bodyBold
                                                  .copyWith(color: t.textPrimary),
                                              softWrap: true,
                                            ),
                                            Text(
                                              formatShiftRange(p.startTime, p.endTime),
                                              style: AppText.mono
                                                  .copyWith(fontSize: 12, color: t.textMuted),
                                            ),
                                            if (breakLabel != null)
                                              Text(
                                                'Break $breakLabel',
                                                style: AppText.mono
                                                    .copyWith(fontSize: 11.5, color: t.textMuted),
                                              ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      StatusBadge(
                                        label: eval != null
                                            ? '${eval.overallRating.toStringAsFixed(1)}/5'
                                            : 'Audit due',
                                        icon: eval != null ? Icons.star_rounded : null,
                                        variant: eval != null
                                            ? StatusVariant.success
                                            : StatusVariant.danger,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: AppButton.secondary(
                                          label: p.promoterReached
                                              ? (reachedTime.isNotEmpty
                                                  ? 'Reached $reachedTime'
                                                  : 'Reached')
                                              : 'Reached?',
                                          icon: p.promoterReached
                                              ? Icons.check_circle_rounded
                                              : Icons.where_to_vote_outlined,
                                          height: 40,
                                          singleLine: true,
                                          loading: reachedBusy,
                                          padding: const EdgeInsetsDirectional.symmetric(
                                            horizontal: 8,
                                            vertical: 8,
                                          ),
                                          onPressed: reachedBusy
                                              ? null
                                              : () => _togglePromoterReached(p),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: AppButton.secondary(
                                          label: eval != null ? 'Re-audit' : 'Audit',
                                          icon: Icons.star_rounded,
                                          height: 40,
                                          singleLine: true,
                                          padding: const EdgeInsetsDirectional.symmetric(
                                            horizontal: 8,
                                            vertical: 8,
                                          ),
                                          onPressed: () => _openAudit(
                                            store: store,
                                            proj: proj,
                                            shift: p,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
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
    );
  }
}
