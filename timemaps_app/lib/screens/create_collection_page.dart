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

class CreateCollectionPage extends StatefulWidget {
  final int? preselectedProjectId;
  final int? preselectedStoreId;

  const CreateCollectionPage({
    super.key,
    this.preselectedProjectId,
    this.preselectedStoreId,
  });

  @override
  State<CreateCollectionPage> createState() => _CreateCollectionPageState();
}

class _CreateCollectionPageState extends State<CreateCollectionPage> {
  static const List<String> _depots = [
    'Main Warehouse - Al Quoz',
    'Sharjah Depot',
    'Abu Dhabi Hub',
  ];

  static const List<String> _quickItems = [
    'Full stand teardown',
    '1x Pop-up display stand',
    '2x Rollup banners',
    'Remaining stock and samples',
    'Podium and brochure racks',
    'Complete venue clearance',
  ];

  List<ProjectModel> _projects = [];
  List<StoreModel> _stores = [];
  List<UserModel> _supervisors = [];

  ProjectModel? _selectedProject;
  StoreModel? _selectedStore;
  UserModel? _selectedSupervisor;

  DateTime _collectionDate = DateTime.now().add(const Duration(days: 4));
  String _destinationDepot = _depots.first;
  final _itemsController = TextEditingController();
  final _teardownNotesController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _projectError;
  String? _storeError;
  String? _supervisorError;
  String? _itemsError;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadFormData();
  }

  @override
  void dispose() {
    _itemsController.dispose();
    _teardownNotesController.dispose();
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

  void _toggleItem(String item) {
    final parts = _itemsController.text
        .trim()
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
      _itemsController.text = parts.join(', ');
      _itemsError = null;
    });
  }

  String _composeCollectionNotes() {
    final notes = _teardownNotesController.text.trim();
    if (notes.isEmpty) return 'Depot: $_destinationDepot';
    return 'Depot: $_destinationDepot | $notes';
  }

  Future<void> _handleSave() async {
    final items = _itemsController.text.trim();
    final projErr = _selectedProject == null ? 'Select a campaign.' : null;
    final storeErr = _selectedStore == null ? 'Select a store.' : null;
    final supErr = _selectedSupervisor == null ? 'Assign a supervisor.' : null;
    final itemsErr = items.isEmpty ? 'List at least one item to collect.' : null;

    if (projErr != null || storeErr != null || supErr != null || itemsErr != null) {
      setState(() {
        _projectError = projErr;
        _storeError = storeErr;
        _supervisorError = supErr;
        _itemsError = itemsErr;
      });
      return;
    }

    setState(() => _isSaving = true);
    final success = await ApiService.createCollection(
      projectId: _selectedProject!.id,
      storeId: _selectedStore!.id,
      supervisorId: _selectedSupervisor!.id,
      scheduledDate: DateFormat('yyyy-MM-dd').format(_collectionDate),
      itemsToCollect: items,
      collectionNotes: _composeCollectionNotes(),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      unawaited(NotificationService.show(
        title: 'Collection booked',
        body: '${_selectedStore!.storeName} · ${DateFormat('d MMM').format(_collectionDate)}',
      ));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Collection booked from ${_selectedStore!.storeName}.')),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: context.tokens.danger,
          content: const Text('Could not book collection. Check connection and try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedItems = _itemsController.text
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();

    return AppScreenScaffold(
      bottomClearance: false,
      leading: const BackButton(),
      title: 'Return collection',
      subtitle: 'Schedule fixture teardown and warehouse return',
      floatingBottom: StickyActionBar(
        summaryText: _selectedStore != null
            ? '${_selectedStore!.retailer} · ${_selectedStore!.emirate} · ${DateFormat("d MMM").format(_collectionDate)}'
            : null,
        primaryLabel: _isSaving ? 'Booking...' : 'Book collection',
        primaryIcon: Icons.repeat_rounded,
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
                            title: 'Pickup venue',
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
                          const SectionHeader(title: 'Retrieval assignment', bottomGap: 12),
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
                            label: 'Collection date',
                            value: _collectionDate,
                            firstDate: today,
                            onChanged: (picked) => setState(() => _collectionDate = picked),
                          ),
                          const SizedBox(height: 14),
                          Text('Return depot', style: AppText.label.copyWith(color: t.textSecondary)),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: _depots
                                .map((d) => FilterPill(
                                      label: d,
                                      isSelected: _destinationDepot == d,
                                      onTap: () => setState(() => _destinationDepot = d),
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
                          const SectionHeader(title: 'Items to collect', bottomGap: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: _quickItems.map((item) {
                              final selected = selectedItems.contains(item.toLowerCase());
                              return FilterPill(
                                label: item,
                                isSelected: selected,
                                onTap: () => _toggleItem(item),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          AppTextField(
                            controller: _itemsController,
                            label: 'Collection list',
                            hint: 'e.g. 1x Pop-up display stand, 2x Rollup banners',
                            errorText: _itemsError,
                            maxLines: 3,
                            onChanged: (_) => setState(() => _itemsError = null),
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            controller: _teardownNotesController,
                            label: 'Teardown and clearance notes (optional)',
                            hint: 'e.g. Collect after 22:00 closing; gate pass at manager desk',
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
