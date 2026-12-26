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
  String? _loadError;
  List<LiveStoreHub> _myStores = [];
  List<LogisticsDropItem> _myDrops = [];
  List<LogisticsCollectionItem> _myCollections = [];
  final Set<int> _pendingDropIds = {};
  final Set<int> _pendingCollectionIds = {};
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    ApiService.schedulesVersion.addListener(_onExternalDataChanged);
    ApiService.storesVersion.addListener(_onExternalDataChanged);
    _loadSupervisorData();
  }

  @override
  void dispose() {
    ApiService.schedulesVersion.removeListener(_onExternalDataChanged);
    ApiService.storesVersion.removeListener(_onExternalDataChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onExternalDataChanged() {
    if (mounted) _loadSupervisorData(silent: true);
  }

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
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final supFilter = widget.supervisor.role == 'OPS_ADMIN' ? null : widget.supervisor.id;
      final results = await Future.wait([
        ApiService.getLiveDashboard(date: today),
        ApiService.getDrops(date: today, supervisorId: supFilter),
        ApiService.getCollections(date: today, supervisorId: supFilter),
      ]);

      final dashData = results[0] as Map<String, dynamic>;
      final allStores = (dashData['live_stores'] as List<LiveStoreHub>?) ?? [];
      final filteredStores = allStores
          .where((s) =>
              s.supervisorId == widget.supervisor.id || widget.supervisor.role == 'OPS_ADMIN')
          .toList();

      if (!mounted) return;
      setState(() {
        _myStores = filteredStores;
        _myDrops = results[1] as List<LogisticsDropItem>;
        _myCollections = results[2] as List<LogisticsCollectionItem>;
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

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return AppScreenScaffold(
      title: 'Field Hub',
      subtitle: DateFormat('EEE, d MMM').format(DateTime.now()),
      onRefresh: _loadSupervisorData,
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
                    KpiStripItem(label: 'Stores', value: '${_myStores.length}'),
                    KpiStripItem(
                      label: 'Drops due',
                      value: '${_myDrops.where((d) => d.status != 'DELIVERED').length}',
                      valueColor:
                          _myDrops.any((d) => d.status != 'DELIVERED') ? t.warning : t.textPrimary,
                    ),
                    KpiStripItem(
                      label: 'Collections',
                      value: '${_myCollections.where((c) => c.status != 'COLLECTED').length}',
                      valueColor: _myCollections.any((c) => c.status != 'COLLECTED')
                          ? t.accent
                          : t.textPrimary,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: t.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    tabs: [
                      Tab(text: 'Inspections (${_myStores.length})'),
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
          ..._buildStoresSlivers(t)
        else
          SliverToBoxAdapter(child: _buildLogisticsTab(t)),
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
          title: 'Stand collections',
          subtitle: '${_myCollections.length} scheduled today',
          bottomGap: 10,
        ),
        if (_myCollections.isEmpty)
          AppCard.flat(
            child: Text(
              'No collections assigned today.',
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
                    if (col.itemsToCollect.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        col.itemsToCollect,
                        style: AppText.bodySmall.copyWith(color: t.textSecondary),
                      ),
                    ],
                    if (!isCollected) ...[
                      const SizedBox(height: 14),
                      AppButton(
                        label: isPending ? 'Updating...' : 'Confirm retrieval',
                        icon: Icons.check_circle_rounded,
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

  // Dedicated action row under store header so store names NEVER truncate!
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
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: t.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    proj.projectName,
                    style: AppText.label.copyWith(color: t.accent),
                    softWrap: true,
                  ),
                  const SizedBox(height: 8),
                  for (final p in proj.promoters)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.promoterName,
                                  style: AppText.bodyBold.copyWith(color: t.textPrimary),
                                  softWrap: true,
                                ),
                                Text(
                                  formatShiftRange(p.startTime, p.endTime),
                                  style: AppText.mono.copyWith(fontSize: 12, color: t.textMuted),
                                  softWrap: true,
                                ),
                                if (formatBreakTimings(p.breakTimings) != null)
                                  Text(
                                    'Break ${formatBreakTimings(p.breakTimings)}',
                                    style: AppText.mono.copyWith(fontSize: 11.5, color: t.textMuted),
                                    softWrap: true,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          AppButton.text(
                            label: 'Audit',
                            icon: Icons.star_rounded,
                            autoWidth: true,
                            singleLine: true,
                            height: 44,
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PromoterAuditPage(
                                    promoterId: p.promoterId,
                                    promoterName: p.promoterName,
                                    promoterPhone: p.promoterPhone,
                                    projectId: proj.projectId,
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
              ),
            ),
          ],
        ],
      ),
    );
  }
}
