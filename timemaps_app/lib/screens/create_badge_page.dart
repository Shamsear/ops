import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class CreateBadgePage extends StatefulWidget {
  final int? preselectedStoreId;
  final int? preselectedProjectId;
  final String? preselectedPromoterName;

  const CreateBadgePage({
    super.key,
    this.preselectedStoreId,
    this.preselectedProjectId,
    this.preselectedPromoterName,
  });

  @override
  State<CreateBadgePage> createState() => _CreateBadgePageState();
}

class _CreateBadgePageState extends State<CreateBadgePage> {
  final List<String> _emirates = [
    'Dubai',
    'Abu Dhabi',
    'Sharjah',
    'Ajman',
    'Al Ain',
    'Ras Al Khaimah',
    'Fujairah',
    'Umm Al Quwain',
  ];

  static const List<String> _statusOptions = [
    'Pending from Recruitment',
    'Documents ready for collection',
    'Submitted',
    'Pending with HR',
    'Pending with security',
    'Approved',
    'Rejected',
  ];

  final _promoterNameController = TextEditingController();
  late final TextEditingController _submittedByController;
  final _badgeNumberController = TextEditingController();
  final _notesController = TextEditingController();

  List<ProjectModel> _projects = [];
  List<StoreModel> _stores = [];
  List<PromoterModel> _promoters = [];

  ProjectModel? _selectedProject;
  StoreModel? _selectedStore;
  String _selectedEmirate = 'Dubai';
  String _selectedStatus = 'Pending from Recruitment';
  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;
  String? _promoterError;
  String? _projectError;
  String? _storeError;

  @override
  void initState() {
    super.initState();
    _submittedByController = TextEditingController(
      text: ApiService.currentUser?.name ?? '',
    );
    if (widget.preselectedPromoterName != null) {
      _promoterNameController.text = widget.preselectedPromoterName!;
    }
    _loadFormData();
  }

  @override
  void dispose() {
    _promoterNameController.dispose();
    _submittedByController.dispose();
    _badgeNumberController.dispose();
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
        if (_selectedStore != null && _selectedStore!.emirate.trim().isNotEmpty) {
          if (!_emirates.contains(_selectedStore!.emirate)) {
            _emirates.add(_selectedStore!.emirate);
          }
          _selectedEmirate = _selectedStore!.emirate;
        }
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Unable to load form options. Check connection and retry.';
      });
    }
  }

  Future<void> _handleSave() async {
    final promoterName = _promoterNameController.text.trim();
    final promErr = promoterName.isEmpty ? 'Select or type a promoter name.' : null;
    final projErr = _selectedProject == null ? 'Select a campaign.' : null;
    final storeErr = _selectedStore == null ? 'Select a store.' : null;

    if (promErr != null || projErr != null || storeErr != null) {
      setState(() {
        _promoterError = promErr;
        _projectError = projErr;
        _storeError = storeErr;
      });
      return;
    }

    setState(() => _isSaving = true);
    final matchedPromoter = _promoters
        .where((p) => p.name.trim().toLowerCase() == promoterName.toLowerCase())
        .firstOrNull;

    final badge = await ApiService.createBadge(
      promoterName: promoterName,
      promoterId: matchedPromoter?.id,
      projectId: _selectedProject!.id,
      storeId: _selectedStore!.id,
      emirate: _selectedEmirate,
      status: _selectedStatus,
      submittedBy: _submittedByController.text.trim().isEmpty
          ? (ApiService.currentUser?.name ?? 'Operations')
          : _submittedByController.text.trim(),
      badgeNumber: _badgeNumberController.text.trim().isEmpty
          ? null
          : _badgeNumberController.text.trim(),
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (badge != null) {
      unawaited(NotificationService.show(
        title: 'Badge application submitted',
        body: '$promoterName · ${_selectedStore!.storeName}',
      ));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Badge application submitted for $promoterName.')),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: context.tokens.danger,
          content: const Text('Could not submit badge application. Try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScreenScaffold(
      bottomClearance: false,
      leading: const BackButton(),
      title: 'Store badge application',
      subtitle: 'Submit security clearance and gate pass details',
      floatingBottom: StickyActionBar(
        primaryLabel: _isSaving ? 'Submitting...' : 'Submit application',
        primaryIcon: Icons.badge_outlined,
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
                          const SectionHeader(title: 'Staff and campaign', bottomGap: 12),
                          SearchableSelectField<String>(
                            label: 'Promoter full name',
                            value: _promoterNameController.text.isEmpty
                                ? null
                                : _promoterNameController.text,
                            hintText: 'Select or type promoter name',
                            errorText: _promoterError,
                            allowCustomValue: true,
                            options: _promoters
                                .map((p) => SearchableOption<String>(
                                      value: p.name,
                                      label: p.name,
                                      subtitle: [
                                        if (p.phone.trim().isNotEmpty) p.phone.trim(),
                                        if (p.nationality != null && p.nationality!.trim().isNotEmpty)
                                          p.nationality!.trim(),
                                      ].join(' · '),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _promoterNameController.text = val;
                                  _promoterError = null;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 14),
                          SearchableSelectField<ProjectModel>(
                            label: 'Campaign',
                            value: _selectedProject,
                            errorText: _projectError,
                            options: _projects
                                .map((p) => SearchableOption<ProjectModel>(
                                      value: p,
                                      label: p.name,
                                      subtitle: p.clientName.isNotEmpty
                                          ? p.clientName
                                          : 'Direct client',
                                    ))
                                .toList(),
                            onChanged: (p) => setState(() {
                              _selectedProject = p;
                              _projectError = null;
                            }),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SectionHeader(title: 'Store location', bottomGap: 12),
                          SearchableSelectField<StoreModel>(
                            label: 'Store branch',
                            value: _selectedStore,
                            errorText: _storeError,
                            options: _stores
                                .map((s) => SearchableOption<StoreModel>(
                                      value: s,
                                      label: s.storeName,
                                      subtitle: '${s.retailer} · ${s.emirate}',
                                    ))
                                .toList(),
                            onChanged: (store) => setState(() {
                              _selectedStore = store;
                              _storeError = null;
                              if (store != null && store.emirate.trim().isNotEmpty) {
                                if (!_emirates.contains(store.emirate)) {
                                  _emirates.add(store.emirate);
                                }
                                _selectedEmirate = store.emirate;
                              }
                            }),
                          ),
                          const SizedBox(height: 14),
                          SearchableSelectField<String>(
                            label: 'Emirate',
                            value: _selectedEmirate,
                            options: _emirates
                                .map((em) => SearchableOption<String>(value: em, label: em))
                                .toList(),
                            onChanged: (em) {
                              if (em != null) setState(() => _selectedEmirate = em);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SectionHeader(title: 'Clearance details', bottomGap: 12),
                          SearchableSelectField<String>(
                            label: 'Initial stage',
                            value: _selectedStatus,
                            options: _statusOptions
                                .map((st) => SearchableOption<String>(
                                      value: st,
                                      label: StatusBadge.formatStatusLabel(st),
                                    ))
                                .toList(),
                            onChanged: (st) {
                              if (st != null) setState(() => _selectedStatus = st);
                            },
                          ),
                          const SizedBox(height: 14),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final submitted = AppTextField(
                                controller: _submittedByController,
                                label: 'Submitted by',
                                hint: 'Operator name',
                              );
                              final passNo = AppTextField(
                                controller: _badgeNumberController,
                                label: 'Pass number (optional)',
                                hint: 'LULU-DXB-9842',
                                isMono: true,
                              );
                              if (constraints.maxWidth < 360 ||
                                  MediaQuery.textScalerOf(context).scale(1.0) >= 1.3) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [submitted, const SizedBox(height: 12), passNo],
                                );
                              }
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: submitted),
                                  const SizedBox(width: 10),
                                  Expanded(child: passNo),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            controller: _notesController,
                            label: 'Security notes (optional)',
                            hint: 'e.g. Health card renewal submitted',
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
