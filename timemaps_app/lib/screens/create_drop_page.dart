import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import '../widgets/widgets.dart';
import 'create_store_page.dart';

class CreateDropPage extends StatefulWidget {
  final int? preselectedProjectId;
  final int? preselectedStoreId;

  const CreateDropPage({
    super.key,
    this.preselectedProjectId,
    this.preselectedStoreId,
  });

  @override
  State<CreateDropPage> createState() => _CreateDropPageState();
}

class _CreateDropPageState extends State<CreateDropPage> {
  static const List<String> _priorities = [
    'Standard morning',
    'Urgent pre-opening',
    'Mid-day restock',
  ];

  static const List<String> _quickManifestItems = [
    '1x Pop-up display stand',
    '2x Rollup banners',
    '5x Sampling cartons',
    '1x Branded podium',
    'Chiller POSM kit',
    'Leaflets and vouchers',
  ];

  List<ProjectModel> _projects = [];
  List<StoreModel> _stores = [];
  List<UserModel> _supervisors = [];

  ProjectModel? _selectedProject;
  StoreModel? _selectedStore;
  UserModel? _selectedSupervisor;

  DateTime _dropDate = DateTime.now();
  String _priority = _priorities.first;
  final _manifestController = TextEditingController();
  final _accessNotesController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _projectError;
  String? _storeError;
  String? _supervisorError;
  String? _manifestError;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadFormData();
  }

  @override
  void dispose() {
    _manifestController.dispose();
    _accessNotesController.dispose();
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
        ApiService.getSupervisors(),
      ]);
      if (!mounted) return;
      setState(() {
        _projects = results[0] as List<ProjectModel>;
        _stores = results[1] as List<StoreModel>;
        _supervisors = results[2] as List<UserModel>;

        final prevProjectId = _selectedProject?.id ?? widget.preselectedProjectId;
        if (prevProjectId != null) {
          _selectedProject =
              _projects.where((p) => p.id == prevProjectId).firstOrNull;
        }
        _selectedProject ??= _projects.isNotEmpty ? _projects.first : null;

        final prevStoreId = _selectedStore?.id ?? widget.preselectedStoreId;
        if (prevStoreId != null) {
          _selectedStore = _stores.where((s) => s.id == prevStoreId).firstOrNull;
        }
        _selectedStore ??= _stores.isNotEmpty ? _stores.first : null;

        _selectedSupervisor = _selectedSupervisor != null
            ? (_supervisors.where((s) => s.id == _selectedSupervisor!.id).firstOrNull ??
                (_supervisors.isNotEmpty ? _supervisors.first : null))
            : (_supervisors.isNotEmpty ? _supervisors.first : null);
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Unable to load projects, stores, or supervisors.';
      });
    }
  }

  void _toggleManifestItem(String item) {
    final current = _manifestController.text.trim();
    final parts = current
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.any((e) => e.toLowerCase() == item.toLowerCase())) {
      parts.removeWhere((e) => e.toLowerCase() == item.toLowerCase());
    } else {
      parts.add(item);
    }
    setState(() {
      _manifestController.text = parts.join(', ');
      _manifestError = null;
    });
  }

  String _composeDeliveryNotes() {
    final access = _accessNotesController.text.trim();
    if (access.isEmpty) return 'Priority: $_priority';
    return 'Priority: $_priority | $access';
  }

  Future<void> _handleSave() async {
    final manifest = _manifestController.text.trim();
    final projErr = _selectedProject == null ? 'Select a campaign.' : null;
    final storeErr = _selectedStore == null ? 'Select a destination store.' : null;
    final supErr = _selectedSupervisor == null ? 'Assign a supervisor.' : null;
    final manErr = manifest.isEmpty ? 'List at least one item to deliver.' : null;

    if (projErr != null || storeErr != null || supErr != null || manErr != null) {
      setState(() {
        _projectError = projErr;
        _storeError = storeErr;
        _supervisorError = supErr;
        _manifestError = manErr;
      });
      return;
    }

    setState(() => _isSaving = true);
    final success = await ApiService.createDrop(
      projectId: _selectedProject!.id,
      storeId: _selectedStore!.id,
      supervisorId: _selectedSupervisor!.id,
      scheduledDate: DateFormat('yyyy-MM-dd').format(_dropDate),
      itemsManifest: manifest,
      deliveryNotes: _composeDeliveryNotes(),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      unawaited(NotificationService.show(
        title: 'Drop dispatched',
        body: '${_selectedStore!.storeName} · ${DateFormat('d MMM').format(_dropDate)}',
      ));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Drop dispatched to ${_selectedStore!.storeName}.')),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: context.tokens.danger,
          content: const Text('Could not dispatch drop. Check connection and try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedItems = _manifestController.text
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();

    return AppScreenScaffold(
      bottomClearance: false,
      leading: const BackButton(),
      title: 'Morning drop-off',
      subtitle: 'Dispatch stands, POSM, and stock to a venue',
      floatingBottom: StickyActionBar(
        summaryText: _selectedStore != null
            ? '${_selectedStore!.retailer} · ${_selectedStore!.emirate} · ${DateFormat("d MMM").format(_dropDate)}'
            : null,
        primaryLabel: _isSaving ? 'Dispatching...' : 'Dispatch drop',
        primaryIcon: Icons.local_shipping_outlined,
        primaryLoading: _isSaving,
        onPrimaryPressed: _isSaving || _isLoading ? null : _handleSave,
      ),
      body: _isLoading
          ? const AppSkeletonList(count: 3)
          : _loadError != null
              ? EmptyState.error(message: _loadError!, onRetry: _loadFormData)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: 'Destination',
                            bottomGap: 12,
                            trailing: AppButton.text(
                              label: 'New store',
                              icon: Icons.add_rounded,
                              autoWidth: true,
                              height: 36,
                              onPressed: () async {
                                final created = await Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const CreateStorePage()),
                                );
                                if (created == true && mounted) _loadFormData();
                              },
                            ),
                          ),
                          SearchableSelectField<ProjectModel>(
                            label: 'Campaign',
                            value: _selectedProject,
                            errorText: _projectError,
                            options: _projects
                                .map((p) => SearchableOption<ProjectModel>(
                                      value: p,
                                      label: p.name,
                                      subtitle: p.clientName.isNotEmpty ? p.clientName : 'Direct client',
                                    ))
                                .toList(),
                            onChanged: (p) => setState(() {
                              _selectedProject = p;
                              _projectError = null;
                            }),
                          ),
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
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SectionHeader(title: 'Dispatch details', bottomGap: 12),
                          SearchableSelectField<UserModel>(
                            label: 'Assigned supervisor',
                            value: _selectedSupervisor,
                            errorText: _supervisorError,
                            options: _supervisors
                                .map((u) => SearchableOption<UserModel>(
                                      value: u,
                                      label: u.name,
                                      subtitle: '${u.phone} · ${formatRoleLabel(u.role)}',
                                    ))
                                .toList(),
                            onChanged: (u) => setState(() {
                              _selectedSupervisor = u;
                              _supervisorError = null;
                            }),
                          ),
                          const SizedBox(height: 14),
                          AppDateField(
                            label: 'Drop-off date',
                            value: _dropDate,
                            firstDate: today,
                            onChanged: (picked) => setState(() => _dropDate = picked),
                          ),
                          const SizedBox(height: 14),
                          Text('Priority window', style: AppText.label.copyWith(color: t.textSecondary)),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: _priorities
                                .map((p) => FilterPill(
                                      label: p,
                                      isSelected: _priority == p,
                                      onTap: () => setState(() => _priority = p),
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SectionHeader(title: 'Items manifest', bottomGap: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: _quickManifestItems.map((item) {
                              final selected = selectedItems.contains(item.toLowerCase());
                              return FilterPill(
                                label: item,
                                isSelected: selected,
                                onTap: () => _toggleManifestItem(item),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          AppTextField(
                            controller: _manifestController,
                            label: 'Manifest list',
                            hint: 'e.g. 1x Pop-up display stand, 2x Rollup banners',
                            errorText: _manifestError,
                            maxLines: 3,
                            onChanged: (_) => setState(() => _manifestError = null),
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            controller: _accessNotesController,
                            label: 'Loading bay and access notes (optional)',
                            hint: 'e.g. Enter via Loading Bay 3; gate pass at security desk',
                            maxLines: 2,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}
