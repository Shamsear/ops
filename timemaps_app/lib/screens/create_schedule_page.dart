import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/batch_calendar_grid.dart';
import '../widgets/widgets.dart';

class CreateSchedulePage extends StatefulWidget {
  final int? preselectedStoreId;
  final int? preselectedProjectId;
  final Set<String>? preselectedDates;

  const CreateSchedulePage({
    super.key,
    this.preselectedStoreId,
    this.preselectedProjectId,
    this.preselectedDates,
  });

  @override
  State<CreateSchedulePage> createState() => _CreateSchedulePageState();
}

class _CreateSchedulePageState extends State<CreateSchedulePage> {
  static const List<String> _shiftPresets = [
    'Morning 10–18',
    'Evening 14–22',
    'Full day 10–22',
    'Weekend 11–21',
    'Custom',
  ];

  static const List<String> _breakPresets = [
    '17:00 – 17:45',
    '13:30 – 14:15',
    '16:00 – 16:45',
    'Split 2x 30 min',
    'No break',
  ];

  List<ProjectModel> _projects = [];
  List<StoreModel> _stores = [];
  List<PromoterModel> _promoters = [];

  ProjectModel? _selectedProject;
  StoreModel? _selectedStore;
  PromoterModel? _selectedPromoter;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;
  String? _projectError;
  String? _storeError;
  String? _datesError;

  TimeOfDay _startTime = const TimeOfDay(hour: 14, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 22, minute: 0);
  final _breakController = TextEditingController(text: '17:00 – 17:45');
  final _notesController = TextEditingController();

  final Set<String> _selectedDates = {};
  late DateTime _currentCalendarMonth;
  String _selectedShiftPreset = 'Evening 14–22';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final seeded = widget.preselectedDates;
    if (seeded != null && seeded.isNotEmpty) {
      _selectedDates.addAll(seeded);
      final sorted = seeded.toList()..sort();
      final first = DateTime.tryParse(sorted.first);
      _currentCalendarMonth = first != null
          ? DateTime(first.year, first.month, 1)
          : DateTime(now.year, now.month, 1);
    } else {
      _currentCalendarMonth = DateTime(now.year, now.month, 1);
      _selectedDates.add(DateFormat('yyyy-MM-dd').format(now));
    }
    _loadFormData();
  }

  @override
  void dispose() {
    _breakController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadFormData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait([
        ApiService.getProjects(),
        ApiService.getStores(),
        ApiService.getPromoters(),
      ]);
      if (!mounted) return;
      setState(() {
        _projects = results[0] as List<ProjectModel>;
        _stores = results[1] as List<StoreModel>;
        _promoters = results[2] as List<PromoterModel>;

        if (widget.preselectedProjectId != null) {
          _selectedProject =
              _projects.where((p) => p.id == widget.preselectedProjectId).firstOrNull;
        }
        _selectedProject ??= _projects.isNotEmpty ? _projects.first : null;

        if (widget.preselectedStoreId != null) {
          _selectedStore = _stores.where((s) => s.id == widget.preselectedStoreId).firstOrNull;
        }
        _selectedStore ??= _stores.isNotEmpty ? _stores.first : null;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Unable to load campaigns, stores, or promoters.';
      });
    }
  }

  void _applyShiftPreset(String preset) {
    setState(() {
      _selectedShiftPreset = preset;
      switch (preset) {
        case 'Morning 10–18':
          _startTime = const TimeOfDay(hour: 10, minute: 0);
          _endTime = const TimeOfDay(hour: 18, minute: 0);
          _breakController.text = '13:30 – 14:15';
          break;
        case 'Evening 14–22':
          _startTime = const TimeOfDay(hour: 14, minute: 0);
          _endTime = const TimeOfDay(hour: 22, minute: 0);
          _breakController.text = '17:00 – 17:45';
          break;
        case 'Full day 10–22':
          _startTime = const TimeOfDay(hour: 10, minute: 0);
          _endTime = const TimeOfDay(hour: 22, minute: 0);
          _breakController.text = '14:00 – 15:00 & 18:00 – 18:30';
          break;
        case 'Weekend 11–21':
          _startTime = const TimeOfDay(hour: 11, minute: 0);
          _endTime = const TimeOfDay(hour: 21, minute: 0);
          _breakController.text = '15:00 – 16:00';
          break;
      }
    });
  }

  double _calculateTotalHours() {
    final startMin = _startTime.hour * 60 + _startTime.minute;
    final endMin = _endTime.hour * 60 + _endTime.minute;
    if (startMin == endMin) return 0.0;
    double diff = (endMin - startMin) / 60.0;
    if (diff < 0) diff += 24.0;
    return double.parse(diff.toStringAsFixed(1));
  }

  void _toggleDate(DateTime date) {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    setState(() {
      if (_selectedDates.contains(dateStr)) {
        _selectedDates.remove(dateStr);
      } else {
        _selectedDates.add(dateStr);
      }
      _datesError = null;
    });
  }

  void _selectWeekendDays() {
    final daysInMonth =
        DateTime(_currentCalendarMonth.year, _currentCalendarMonth.month + 1, 0).day;
    setState(() {
      for (int d = 1; d <= daysInMonth; d++) {
        final date = DateTime(_currentCalendarMonth.year, _currentCalendarMonth.month, d);
        if (date.weekday >= DateTime.thursday) {
          _selectedDates.add(DateFormat('yyyy-MM-dd').format(date));
        }
      }
      _datesError = null;
    });
  }

  void _selectAllMonthDays() {
    final daysInMonth =
        DateTime(_currentCalendarMonth.year, _currentCalendarMonth.month + 1, 0).day;
    setState(() {
      for (int d = 1; d <= daysInMonth; d++) {
        final date = DateTime(_currentCalendarMonth.year, _currentCalendarMonth.month, d);
        _selectedDates.add(DateFormat('yyyy-MM-dd').format(date));
      }
      _datesError = null;
    });
  }

  Future<void> _handleBatchSave() async {
    final projErr = _selectedProject == null ? 'Select a campaign.' : null;
    final storeErr = _selectedStore == null ? 'Select a store.' : null;
    final datesErr = _selectedDates.isEmpty ? 'Select at least one shift date.' : null;

    if (projErr != null || storeErr != null || datesErr != null) {
      setState(() {
        _projectError = projErr;
        _storeError = storeErr;
        _datesError = datesErr;
      });
      return;
    }

    if (_calculateTotalHours() <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: context.tokens.danger,
          content: const Text('Start and end times cannot be the same.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final startStr =
        '${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}:00';
    final endStr =
        '${_endTime.hour.toString().padLeft(2, '0')}:${_endTime.minute.toString().padLeft(2, '0')}:00';

    final createdCount = await ApiService.createBatchSchedules(
      projectId: _selectedProject!.id,
      storeIds: [_selectedStore!.id],
      dates: _selectedDates.toList()..sort(),
      promoterId: _selectedPromoter?.id,
      supervisorId: ApiService.currentUser?.id,
      startTime: startStr,
      endTime: endStr,
      breakTimings: _breakController.text.trim().isEmpty ? null : _breakController.text.trim(),
      totalHours: _calculateTotalHours(),
      staffRole: 'PROMOTER',
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (createdCount > 0) {
      unawaited(NotificationService.show(
        title: 'Shifts scheduled',
        body: 'Added $createdCount shift${createdCount == 1 ? '' : 's'} at ${_selectedStore!.storeName}.',
      ));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Scheduled $createdCount shift${createdCount == 1 ? '' : 's'} at ${_selectedStore!.storeName}.',
          ),
        ),
      );
      Navigator.pop(context, true);
    } else if (createdCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All selected shifts already exist for this store and campaign.'),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: context.tokens.danger,
          content: const Text('Could not save shifts. Check connection and try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final hoursPerShift = _calculateTotalHours();
    final totalHours = (hoursPerShift * _selectedDates.length).toStringAsFixed(1);

    return AppScreenScaffold(
      bottomClearance: false,
      leading: const BackButton(),
      title: 'Batch shift scheduler',
      subtitle:
          '${_selectedDates.length} date${_selectedDates.length == 1 ? '' : 's'} · ${totalHours}h total',
      floatingBottom: StickyActionBar(
        summaryText: _selectedStore != null
            ? '${_selectedStore!.storeName} · ${_selectedDates.length} shift${_selectedDates.length == 1 ? '' : 's'} (${totalHours}h)'
            : null,
        primaryLabel: _isSaving ? 'Scheduling...' : 'Save shifts (${_selectedDates.length})',
        primaryIcon: Icons.event_available_outlined,
        primaryLoading: _isSaving,
        onPrimaryPressed: _isSaving || _isLoading ? null : _handleBatchSave,
      ),
      body: _isLoading
          ? const AppSkeletonList(count: 3)
          : _loadError != null
              ? EmptyState.error(message: _loadError!, onRetry: _loadFormData)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Assignment
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SectionHeader(title: 'Venue and staff', bottomGap: 12),
                          Builder(
                            builder: (_) {
                              final nameCounts = <String, int>{};
                              for (final p in _projects) {
                                final k = p.name.trim().toLowerCase();
                                nameCounts[k] = (nameCounts[k] ?? 0) + 1;
                              }
                              return SearchableSelectField<ProjectModel>(
                                label: 'Campaign',
                                value: _selectedProject,
                                errorText: _projectError,
                                options: _projects.map((p) {
                                  final isDup = (nameCounts[p.name.trim().toLowerCase()] ?? 0) > 1;
                                  final parts = <String>[
                                    if (p.projectCode?.isNotEmpty == true) p.projectCode!
                                    else if (isDup) '#${p.id}',
                                    p.clientName.isNotEmpty ? p.clientName : 'Direct client',
                                  ];
                                  return SearchableOption<ProjectModel>(
                                    value: p,
                                    label: p.name,
                                    subtitle: parts.join(' · '),
                                  );
                                }).toList(),
                                onChanged: (p) => setState(() {
                                  _selectedProject = p;
                                  _projectError = null;
                                }),
                              );
                            },
                          ),
                          if (_selectedProject != null &&
                              _selectedProject!.activeDates.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: t.accentSoft,
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                              ),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final applyBtn = TextButton(
                                    onPressed: () {
                                      final saved = _selectedProject!.activeDates;
                                      final first = DateTime.tryParse(saved.first);
                                      setState(() {
                                        _selectedDates
                                          ..clear()
                                          ..addAll(saved);
                                        if (first != null) {
                                          _currentCalendarMonth = DateTime(first.year, first.month, 1);
                                        }
                                        _datesError = null;
                                      });
                                    },
                                    child: const Text('Apply dates'),
                                  );
                                  final infoRow = Row(
                                    children: [
                                      Icon(Icons.event_repeat_rounded, size: 17, color: t.accent),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${_selectedProject!.activeDates.length} saved campaign dates',
                                          style: AppText.caption.copyWith(
                                            color: t.textPrimary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                  if (constraints.maxWidth < 260 ||
                                      MediaQuery.textScalerOf(context).scale(1.0) >= 1.3) {
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        infoRow,
                                        Align(
                                          alignment: AlignmentDirectional.centerEnd,
                                          child: applyBtn,
                                        ),
                                      ],
                                    );
                                  }
                                  return Row(
                                    children: [
                                      Expanded(child: infoRow),
                                      applyBtn,
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          SearchableSelectField<StoreModel>(
                            label: 'Store',
                            value: _selectedStore,
                            errorText: _storeError,
                            options: _stores
                                .map((s) => SearchableOption<StoreModel>(
                                      value: s,
                                      label: s.storeName,
                                      subtitle: '${s.retailer} · ${s.emirate}',
                                    ))
                                .toList(),
                            onChanged: (s) => setState(() {
                              _selectedStore = s;
                              _storeError = null;
                            }),
                          ),
                          if (_selectedStore != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              '${_selectedStore!.retailer} · ${_selectedStore!.emirate}'
                              '${(_selectedStore!.smnContact?.trim().isNotEmpty ?? false) ? " · SMN ${_selectedStore!.smnContact!.trim()}" : ""}',
                              style: AppText.caption.copyWith(color: t.textMuted),
                            ),
                          ],
                          const SizedBox(height: 14),
                          SearchableSelectField<PromoterModel?>(
                            label: 'Promoter (optional)',
                            value: _selectedPromoter,
                            options: [
                              const SearchableOption<PromoterModel?>(
                                value: null,
                                label: 'Open shift (unassigned)',
                                subtitle: 'Assign later from field hub',
                              ),
                              ..._promoters.map((p) => SearchableOption<PromoterModel?>(
                                    value: p,
                                    label: p.name,
                                    subtitle:
                                        '${p.phone}${(p.nationality?.trim().isNotEmpty ?? false) ? " · ${p.nationality!.trim()}" : ""}',
                                  )),
                            ],
                            onChanged: (p) => setState(() => _selectedPromoter = p),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Calendar
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: 'Shift dates',
                            bottomGap: 10,
                            trailing: StatusBadge(
                              label: '${_selectedDates.length} selected',
                              variant: _selectedDates.isNotEmpty
                                  ? StatusVariant.info
                                  : StatusVariant.neutral,
                            ),
                          ),
                          BatchCalendarGrid(
                            currentMonth: _currentCalendarMonth,
                            selectedDates: _selectedDates,
                            onPreviousMonth: () => setState(() {
                              _currentCalendarMonth = DateTime(
                                _currentCalendarMonth.year,
                                _currentCalendarMonth.month - 1,
                              );
                            }),
                            onNextMonth: () => setState(() {
                              _currentCalendarMonth = DateTime(
                                _currentCalendarMonth.year,
                                _currentCalendarMonth.month + 1,
                              );
                            }),
                            onToggleDate: _toggleDate,
                            onSelectPeakWeekend: _selectWeekendDays,
                            onSelectAllMonth: _selectAllMonthDays,
                            onClear: () => setState(() => _selectedDates.clear()),
                          ),
                          if (_datesError != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              _datesError!,
                              style: AppText.caption.copyWith(color: t.danger),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Shift timing
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: 'Hours and breaks',
                            bottomGap: 8,
                            trailing: Text(
                              '${hoursPerShift}h / shift',
                              style: AppText.mono.copyWith(fontSize: 12, color: t.accent),
                            ),
                          ),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: _shiftPresets
                                .map((preset) => FilterPill(
                                      label: preset,
                                      isSelected: _selectedShiftPreset == preset,
                                      onTap: () => _applyShiftPreset(preset),
                                    ))
                                .toList(),
                          ),
                          const SizedBox(height: 10),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final startBtn = _timeButton(
                                context,
                                label: 'Start',
                                value: _startTime.format(context),
                                onTap: () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: _startTime,
                                  );
                                  if (!mounted || picked == null) return;
                                  setState(() {
                                    _startTime = picked;
                                    _selectedShiftPreset = 'Custom';
                                  });
                                },
                              );
                              final endBtn = _timeButton(
                                context,
                                label: 'End',
                                value: _endTime.format(context),
                                onTap: () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: _endTime,
                                  );
                                  if (!mounted || picked == null) return;
                                  setState(() {
                                    _endTime = picked;
                                    _selectedShiftPreset = 'Custom';
                                  });
                                },
                              );
                              if (constraints.maxWidth < 320 ||
                                  MediaQuery.textScalerOf(context).scale(1.0) >= 1.3) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [startBtn, const SizedBox(height: 10), endBtn],
                                );
                              }
                              return Row(
                                children: [
                                  Expanded(child: startBtn),
                                  const SizedBox(width: 10),
                                  Expanded(child: endBtn),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          Text('Break presets', style: AppText.label.copyWith(color: t.textSecondary)),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: _breakPresets
                                .map((b) => FilterPill(
                                      label: b,
                                      isSelected: _breakController.text == b,
                                      onTap: () => setState(() => _breakController.text = b),
                                    ))
                                .toList(),
                          ),
                          const SizedBox(height: 10),
                          AppTextField(
                            controller: _breakController,
                            label: 'Break window',
                            hint: 'e.g. 17:00 – 17:45',
                            isMono: true,
                            onChanged: (_) => setState(() {}),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    AppCard(
                      child: AppTextField(
                        controller: _notesController,
                        label: 'Shift brief (optional)',
                        hint: 'e.g. Stand near entrance; check sample hygiene',
                        maxLines: 2,
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _timeButton(
    BuildContext context, {
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    final t = context.tokens;
    return Material(
      color: t.surfaceSubtle,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          constraints: const BoxConstraints(minHeight: 62),
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label, style: AppText.caption.copyWith(color: t.textMuted)),
              const SizedBox(height: 2),
              Text(value, style: AppText.mono.copyWith(fontSize: 16, fontWeight: FontWeight.w600, color: t.textPrimary)),
            ],
          ),
        ),
      ),
    );
  }
}
