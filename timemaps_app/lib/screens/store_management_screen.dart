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
  bool _isLoading = true;
  String? _loadError;
  String _searchQuery = '';
  String _selectedEmirate = 'All';
  String _selectedChain = 'All';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadStores();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStores() async {
    setState(() {
      if (_allStores.isEmpty) _isLoading = true;
      _loadError = null;
    });
    try {
      final stores = await ApiService.getStores();
      if (!mounted) return;
      setState(() {
        _allStores = stores;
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
        _loadError = 'Unable to load store directory. Check your connection and retry.';
      });
    }
  }

  // Always keep 'All' pinned first (fixes alphabetical sort bug).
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
    return _allStores.where((s) {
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
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateStorePage(storeToEdit: store),
      ),
    );
    if (result == true && mounted) {
      _loadStores();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final t = context.tokens;
    final stores = _filteredStores;
    final isFiltered =
        _selectedEmirate != 'All' || _selectedChain != 'All' || _searchQuery.isNotEmpty;

    return AppScreenScaffold(
      title: 'Stores',
      subtitle: '${_allStores.length} active hypermarket branches',
      leading: widget.isEmbedded ? null : const BackButton(),
      bottomClearance: false,
      onRefresh: _loadStores,
      actions: [
        IconButton(
          icon: Icon(Icons.add_rounded, size: 23, color: t.textPrimary),
          tooltip: 'Add store',
          onPressed: () => _openCreateOrEditStore(),
        ),
        const OperatorHeaderButton(),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: AppTextField(
            controller: _searchController,
            hint: 'Search branch, code, chain, or area...',
            prefixIcon: Icon(Icons.search_rounded, size: 18, color: t.textMuted),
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
            onChanged: (val) => setState(() => _searchQuery = val.trim()),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 6)),
        SliverToBoxAdapter(
          child: Row(
            children: [
              Expanded(
                child: SearchableSelectField<String>.compact(
                  label: 'Chain',
                  value: _selectedChain,
                  prefixIcon: Icon(Icons.storefront_outlined, size: 16, color: t.textMuted),
                  options: _availableChains
                      .map((c) => SearchableOption<String>(value: c, label: c))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedChain = val);
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SearchableSelectField<String>.compact(
                  label: 'Emirate',
                  value: _selectedEmirate,
                  prefixIcon: Icon(Icons.location_on_outlined, size: 16, color: t.textMuted),
                  options: _emirates
                      .map((em) => SearchableOption<String>(value: em, label: em))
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
            padding: const EdgeInsetsDirectional.symmetric(vertical: 6, horizontal: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${stores.length} of ${_allStores.length} stores',
                  style: AppText.caption.copyWith(
                    color: t.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (isFiltered)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedEmirate = 'All';
                        _selectedChain = 'All';
                        _searchQuery = '';
                        _searchController.clear();
                      });
                    },
                    child: const Text('Reset'),
                  ),
              ],
            ),
          ),
        ),
        if (_isLoading)
          const SliverToBoxAdapter(child: AppSkeletonList(count: 5))
        else if (_loadError != null)
          SliverToBoxAdapter(
            child: EmptyState.error(
              message: _loadError!,
              onRetry: _loadStores,
            ),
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
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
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
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InitialsAvatar(name: chain, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.storeName,
                        style: AppText.title.copyWith(color: t.textPrimary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$chain · ${store.emirate}${(store.city != null && store.city!.isNotEmpty) ? " · ${store.city}" : ""}',
                        style: AppText.caption.copyWith(color: t.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (codeLabel != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: t.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                      border: Border.all(color: t.borderSubtle),
                    ),
                    child: Text(
                      codeLabel,
                      style: AppText.mono.copyWith(fontSize: 11.0, color: t.textSecondary),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: t.borderSubtle),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 14, 8),
            child: Row(
              children: [
                Expanded(
                  child: _metaPair('Field lead', store.merchandiserLead ?? 'Unassigned', t),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metaPair('SMN contact', store.smnContact ?? 'Unassigned', t),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: t.borderSubtle),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 2, 6, 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    store.contactPerson != null
                        ? 'Manager: ${store.contactPerson}'
                        : 'No manager listed',
                    style: AppText.caption.copyWith(color: t.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (store.contactPhone != null && store.contactPhone!.isNotEmpty)
                  IconButton(
                    icon: Icon(Icons.phone_outlined, size: 19, color: t.textSecondary),
                    tooltip: 'Call store manager',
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
                AppButton.text(
                  label: 'Edit',
                  icon: Icons.edit_outlined,
                  autoWidth: true,
                  height: 36,
                  onPressed: () => _openCreateOrEditStore(store),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metaPair(String label, String value, AppTokens t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.overline.copyWith(letterSpacing: 0.2, color: t.textMuted)),
        const SizedBox(height: 1),
        Text(
          value,
          style: AppText.bodySmall.copyWith(color: t.textPrimary, fontWeight: FontWeight.w500),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
