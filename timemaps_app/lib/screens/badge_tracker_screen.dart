import 'dart:async';
import 'package:flutter/material.dart';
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
  /// `0` = Rejected, `1` = Docs ready / Submitted / HR, `2` = Security, `3` = Approved.
  static int stageIndexForStatus(String status) {
    final s = status.toLowerCase();
    if (s.contains('rejected')) return 0;
    if (s.contains('approved')) return 3;
    if (s.contains('security')) return 2;
    return 1;
  }

  @override
  State<BadgeTrackerScreen> createState() => _BadgeTrackerScreenState();
}

class _BadgeTrackerScreenState extends State<BadgeTrackerScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static const List<String> _stages = [
    'Documents ready for collection',
    'Submitted',
    'Pending with HR',
    'Pending with security',
    'Approved',
    'Rejected',
  ];

  static const List<String> _filterTabs = [
    'All',
    'Documents ready for collection',
    'Submitted',
    'Pending with HR',
    'Pending with security',
    'Approved',
    'Rejected',
  ];

  bool _isLoading = true;
  String? _loadError;
  List<BadgeModel> _allBadges = [];
  String _selectedFilter = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    ApiService.badgesVersion.addListener(_onExternalDataChanged);
    ApiService.storesVersion.addListener(_onExternalDataChanged);
    _loadBadges();
  }

  @override
  void dispose() {
    ApiService.badgesVersion.removeListener(_onExternalDataChanged);
    ApiService.storesVersion.removeListener(_onExternalDataChanged);
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onExternalDataChanged() {
    if (mounted) _loadBadges(silent: true);
  }

  Future<void> _loadBadges({bool silent = false}) async {
    if (!silent && _allBadges.isEmpty) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    } else if (_loadError != null) {
      setState(() => _loadError = null);
    }
    try {
      final badges = await ApiService.getBadges();
      if (!mounted) return;
      setState(() {
        _allBadges = badges;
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

  List<BadgeModel> get _filteredBadges {
    return _allBadges.where((b) {
      if (_selectedFilter != 'All' &&
          b.status.toLowerCase() != _selectedFilter.toLowerCase()) {
        return false;
      }
      if (_searchQuery.isEmpty) return true;
      return b.promoterName.toLowerCase().contains(_searchQuery) ||
          b.storeName.toLowerCase().contains(_searchQuery) ||
          b.projectName.toLowerCase().contains(_searchQuery) ||
          (b.badgeNumber ?? '').toLowerCase().contains(_searchQuery);
    }).toList();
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
      MaterialPageRoute(builder: (_) => const CreateBadgePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final t = context.tokens;

    final hrCount = _allBadges.where((b) => b.status.toLowerCase().contains('hr')).length;
    final securityCount =
        _allBadges.where((b) => b.status.toLowerCase().contains('security')).length;
    final readyCount = _allBadges.where((b) => b.status.toLowerCase().contains('ready')).length;
    final approvedCount =
        _allBadges.where((b) => b.status.toLowerCase().contains('approved')).length;
    final filtered = _filteredBadges;

    return AppScreenScaffold(
      title: 'Badges',
      subtitle: 'Store gate passes and security clearance',
      leading: widget.isEmbedded ? null : const BackButton(),
      bottomClearance: widget.isEmbedded,
      onRefresh: _loadBadges,
      actions: [
        IconButton(
          icon: Icon(Icons.add_rounded, size: 24, color: t.textPrimary),
          tooltip: 'New badge application',
          onPressed: _openCreateBadge,
        ),
        const OperatorHeaderButton(),
      ],
      slivers: [
        // Spacious 2x2 modern KPI grid (ZERO label truncation!)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: KpiStrip(
              items: [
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
                  label: 'Docs ready',
                  value: '$readyCount',
                  icon: Icons.folder_rounded,
                  isSelected: _selectedFilter == 'Documents ready for collection',
                  onTap: () => setState(() => _selectedFilter =
                      _selectedFilter == 'Documents ready for collection'
                          ? 'All'
                          : 'Documents ready for collection'),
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
                  hintText: 'Search promoter, store, or pass #...',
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
        if (_isLoading)
          const SliverToBoxAdapter(child: AppSkeletonList(count: 3))
        else if (_loadError != null)
          SliverToBoxAdapter(
            child: EmptyState.error(message: _loadError!, onRetry: _loadBadges),
          )
        else if (filtered.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.badge_outlined,
              title: 'No badge passes found',
              description: _searchQuery.isNotEmpty || _selectedFilter != 'All'
                  ? 'Clear filters to view all applications.'
                  : 'Submit a store gate pass application to start tracking.',
              actionLabel: _searchQuery.isNotEmpty || _selectedFilter != 'All'
                  ? 'Clear filters'
                  : 'New pass',
              onAction: () {
                if (_searchQuery.isNotEmpty || _selectedFilter != 'All') {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                    _selectedFilter = 'All';
                  });
                } else {
                  _openCreateBadge();
                }
              },
            ),
          )
        else
          SliverList.separated(
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (ctx, index) => _buildBadgeCard(filtered[index], t),
          ),
      ],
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
                      badge.projectName,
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
          // Animated 3-step progress bar with glowing active node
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
