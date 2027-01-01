import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../widgets/batch_calendar_grid.dart';
import '../widgets/widgets.dart';
import 'create_schedule_page.dart';

class CreateProjectPage extends StatefulWidget {
  final ProjectModel? projectToEdit;

  const CreateProjectPage({super.key, this.projectToEdit});

  @override
  State<CreateProjectPage> createState() => _CreateProjectPageState();
}

class _CreateProjectPageState extends State<CreateProjectPage> {
  static const List<String> _statuses = ['ACTIVE', 'PLANNING', 'COMPLETED'];

  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  List<ProjectModel> _existingProjects = [];
  ProjectModel? _editingProject;
  String _selectedStatus = 'ACTIVE';
  String _selectedClient = '';
  List<String> _clients = [
    'IFFCO',
    'L\'Oreal',
    'Mondelez',
    'Nestle',
    'P&G',
    'Sadia',
    'Unilever',
  ];
  bool _useCustomDates = false;
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 30));
  late DateTime _calendarMonth;
  final Set<String> _selectedDates = {};
  bool _isSaving = false;
  String? _nameError;
  String? _clientError;
  String? _dateError;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _calendarMonth = DateTime(now.year, now.month, 1);
    _selectedDates.add(DateFormat('yyyy-MM-dd').format(now));
    if (widget.projectToEdit != null) {
      _applyProject(widget.projectToEdit!, notify: false);
    }
    _loadReferenceData();
  }

  Future<void> _loadReferenceData() async {
    try {
      final projects = await ApiService.getProjects();
      if (!mounted) return;
      setState(() {
        _existingProjects = projects;
        final clientSet = <String>{..._clients};
        for (final p in projects) {
          if (p.clientName.trim().isNotEmpty) clientSet.add(p.clientName.trim());
        }
        _clients = clientSet.toList()..sort();
        // Refresh currently loaded campaign in case its fields changed elsewhere.
        if (_editingProject != null) {
          final fresh = projects.where((p) => p.id == _editingProject!.id).firstOrNull;
          if (fresh != null) {
            _editingProject = fresh;
          }
        }
      });
    } catch (_) {
      final list = await ApiService.getDistinctClients();
      if (mounted && list.isNotEmpty) {
        setState(() {
          _clients = {..._clients, ...list}.toList()..sort();
        });
      }
    }
  }

  void _applyProject(ProjectModel project, {bool notify = true}) {
    void update() {
      _editingProject = project;
      _nameController.text = project.name;
      _codeController.text = project.projectCode ?? '';
      _selectedClient = project.clientName;
      if (project.clientName.trim().isNotEmpty && !_clients.contains(project.clientName.trim())) {
        _clients = {..._clients, project.clientName.trim()}.toList()..sort();
      }
      _selectedStatus = _statuses.contains(project.status) ? project.status : 'ACTIVE';
      _nameError = null;
      _clientError = null;
      _dateError = null;

      final parsedStart = project.startDate != null ? DateTime.tryParse(project.startDate!) : null;
      final parsedEnd = project.endDate != null ? DateTime.tryParse(project.endDate!) : null;
      if (parsedStart != null) _startDate = parsedStart;
      if (parsedEnd != null) _endDate = parsedEnd;
      if (_endDate.isBefore(_startDate)) _endDate = _startDate;

      if (project.activeDates.isNotEmpty) {
        _useCustomDates = true;
        _selectedDates
          ..clear()
          ..addAll(project.activeDates);
        final first = DateTime.tryParse(project.activeDates.first);
        if (first != null) {
          _calendarMonth = DateTime(first.year, first.month, 1);
        }
      } else {
        _useCustomDates = false;
        _selectedDates.clear();
        if (parsedStart != null) {
          _calendarMonth = DateTime(parsedStart.year, parsedStart.month, 1);
        }
      }
    }

    if (notify) {
      setState(update);
    } else {
      update();
    }
  }

  void _resetToNew() {
    final now = DateTime.now();
    setState(() {
      _editingProject = null;
      _nameController.clear();
      _codeController.clear();
      _selectedClient = '';
      _selectedStatus = 'ACTIVE';
      _useCustomDates = false;
      _startDate = now;
      _endDate = now.add(const Duration(days: 30));
      _calendarMonth = DateTime(now.year, now.month, 1);
      _selectedDates
        ..clear()
        ..add(DateFormat('yyyy-MM-dd').format(now));
      _nameError = null;
      _clientError = null;
      _dateError = null;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _toggleDate(DateTime date) {
    final key = DateFormat('yyyy-MM-dd').format(date);
    setState(() {
      if (_selectedDates.contains(key)) {
        _selectedDates.remove(key);
      } else {
        _selectedDates.add(key);
      }
      _dateError = null;
    });
  }

  void _selectPeakWeekend() {
    final daysInMonth = DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0).day;
    setState(() {
      for (int d = 1; d <= daysInMonth; d++) {
        final date = DateTime(_calendarMonth.year, _calendarMonth.month, d);
        if (date.weekday >= DateTime.thursday) {
          _selectedDates.add(DateFormat('yyyy-MM-dd').format(date));
        }
      }
      _dateError = null;
    });
  }

  void _selectAllMonth() {
    final daysInMonth = DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0).day;
    setState(() {
      for (int d = 1; d <= daysInMonth; d++) {
        final date = DateTime(_calendarMonth.year, _calendarMonth.month, d);
        _selectedDates.add(DateFormat('yyyy-MM-dd').format(date));
      }
      _dateError = null;
    });
  }

  String _formatDateLabel(String isoDate) {
    final dt = DateTime.tryParse(isoDate);
    return dt != null ? DateFormat('d MMM').format(dt) : isoDate;
  }

  String _formatSpan(String firstIso, String lastIso) {
    final fDt = DateTime.tryParse(firstIso);
    final lDt = DateTime.tryParse(lastIso);
    if (fDt == null || lDt == null) return '$firstIso – $lastIso';
    if (firstIso == lastIso) return DateFormat('d MMM yyyy').format(fDt);
    return fDt.year == lDt.year
        ? '${DateFormat('d MMM').format(fDt)} – ${DateFormat('d MMM yyyy').format(lDt)}'
        : '${DateFormat('d MMM yyyy').format(fDt)} – ${DateFormat('d MMM yyyy').format(lDt)}';
  }

  String _projectSubtitle(ProjectModel p, {bool includeId = false}) {
    final parts = <String>[];
    if (p.projectCode?.isNotEmpty == true) {
      parts.add(p.projectCode!);
    } else if (includeId) {
      parts.add('#${p.id}');
    }
    if (p.clientName.trim().isNotEmpty) parts.add(p.clientName.trim());
    if (p.activeDates.isNotEmpty) {
      parts.add('${p.activeDates.length} custom date${p.activeDates.length == 1 ? '' : 's'}');
    } else if (p.startDate != null && p.endDate != null) {
      parts.add(_formatSpan(p.startDate!, p.endDate!));
    }
    return parts.join(' · ');
  }

  Future<void> _handleSave() async {
    final name = _nameController.text.trim();
    final client = _selectedClient.trim();
    final nameErr = name.isEmpty ? 'Enter a campaign name.' : null;
    final clientErr = client.isEmpty ? 'Select or type a client brand.' : null;

    final sortedCustomDates = _selectedDates.toList()..sort();
    String? dateErr;
    late final String apiStart;
    late final String apiEnd;
    if (_useCustomDates) {
      if (sortedCustomDates.isEmpty) {
        dateErr = 'Pick at least one active date on the calendar.';
        apiStart = '';
        apiEnd = '';
      } else {
        apiStart = sortedCustomDates.first;
        apiEnd = sortedCustomDates.last;
      }
    } else {
      dateErr = _endDate.isBefore(DateTime(_startDate.year, _startDate.month, _startDate.day))
          ? 'End date must be on or after the start date.'
          : null;
      apiStart = DateFormat('yyyy-MM-dd').format(_startDate);
      apiEnd = DateFormat('yyyy-MM-dd').format(_endDate);
    }

    if (nameErr != null || clientErr != null || dateErr != null) {
      setState(() {
        _nameError = nameErr;
        _clientError = clientErr;
        _dateError = dateErr;
      });
      return;
    }

    final isEditing = _editingProject != null;
    final cleanCode = _codeController.text.trim();
    setState(() => _isSaving = true);
    final project = isEditing
        ? await ApiService.updateProject(
            projectId: _editingProject!.id,
            name: name,
            clientName: client,
            projectCode: cleanCode,
            clearProjectCode: cleanCode.isEmpty,
            startDate: apiStart,
            endDate: apiEnd,
            activeDates: _useCustomDates ? sortedCustomDates : null,
            clearActiveDates: !_useCustomDates,
            status: _selectedStatus,
          )
        : await ApiService.createProject(
            name: name,
            clientName: client,
            projectCode: cleanCode.isEmpty ? null : cleanCode,
            startDate: apiStart,
            endDate: apiEnd,
            activeDates: _useCustomDates ? sortedCustomDates : null,
          );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (project != null) {
      unawaited(NotificationService.show(
        title: isEditing ? 'Campaign updated' : 'Campaign created',
        body: '${project.name} · ${project.clientName}',
      ));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
                ? 'Campaign "${project.name}" updated.'
                : 'Campaign "${project.name}" created.',
          ),
        ),
      );

      if (_useCustomDates && sortedCustomDates.isNotEmpty) {
        final scheduleNow = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(isEditing ? 'Update shift dates now?' : 'Schedule these dates now?'),
            content: Text(
              'Open Batch Shifts for "${project.name}" with your ${sortedCustomDates.length} selected date${sortedCustomDates.length == 1 ? '' : 's'} pre-filled (${_formatSpan(apiStart, apiEnd)}).',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Later'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Schedule shifts'),
              ),
            ],
          ),
        );
        if (!mounted) return;
        if (scheduleNow == true) {
          await Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => CreateSchedulePage(
                preselectedProjectId: project.id,
                preselectedDates: Set<String>.from(sortedCustomDates),
              ),
            ),
          );
          return;
        }
      }

      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: context.tokens.danger,
          content: Text(
            isEditing
                ? 'Could not update campaign. Try again.'
                : 'Could not create campaign. Try again.',
          ),
        ),
      );
    }
  }

  Widget _buildScheduleModeToggle(AppTokens t) {
    final items = [
      (false, 'Date range'),
      (true, 'Specific dates'),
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
                  if (_useCustomDates == item.$1) return;
                  AppHaptics.tick();
                  setState(() {
                    _useCustomDates = item.$1;
                    _dateError = null;
                  });
                },
                child: AnimatedContainer(
                  duration: AppMotion.duration(context, AppMotion.quick),
                  curve: AppMotion.easeOutStrong,
                  constraints: const BoxConstraints(minHeight: 38),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: _useCustomDates == item.$1 ? t.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.sm - 2),
                    boxShadow: _useCustomDates == item.$1 ? t.cardShadow : null,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.$2,
                      maxLines: 1,
                      softWrap: false,
                      style: AppText.label.copyWith(
                        fontSize: 12.5,
                        fontWeight: _useCustomDates == item.$1 ? FontWeight.w700 : FontWeight.w500,
                        color: _useCustomDates == item.$1 ? t.textPrimary : t.textSecondary,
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

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final sortedDates = _selectedDates.toList()..sort();
    final isEditing = _editingProject != null;

    return AppScreenScaffold(
      bottomClearance: false,
      leading: const BackButton(),
      title: isEditing ? 'Edit campaign' : 'New campaign',
      subtitle: isEditing
          ? 'Update approved dates, client, or status'
          : 'Create new or edit a previous campaign',
      floatingBottom: StickyActionBar(
        primaryLabel: _isSaving
            ? (isEditing ? 'Saving...' : 'Creating...')
            : (isEditing ? 'Save changes' : 'Create campaign'),
        primaryIcon: isEditing ? Icons.check_rounded : Icons.add_rounded,
        primaryLoading: _isSaving,
        onPrimaryPressed: _isSaving ? null : _handleSave,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.projectToEdit == null && _existingProjects.isNotEmpty) ...[
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isEditing ? 'Editing existing campaign' : 'Need to update a previous campaign?',
                          style: AppText.label.copyWith(color: t.textPrimary),
                        ),
                      ),
                      if (isEditing)
                        TextButton(
                          onPressed: _resetToNew,
                          child: const Text('New instead'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Builder(
                    builder: (_) {
                      final nameCounts = <String, int>{};
                      for (final p in _existingProjects) {
                        final k = p.name.trim().toLowerCase();
                        nameCounts[k] = (nameCounts[k] ?? 0) + 1;
                      }
                      return SearchableSelectField<ProjectModel?>(
                        label: 'Open previous campaign',
                        value: _editingProject,
                        hintText: 'Choose a campaign to edit dates',
                        options: [
                          const SearchableOption<ProjectModel?>(
                            value: null,
                            label: 'Create a brand-new campaign',
                            subtitle: 'Start with a blank form',
                          ),
                          ..._existingProjects.map(
                            (p) => SearchableOption<ProjectModel?>(
                              value: p,
                              label: p.name,
                              subtitle: _projectSubtitle(
                                p,
                                includeId: (nameCounts[p.name.trim().toLowerCase()] ?? 0) > 1,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (p) {
                          if (p == null) {
                            _resetToNew();
                          } else {
                            _applyProject(p);
                          }
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(title: 'Campaign details', bottomGap: 12),
                AppTextField(
                  controller: _nameController,
                  label: 'Campaign name',
                  hint: 'e.g. Sadia In-Store Sampling Q4',
                  errorText: _nameError,
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _codeController,
                  label: 'Project number / code (optional)',
                  hint: 'e.g. IML-2026-014',
                  isMono: true,
                ),
                const SizedBox(height: 14),
                SearchableSelectField<String>(
                  label: 'Client / brand',
                  value: _selectedClient.isEmpty ? null : _selectedClient,
                  hintText: 'Select or type brand name',
                  errorText: _clientError,
                  allowCustomValue: true,
                  options: _clients
                      .map((c) => SearchableOption<String>(value: c, label: c))
                      .toList(),
                  onChanged: (val) {
                    if (val != null && (val != _selectedClient || _clientError != null)) {
                      setState(() {
                        _selectedClient = val;
                        _clientError = null;
                      });
                    }
                  },
                  onCustomValueSubmitted: (val) {
                    setState(() {
                      _selectedClient = val;
                      _clientError = null;
                      if (!_clients.contains(val)) {
                        _clients.add(val);
                        _clients.sort();
                      }
                    });
                  },
                ),
                if (isEditing) ...[
                  const SizedBox(height: 14),
                  Text('Status', style: AppText.label.copyWith(color: t.textSecondary)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in _statuses)
                        FilterPill(
                          label: s[0] + s.substring(1).toLowerCase(),
                          isSelected: _selectedStatus == s,
                          onTap: () => setState(() => _selectedStatus = s),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 18),
                const SectionHeader(
                  title: 'Active dates',
                  subtitle: 'Continuous range or alternate / custom days',
                  bottomGap: 10,
                ),
                _buildScheduleModeToggle(t),
                const SizedBox(height: 14),
                if (!_useCustomDates)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final startField = AppDateField(
                        label: 'Start date',
                        value: _startDate,
                        onChanged: (d) => setState(() {
                          _startDate = d;
                          if (_endDate.isBefore(d)) _endDate = d;
                          _dateError = null;
                        }),
                      );
                      final endField = AppDateField(
                        label: 'End date',
                        value: _endDate,
                        firstDate: _startDate,
                        errorText: _dateError,
                        onChanged: (d) => setState(() {
                          _endDate = d;
                          _dateError = null;
                        }),
                      );

                      if (constraints.maxWidth < 360 ||
                          MediaQuery.textScalerOf(context).scale(1.0) >= 1.3) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [startField, const SizedBox(height: 12), endField],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: startField),
                          const SizedBox(width: 10),
                          Expanded(child: endField),
                        ],
                      );
                    },
                  )
                else ...[
                  BatchCalendarGrid(
                    currentMonth: _calendarMonth,
                    selectedDates: _selectedDates,
                    onPreviousMonth: () => setState(
                      () => _calendarMonth =
                          DateTime(_calendarMonth.year, _calendarMonth.month - 1, 1),
                    ),
                    onNextMonth: () => setState(
                      () => _calendarMonth =
                          DateTime(_calendarMonth.year, _calendarMonth.month + 1, 1),
                    ),
                    onToggleDate: _toggleDate,
                    onSelectPeakWeekend: _selectPeakWeekend,
                    onSelectAllMonth: _selectAllMonth,
                    onClear: () => setState(() {
                      _selectedDates.clear();
                      _dateError = null;
                    }),
                  ),
                  if (_dateError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _dateError!,
                      style: AppText.caption.copyWith(color: t.danger),
                    ),
                  ],
                  if (sortedDates.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      '${sortedDates.length} active date${sortedDates.length == 1 ? '' : 's'} · ${_formatSpan(sortedDates.first, sortedDates.last)}',
                      style: AppText.label.copyWith(color: t.textPrimary),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final iso in sortedDates.take(16))
                          InputChip(
                            label: Text(
                              _formatDateLabel(iso),
                              style: AppText.caption.copyWith(
                                color: t.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: t.surfaceSubtle,
                            deleteIconColor: t.textMuted,
                            side: BorderSide.none,
                            visualDensity: VisualDensity.compact,
                            onDeleted: () => setState(() => _selectedDates.remove(iso)),
                          ),
                        if (sortedDates.length > 16)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                            child: Text(
                              '+${sortedDates.length - 16} more',
                              style: AppText.caption.copyWith(color: t.textMuted),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Saves these exact ${sortedDates.length} date${sortedDates.length == 1 ? '' : 's'} to the campaign. You can reopen it anytime to update approved dates.',
                      style: AppText.caption.copyWith(color: t.textMuted),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
