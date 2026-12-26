import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class CreateStorePage extends StatefulWidget {
  final StoreModel? storeToEdit;

  const CreateStorePage({super.key, this.storeToEdit});

  @override
  State<CreateStorePage> createState() => _CreateStorePageState();
}

class _CreateStorePageState extends State<CreateStorePage> {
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

  final _storeNameController = TextEditingController();
  final _customerCodeController = TextEditingController();
  final _branchCodeController = TextEditingController();
  final _cityController = TextEditingController();
  final _smnContactController = TextEditingController();
  final _merchandiserLeadController = TextEditingController();
  final _contactPersonController = TextEditingController();
  final _contactPhoneController = TextEditingController();

  String _selectedRetailer = 'Lulu Hypermarket';
  String _selectedEmirate = 'Dubai';
  String? _nameError;
  bool _isSaving = false;

  List<String> _chains = [
    'Lulu Hypermarket',
    'Carrefour',
    'Union Coop',
    'Spinneys',
    'Choithrams',
    'Nesto',
    'Viva',
    'Grandiose',
    'Mair Group',
    'Mark and Save',
  ];

  @override
  void initState() {
    super.initState();
    final s = widget.storeToEdit;
    if (s != null) {
      _storeNameController.text = s.storeName;
      _customerCodeController.text = s.customerCode ?? '';
      _selectedRetailer = (s.chain != null && s.chain!.isNotEmpty) ? s.chain! : s.retailer;
      if (_selectedRetailer.trim().isNotEmpty && !_chains.contains(_selectedRetailer)) {
        _chains = {..._chains, _selectedRetailer}.toList()..sort();
      }
      _branchCodeController.text = s.branchCode ?? '';
      _cityController.text = s.city ?? '';
      _smnContactController.text = s.smnContact ?? '';
      _merchandiserLeadController.text = s.merchandiserLead ?? '';
      _contactPersonController.text = s.contactPerson ?? '';
      _contactPhoneController.text = s.contactPhone ?? '';
      if (s.emirate.trim().isNotEmpty) {
        if (!_emirates.contains(s.emirate)) {
          _emirates.add(s.emirate);
        }
        _selectedEmirate = s.emirate;
      }
    }
    _loadChains();
  }

  Future<void> _loadChains() async {
    final list = await ApiService.getDistinctChains();
    if (!mounted) return;
    setState(() {
      final merged = {..._chains, ...list, if (_selectedRetailer.trim().isNotEmpty) _selectedRetailer}.toList()..sort();
      _chains = merged;
    });
  }

  @override
  void dispose() {
    _storeNameController.dispose();
    _customerCodeController.dispose();
    _branchCodeController.dispose();
    _cityController.dispose();
    _smnContactController.dispose();
    _merchandiserLeadController.dispose();
    _contactPersonController.dispose();
    _contactPhoneController.dispose();
    super.dispose();
  }

  String? _nullIfEmpty(String s) => s.trim().isEmpty ? null : s.trim();

  Future<void> _handleSave() async {
    final name = _storeNameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Enter a store branch name.');
      return;
    }

    setState(() {
      _isSaving = true;
      _nameError = null;
    });

    final retailerVal = _selectedRetailer.trim().isEmpty ? 'Retailer' : _selectedRetailer.trim();
    final StoreModel? store;

    if (widget.storeToEdit != null) {
      store = await ApiService.updateStore(
        storeId: widget.storeToEdit!.id,
        storeName: name,
        retailer: retailerVal,
        emirate: _selectedEmirate,
        customerCode: _nullIfEmpty(_customerCodeController.text),
        chain: retailerVal,
        city: _nullIfEmpty(_cityController.text),
        smnContact: _nullIfEmpty(_smnContactController.text),
        merchandiserLead: _nullIfEmpty(_merchandiserLeadController.text),
        branchCode: _nullIfEmpty(_branchCodeController.text),
        contactPerson: _nullIfEmpty(_contactPersonController.text),
        contactPhone: _nullIfEmpty(_contactPhoneController.text),
      );
    } else {
      store = await ApiService.createStore(
        storeName: name,
        retailer: retailerVal,
        emirate: _selectedEmirate,
        customerCode: _nullIfEmpty(_customerCodeController.text),
        chain: retailerVal,
        city: _nullIfEmpty(_cityController.text),
        smnContact: _nullIfEmpty(_smnContactController.text),
        merchandiserLead: _nullIfEmpty(_merchandiserLeadController.text),
        branchCode: _nullIfEmpty(_branchCodeController.text),
        locationAddress: _nullIfEmpty(_cityController.text),
        contactPerson: _nullIfEmpty(_contactPersonController.text),
        contactPhone: _nullIfEmpty(_contactPhoneController.text),
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (store != null) {
      unawaited(NotificationService.show(
        title: widget.storeToEdit != null ? 'Store updated' : 'Store added',
        body: '${store.storeName} · ${store.emirate}',
      ));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.storeToEdit != null
                ? 'Store "${store.storeName}" updated.'
                : 'Store "${store.storeName}" added to directory.',
          ),
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: context.tokens.danger,
          content: const Text('Could not save store. Check connection and try again.'),
        ),
      );
    }
  }

  Widget _responsivePair(Widget a, Widget b) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 360 || textScale >= 1.3) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [a, const SizedBox(height: 12), b],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: a),
            const SizedBox(width: 10),
            Expanded(child: b),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.storeToEdit != null;

    return AppScreenScaffold(
      bottomClearance: false,
      leading: const BackButton(),
      title: isEditing ? 'Edit store' : 'New store',
      subtitle: isEditing
          ? 'Update branch details and contacts'
          : 'Register a branch in the UAE network',
      floatingBottom: StickyActionBar(
        primaryLabel: _isSaving
            ? 'Saving...'
            : (isEditing ? 'Save changes' : 'Save store'),
        primaryIcon: Icons.storefront_outlined,
        primaryLoading: _isSaving,
        onPrimaryPressed: _isSaving ? null : _handleSave,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(title: 'Branch identity', bottomGap: 12),
                AppTextField(
                  controller: _storeNameController,
                  label: 'Store branch name',
                  hint: 'e.g. Lulu Hypermarket - Al Barsha',
                  errorText: _nameError,
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                ),
                const SizedBox(height: 14),
                SearchableSelectField<String>(
                  label: 'Retailer / chain',
                  value: _selectedRetailer,
                  hintText: 'Select or type chain name',
                  allowCustomValue: true,
                  options: _chains
                      .map((c) => SearchableOption<String>(value: c, label: c))
                      .toList(),
                  onChanged: (val) {
                    if (val != null && val != _selectedRetailer) {
                      setState(() => _selectedRetailer = val);
                    }
                  },
                  onCustomValueSubmitted: (val) {
                    setState(() {
                      _selectedRetailer = val;
                      if (!_chains.contains(val)) {
                        _chains.add(val);
                        _chains.sort();
                      }
                    });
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
                const SectionHeader(title: 'Location and codes', bottomGap: 12),
                SearchableSelectField<String>(
                  label: 'Emirate',
                  value: _selectedEmirate,
                  options: _emirates
                      .map((em) => SearchableOption<String>(value: em, label: em))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedEmirate = val);
                  },
                ),
                const SizedBox(height: 14),
                _responsivePair(
                  AppTextField(
                    controller: _customerCodeController,
                    label: 'Customer code (optional)',
                    hint: '10482',
                    isMono: true,
                  ),
                  AppTextField(
                    controller: _branchCodeController,
                    label: 'Branch code (optional)',
                    hint: 'DXB-04',
                    isMono: true,
                  ),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _cityController,
                  label: 'City / neighborhood',
                  hint: 'e.g. Al Barsha 1',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(title: 'Key contacts', bottomGap: 12),
                _responsivePair(
                  AppTextField(
                    controller: _smnContactController,
                    label: 'SMN contact',
                    hint: 'Account lead name',
                  ),
                  AppTextField(
                    controller: _merchandiserLeadController,
                    label: 'Field lead',
                    hint: 'Lead in charge',
                  ),
                ),
                const SizedBox(height: 14),
                _responsivePair(
                  AppTextField(
                    controller: _contactPersonController,
                    label: 'Branch manager',
                    hint: 'On-site contact',
                  ),
                  AppTextField(
                    controller: _contactPhoneController,
                    label: 'Contact phone',
                    hint: '+971 50 000 0000',
                    keyboardType: TextInputType.phone,
                    isMono: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
