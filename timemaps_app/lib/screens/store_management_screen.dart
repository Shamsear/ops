import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'create_store_page.dart';

class StoreManagementScreen extends StatefulWidget {
  final bool isEmbedded;
  const StoreManagementScreen({super.key, this.isEmbedded = false});

  @override
  State<StoreManagementScreen> createState() => _StoreManagementScreenState();
}

class _StoreManagementScreenState extends State<StoreManagementScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static const List<String> _emirates = [
    'All',
    'Dubai',
    'Abu Dhabi',
    'Sharjah',
    'Ajman',
    'Al Ain',
    'Ras Al Khaimah',
    'Fujairah',
    'Umm Al Quwain',
  ];

  List<StoreModel> _allStores = [];
  List<ProjectModel> _projects = [];
  Map<int, Set<int>> _storeIdsByProject = {};
  bool _isLoading = true;
  bool _silentReloadQueued = false;
  String? _loadError;
  String _searchQuery = '';
  String _selectedEmirate = 'All';
  String _selectedChain = 'All';
  int _selectedProjectId = 0; // 0 = All projects
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    ApiService.storesVersion.addListener(_queueSilentReload);
    ApiService.schedulesVersion.addListener(_queueSilentReload);
    ApiService.masterDataVersion.addListener(_queueSilentReload);
    _loadStores();
  }

  @override
  void dispose() {
    ApiService.storesVersion.removeListener(_queueSilentReload);
    ApiService.schedulesVersion.removeListener(_queueSilentReload);
    ApiService.masterDataVersion.removeListener(_queueSilentReload);
    _searchController.dispose();
    super.dispose();
  }

  void _queueSilentReload() {
    if (!mounted || _silentReloadQueued) return;
    _silentReloadQueued = true;
    Future.microtask(() {
      _silentReloadQueued = false;
      if (mounted) _loadStores(silent: true, forceRefresh: true);
    });
  }

  Future<void> _loadStores({bool silent = false, bool forceRefresh = false}) async {
    if (!silent && _allStores.isEmpty) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    } else if (_loadError != null) {
      setState(() => _loadError = null);
    }
    try {
      final results = await Future.wait([
        ApiService.getStores(forceRefresh: forceRefresh),
        ApiService.getProjects().catchError((_) => _projects),
        ApiService.getProjectAssignmentStats(),
      ]);
      if (!mounted) return;
      final stats = results[2] as ProjectAssignmentStats;
      setState(() {
        _allStores = results[0] as List<StoreModel>;
        _projects = results[1] as List<ProjectModel>;
        _storeIdsByProject = stats.storeIdsByProject;
        if (_selectedProjectId != 0 && !_projects.any((p) => p.id == _selectedProjectId)) {
          _selectedProjectId = 0;
        }
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (!silent || _allStores.isEmpty) _loadError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (!silent || _allStores.isEmpty) {
          _loadError = 'Unable to load store directory. Check your connection and retry.';
        }
      });
    }
  }

  List<String> get _availableChains {
    final chains = <String>{};
    for (final s in _allStores) {
      final c = s.chain ?? s.retailer;
      if (c.isNotEmpty) chains.add(c);
    }
    final sorted = chains.toList()..sort();
    return ['All', ...sorted];
  }

  List<StoreModel> get _filteredStores {
    final q = _searchQuery.toLowerCase();
    final projectStores =
        _selectedProjectId == 0 ? null : (_storeIdsByProject[_selectedProjectId] ?? const <int>{});
    return _allStores.where((s) {
      if (projectStores != null && !projectStores.contains(s.id)) return false;
      if (_selectedEmirate != 'All' && s.emirate != _selectedEmirate) return false;
      if (_selectedChain != 'All' && (s.chain ?? s.retailer) != _selectedChain) return false;
      if (q.isNotEmpty) {
        final matchName = s.storeName.toLowerCase().contains(q);
        final matchCode = (s.customerCode ?? '').toLowerCase().contains(q);
        final matchChain = (s.chain ?? s.retailer).toLowerCase().contains(q);
        final matchCity = (s.city ?? '').toLowerCase().contains(q);
        if (!matchName && !matchCode && !matchChain && !matchCity) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openCreateOrEditStore([StoreModel? store]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CreateStorePage(storeToEdit: store)),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final t = context.tokens;
    final stores = _filteredStores;
    final isFiltered = _selectedProjectId != 0 ||
        _selectedEmirate != 'All' ||
        _selectedChain != 'All' ||
        _searchQuery.isNotEmpty;

    return AppScreenScaffold(
      title: 'Stores',
      subtitle: '${_allStores.length} active hypermarket branches',
      leading: widget.isEmbedded ? null : const BackButton(),
      bottomClearance: widget.isEmbedded,
      onRefresh: () => _loadStores(silent: true, forceRefresh: true),
      actions: [
        IconButton(
          icon: Icon(Icons.add_rounded, size: 24, color: t.textPrimary),
          tooltip: 'Add store',
          onPressed: () => _openCreateOrEditStore(),
        ),
        const OperatorHeaderButton(),
      ],
      slivers: [
        SliverToBoxAdapter(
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
                hintText: 'Search branch, code, chain, or area...',
                prefixIcon: Icon(Icons.search_rounded, size: 20, color: t.textMuted),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
              onChanged: (val) => setState(() => _searchQuery = val.trim()),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
        SliverToBoxAdapter(
          child: Builder(
            builder: (_) {
              final nameCounts = <String, int>{};
              for (final p in _projects) {
                final k = p.name.trim().toLowerCase();
                nameCounts[k] = (nameCounts[k] ?? 0) + 1;
              }
              return SearchableSelectField<int>.compact(
                label: 'Project',
                value: _projects.any((p) => p.id == _selectedProjectId) ? _selectedProjectId : 0,
                prefixIcon: Icon(Icons.campaign_outlined, size: 17, color: t.textMuted),
                options: [
                  const SearchableOption<int>(value: 0, label: 'All projects'),
                  ..._projects.map((p) {
                    final isDup = (nameCounts[p.name.trim().toLowerCase()] ?? 0) > 1;
                    final stCount = _storeIdsByProject[p.id]?.length ?? 0;
                    final parts = <String>[
                      if (p.projectCode?.isNotEmpty == true) p.projectCode!
                      else if (isDup) '#${p.id}',
                      if (p.clientName.isNotEmpty) p.clientName,
                      '$stCount store${stCount == 1 ? '' : 's'}',
                    ];
                    return SearchableOption<int>(
                      value: p.id,
                      label: p.name,
                      subtitle: parts.join(' · '),
                    );
                  }),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedProjectId = val);
                },
              );
            },
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
        SliverToBoxAdapter(
          child: Row(
            children: [
              Expanded(
                child: SearchableSelectField<String>.compact(
                  label: 'Chain',
                  value: _selectedChain,
                  prefixIcon: Icon(Icons.storefront_outlined, size: 17, color: t.textMuted),
                  options: _availableChains
                      .map(
                        (c) => SearchableOption<String>(
                          value: c,
                          label: c == 'All' ? 'All chains' : c,
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedChain = val);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SearchableSelectField<String>.compact(
                  label: 'Emirate',
                  value: _selectedEmirate,
                  prefixIcon: Icon(Icons.location_on_outlined, size: 17, color: t.textMuted),
                  options: _emirates
                      .map(
                        (em) => SearchableOption<String>(
                          value: em,
                          label: em == 'All' ? 'All emirates' : em,
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedEmirate = val);
                  },
                ),
              ),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(vertical: 8, horizontal: 4),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  '${stores.length} of ${_allStores.length} stores',
                  style: AppText.caption.copyWith(color: t.textMuted),
                ),
                if (isFiltered)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedProjectId = 0;
                        _selectedEmirate = 'All';
                        _selectedChain = 'All';
                        _searchQuery = '';
                        _searchController.clear();
                      });
                    },
                    child: const Text('Reset filters'),
                  ),
              ],
            ),
          ),
        ),
        if (_isLoading)
          const SliverToBoxAdapter(child: AppSkeletonList(count: 4))
        else if (_loadError != null)
          SliverToBoxAdapter(
            child: EmptyState.error(message: _loadError!, onRetry: _loadStores),
          )
        else if (stores.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.storefront_outlined,
              title: 'No stores match',
              description: 'Adjust filters or register a new supermarket branch.',
              actionLabel: isFiltered ? 'Reset filters' : 'Add store',
              onAction: () {
                if (isFiltered) {
                  setState(() {
                    _selectedProjectId = 0;
                    _selectedEmirate = 'All';
                    _selectedChain = 'All';
                    _searchQuery = '';
                    _searchController.clear();
                  });
                } else {
                  _openCreateOrEditStore();
                }
              },
            ),
          )
        else
          SliverList.separated(
            itemCount: stores.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (ctx, idx) => _buildStoreCard(stores[idx], t),
          ),
      ],
    );
  }

  Widget _buildStoreCard(StoreModel store, AppTokens t) {
    final chain = store.chain ?? store.retailer;
    final codeLabel = store.customerCode != null
        ? '#${store.customerCode}'
        : (store.branchCode != null ? 'Br ${store.branchCode}' : null);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InitialsAvatar(
                name: store.storeName.toLowerCase().contains('lulu') ? 'Lulu' : chain,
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
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '$chain · ${store.emirate}${(store.city != null && store.city!.isNotEmpty) ? " · ${store.city}" : ""}',
                          style: AppText.caption.copyWith(color: t.textSecondary),
                          softWrap: true,
                        ),
                        if (codeLabel != null)
                          StatusBadge(
                            label: codeLabel,
                            variant: StatusVariant.info,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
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
                LayoutBuilder(
                  builder: (context, constraints) {
                    final a = _metaPair('Field lead', store.merchandiserLead ?? 'Unassigned', t);
                    final b = _metaPair('SMN contact', store.smnContact ?? 'Unassigned', t);
                    if (constraints.maxWidth < 300 ||
                        MediaQuery.textScalerOf(context).scale(1.0) >= 1.35) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [a, const SizedBox(height: 8), b],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: a),
                        const SizedBox(width: 12),
                        Expanded(child: b),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  store.contactPerson != null
                      ? 'Manager: ${store.contactPerson}'
                      : 'No branch manager listed',
                  style: AppText.caption.copyWith(color: t.textMuted),
                  softWrap: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (store.contactPhone != null && store.contactPhone!.isNotEmpty) ...[
                Expanded(
                  child: AppButton.secondary(
                    label: 'Call',
                    icon: Icons.phone_rounded,
                    height: 44,
                    singleLine: true,
                    padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 10),
                    onPressed: () async {
                      final cleanPhone = store.contactPhone!.replaceAll(RegExp(r'[^0-9+]'), '');
                      if (cleanPhone.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('No valid phone number available.')),
                        );
                        return;
                      }
                      final uri = Uri.parse('tel:$cleanPhone');
                      try {
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri);
                        } else if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Unable to call ${store.contactPhone}.')),
                          );
                        }
                      } catch (_) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Unable to call ${store.contactPhone}.')),
                          );
                        }
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: AppButton.secondary(
                  label: 'Edit store',
                  icon: Icons.edit_rounded,
                  height: 44,
                  singleLine: true,
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 10),
                  onPressed: () => _openCreateOrEditStore(store),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metaPair(String label, String value, AppTokens t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.caption.copyWith(color: t.textMuted)),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppText.bodySmall.copyWith(
            color: t.textPrimary,
            fontWeight: FontWeight.w600,
          ),
          softWrap: true,
        ),
      ],
    );
  }
}
