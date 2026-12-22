import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import '../widgets/widgets.dart';

class PromoterHomeScreen extends StatefulWidget {
  final UserModel promoterUser;

  const PromoterHomeScreen({super.key, required this.promoterUser});

  @override
  State<PromoterHomeScreen> createState() => _PromoterHomeScreenState();
}

class _PromoterHomeScreenState extends State<PromoterHomeScreen> {
  bool _isLoading = true;
  String? _loadError;
  bool _isShiftActive = false;
  DateTime? _shiftStartTime;
  LiveStoreHub? _assignedStore;
  LivePromoterShift? _myShift;
  late String _todayDateStr;
  final List<bool> _checklist = [false, false, false, false];

  static const List<String> _checklistLabels = [
    'Uniform pressed and store badge visible',
    'Display stand cleaned and sample stock checked',
    'Daily customer interaction count updated',
    'End-of-shift stock count and supervisor sign-off',
  ];

  @override
  void initState() {
    super.initState();
    _todayDateStr = DateFormat('EEE, d MMM yyyy').format(DateTime.now());
    _loadPromoterShift();
  }

  Future<void> _loadPromoterShift() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final data = await ApiService.getLiveDashboard(date: today);
      final allStores = (data['live_stores'] as List<LiveStoreHub>?) ?? [];

      LiveStoreHub? matchedStore;
      LivePromoterShift? matchedShift;
      final normalizedUser = widget.promoterUser.name.trim().toLowerCase();
      final firstToken = normalizedUser.split(RegExp(r'\s+')).first;
      final firstTokenMatches = <(LiveStoreHub, LivePromoterShift)>[];

      // Avoid comparing users.id against promoters.id (separate DB sequences).
      for (final s in allStores) {
        for (final p in s.projects) {
          for (final shift in p.promoters) {
            final shiftName = shift.promoterName.trim().toLowerCase();
            if (normalizedUser.isNotEmpty && shiftName == normalizedUser) {
              matchedStore = s;
              matchedShift = shift;
              break;
            }
            if (firstToken.isNotEmpty &&
                shiftName.split(RegExp(r'\s+')).first == firstToken) {
              firstTokenMatches.add((s, shift));
            }
          }
          if (matchedShift != null) break;
        }
        if (matchedShift != null) break;
      }

      if (matchedShift == null && firstTokenMatches.length == 1) {
        matchedStore = firstTokenMatches.first.$1;
        matchedShift = firstTokenMatches.first.$2;
      }

      if (!mounted) return;
      setState(() {
        _assignedStore = matchedStore;
        _myShift = matchedShift;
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
        _loadError = 'Unable to load today\'s shift. Check your connection and retry.';
      });
    }
  }

  Future<void> _toggleShift() async {
    if (!_isShiftActive) {
      setState(() {
        _isShiftActive = true;
        _shiftStartTime = DateTime.now();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Shift started at ${DateFormat('HH:mm').format(_shiftStartTime!)}.',
          ),
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('End today\'s shift?'),
        content: Text(
          'Your shift at ${_assignedStore?.storeName ?? "your store"} will be logged as completed.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep active')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('End shift')),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() {
        _isShiftActive = false;
      });
      _showShiftSummarySheet();
    }
  }

  void _showShiftSummarySheet() {
    final t = context.tokens;
    final completedTasks = _checklist.where((c) => c).length;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: t.borderStrong,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                ),
              ),
              Text(
                'Shift logged',
                style: AppText.display.copyWith(color: t.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                'Completed at ${_assignedStore?.storeName ?? "Store"} · $completedTasks of ${_checklist.length} checklist items checked.',
                style: AppText.bodySmall.copyWith(color: t.textSecondary),
              ),
              const SizedBox(height: 20),
              AppButton(
                label: 'Done',
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _makeCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleanPhone.isEmpty) return;
    final uri = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to place call to $phone.')),
      );
    }
  }

  Future<void> _openWhatsApp(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.isEmpty) return;
    final uri = Uri.parse('https://wa.me/$cleanPhone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to open WhatsApp for $phone.')),
      );
    }
  }

  Future<void> _openMap(String query) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final greeting = timeAwareGreeting(DateTime.now());
    final hasShift = _assignedStore != null && _myShift != null;

    return AppScreenScaffold(
      title: widget.promoterUser.name,
      subtitle: _todayDateStr,
      bottomClearance: false,
      onRefresh: _loadPromoterShift,
      actions: [
        const OperatorHeaderButton(),
        IconButton(
          icon: Icon(Icons.logout_rounded, size: 20, color: t.textSecondary),
          tooltip: 'Sign out',
          onPressed: () => confirmAndSignOut(context),
        ),
      ],
      floatingBottom: hasShift
          ? StickyActionBar(
              summaryText: _isShiftActive
                  ? 'Active since ${_shiftStartTime != null ? DateFormat("HH:mm").format(_shiftStartTime!) : "now"} at ${_assignedStore!.storeName}'
                  : 'Ready at ${_assignedStore!.storeName}',
              primaryLabel: _isShiftActive ? 'End shift' : 'Start shift',
              primaryIcon: _isShiftActive ? Icons.stop_rounded : Icons.play_arrow_rounded,
              onPrimaryPressed: _toggleShift,
            )
          : null,
      body: _isLoading
          ? const AppSkeletonList(count: 3)
          : _loadError != null
              ? EmptyState.error(message: _loadError!, onRetry: _loadPromoterShift)
              : !hasShift
                  ? EmptyState(
                      icon: Icons.event_busy_outlined,
                      title: 'No shift assigned today',
                      description:
                          'If you expect to work today, contact your regional supervisor to confirm your roster.',
                      actionLabel: 'Refresh',
                      onAction: _loadPromoterShift,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Shift status card
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  StatusBadge(
                                    label: _isShiftActive ? 'On duty' : 'Not started',
                                    variant: _isShiftActive
                                        ? StatusVariant.success
                                        : StatusVariant.warning,
                                    showDot: true,
                                  ),
                                  if (_shiftStartTime != null && _isShiftActive)
                                    Text(
                                      'Started ${DateFormat("HH:mm").format(_shiftStartTime!)}',
                                      style: AppText.mono.copyWith(fontSize: 11.5, color: t.textMuted),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _isShiftActive ? 'Shift in progress' : greeting,
                                style: AppText.display.copyWith(color: t.textPrimary),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _isShiftActive
                                    ? 'Working at ${_assignedStore!.storeName}.'
                                    : 'Check your store and shift times below before starting.',
                                style: AppText.bodySmall.copyWith(color: t.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Store & schedule card
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 8, 12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _assignedStore!.storeName,
                                            style: AppText.title.copyWith(color: t.textPrimary),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${_assignedStore!.retailer} · ${_assignedStore!.emirate}',
                                            style: AppText.caption.copyWith(color: t.textMuted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    AppButton.text(
                                      label: 'Maps',
                                      icon: Icons.directions_outlined,
                                      autoWidth: true,
                                      height: 36,
                                      onPressed: () => _openMap(_assignedStore!.storeName),
                                    ),
                                  ],
                                ),
                              ),
                              Divider(height: 1, color: t.borderSubtle),
                              Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Shift', style: AppText.caption.copyWith(color: t.textMuted)),
                                          const SizedBox(height: 2),
                                          Text(
                                            formatShiftRange(_myShift!.startTime, _myShift!.endTime),
                                            style: AppText.mono.copyWith(
                                              fontSize: 13.5,
                                              color: t.textPrimary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(width: 1, height: 32, color: t.borderSubtle),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Break', style: AppText.caption.copyWith(color: t.textMuted)),
                                          const SizedBox(height: 2),
                                          Text(
                                            _myShift!.breakTimings?.isNotEmpty == true
                                                ? _myShift!.breakTimings!
                                                : 'Unscheduled',
                                            style: AppText.mono.copyWith(
                                              fontSize: 12.5,
                                              color: t.warning,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Daily checklist (grouped hairline rows)
                        SectionHeader(title: 'Daily checklist', bottomGap: 8),
                        AppCard.grouped(
                          children: [
                            for (int i = 0; i < _checklistLabels.length; i++)
                              InkWell(
                                onTap: () => setState(() => _checklist[i] = !_checklist[i]),
                                child: Container(
                                  constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
                                  padding: const EdgeInsetsDirectional.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _checklist[i]
                                            ? Icons.check_box_rounded
                                            : Icons.check_box_outline_blank_rounded,
                                        size: 20,
                                        color: _checklist[i] ? t.success : t.textMuted,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _checklistLabels[i],
                                          style: AppText.body.copyWith(
                                            color: _checklist[i] ? t.textMuted : t.textPrimary,
                                            decoration:
                                                _checklist[i] ? TextDecoration.lineThrough : null,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Clock-in/out and checklist progress are recorded for this session only and are not yet synced to the server.',
                          style: AppText.caption.copyWith(color: t.textMuted),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Supervisor support card
                        SectionHeader(title: 'Supervisor', bottomGap: 8),
                        AppCard(
                          padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 6, 10),
                          child: Row(
                            children: [
                              InitialsAvatar(
                                name: _assignedStore!.supervisorName,
                                size: 36,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _assignedStore!.supervisorName,
                                      style: AppText.bodyBold.copyWith(color: t.textPrimary),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (_assignedStore!.supervisorPhone.isNotEmpty)
                                      Text(
                                        _assignedStore!.supervisorPhone,
                                        style: AppText.mono.copyWith(fontSize: 11.5, color: t.textMuted),
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(Icons.phone_outlined, size: 20, color: t.textSecondary),
                                tooltip: 'Call supervisor',
                                onPressed: () => _makeCall(_assignedStore!.supervisorPhone),
                              ),
                              IconButton(
                                icon: Icon(Icons.chat_bubble_outline_rounded, size: 20, color: t.success),
                                tooltip: 'WhatsApp supervisor',
                                onPressed: () => _openWhatsApp(_assignedStore!.supervisorPhone),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
    );
  }
}
