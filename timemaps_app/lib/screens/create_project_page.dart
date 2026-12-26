import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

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
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 30));
  bool _isSaving = false;
  String? _nameError;
  String? _clientError;
  String? _dateError;

  @override
  void initState() {
    super.initState();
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

  Future<void> _handleSave() async {
    final name = _nameController.text.trim();
    final client = _selectedClient.trim();
    final nameErr = name.isEmpty ? 'Enter a campaign name.' : null;
    final clientErr = client.isEmpty ? 'Select or type a client brand.' : null;
    final dateErr = _endDate.isBefore(DateTime(_startDate.year, _startDate.month, _startDate.day))
        ? 'End date must be on or after the start date.'
        : null;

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
      startDate: DateFormat('yyyy-MM-dd').format(_startDate),
      endDate: DateFormat('yyyy-MM-dd').format(_endDate),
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

  @override
  Widget build(BuildContext context) {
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
            const SizedBox(height: 14),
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
            ),
          ],
        ),
      ),
    );
  }
}
