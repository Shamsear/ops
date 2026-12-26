import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../widgets/batch_calendar_grid.dart';
import '../widgets/widgets.dart';
import 'create_schedule_page.dart';

class CreateProjectPage extends StatefulWidget {
  const CreateProjectPage({super.key});

  @override
  State<CreateProjectPage> createState() => _CreateProjectPageState();
}

class _CreateProjectPageState extends State<CreateProjectPage> {
  final _nameController = TextEditingController();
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
    _loadClients();
  }

  Future<void> _loadClients() async {
    final list = await ApiService.getDistinctClients();
    if (mounted && list.isNotEmpty) {
      setState(() {
        _clients = {..._clients, ...list}.toList()..sort();
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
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

    setState(() => _isSaving = true);
    final project = await ApiService.createProject(
      name: name,
      clientName: client,
      startDate: apiStart,
      endDate: apiEnd,
      activeDates: _useCustomDates ? sortedCustomDates : null,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (project != null) {
      unawaited(NotificationService.show(
        title: 'Campaign created',
        body: '${project.name} · ${project.clientName}',
      ));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Campaign "${project.name}" created.')),
      );

      if (_useCustomDates && sortedCustomDates.isNotEmpty) {
        final scheduleNow = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Schedule these dates now?'),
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
          content: const Text('Could not create campaign. Try again.'),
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

    return AppScreenScaffold(
      bottomClearance: false,
      leading: const BackButton(),
      title: 'New campaign',
      subtitle: 'In-store activation or brand roadshow',
      floatingBottom: StickyActionBar(
        primaryLabel: _isSaving ? 'Creating...' : 'Create campaign',
        primaryIcon: Icons.add_rounded,
        primaryLoading: _isSaving,
        onPrimaryPressed: _isSaving ? null : _handleSave,
      ),
      body: AppCard(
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
                  () => _calendarMonth = DateTime(_calendarMonth.year, _calendarMonth.month - 1, 1),
                ),
                onNextMonth: () => setState(
                  () => _calendarMonth = DateTime(_calendarMonth.year, _calendarMonth.month + 1, 1),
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
                  'Saves these exact ${sortedDates.length} date${sortedDates.length == 1 ? '' : 's'} to the campaign. After saving, you can open Batch Shifts pre-filled with them.',
                  style: AppText.caption.copyWith(color: t.textMuted),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
