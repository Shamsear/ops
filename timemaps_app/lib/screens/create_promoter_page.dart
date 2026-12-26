import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class CreatePromoterPage extends StatefulWidget {
  const CreatePromoterPage({super.key});

  @override
  State<CreatePromoterPage> createState() => _CreatePromoterPageState();
}

class _CreatePromoterPageState extends State<CreatePromoterPage> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  String _selectedNationality = 'Filipino';
  List<String> _nationalities = [
    'African',
    'Arabic',
    'Egyptian',
    'Filipino',
    'Indian',
    'Nepalese',
    'Pakistani',
  ];

  String _gender = 'FEMALE';
  bool _isSaving = false;
  String? _nameError;
  String? _phoneError;
  String? _emailError;

  @override
  void initState() {
    super.initState();
    _loadNationalities();
  }

  Future<void> _loadNationalities() async {
    final list = await ApiService.getDistinctNationalities();
    if (mounted && list.isNotEmpty) {
      setState(() {
        _nationalities = {..._nationalities, ...list}.toList()..sort();
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();

    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final nameErr = name.isEmpty ? 'Enter the promoter\'s full name.' : null;
    final phoneErr = phone.isEmpty
        ? 'Enter a UAE mobile phone number.'
        : (digits.length < 7 ? 'Enter a valid phone number.' : null);
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    final emailErr = email.isNotEmpty && !emailRegex.hasMatch(email)
        ? 'Enter a valid email address.'
        : null;

    if (nameErr != null || phoneErr != null || emailErr != null) {
      setState(() {
        _nameError = nameErr;
        _phoneError = phoneErr;
        _emailError = emailErr;
      });
      return;
    }

    setState(() => _isSaving = true);
    final promoter = await ApiService.createPromoter(
      name: name,
      phone: phone,
      email: email.isEmpty ? null : email,
      gender: _gender,
      nationality: _selectedNationality.trim().isEmpty ? null : _selectedNationality.trim(),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (promoter != null) {
      unawaited(NotificationService.show(
        title: 'Promoter registered',
        body: '${promoter.name} added to the active roster.',
      ));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Promoter "${promoter.name}" added to roster.')),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: context.tokens.danger,
          content: const Text('Could not register promoter. Try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return AppScreenScaffold(
      bottomClearance: false,
      leading: const BackButton(),
      title: 'Register promoter',
      subtitle: 'Add field staff to the active roster',
      floatingBottom: StickyActionBar(
        primaryLabel: _isSaving ? 'Registering...' : 'Register promoter',
        primaryIcon: Icons.person_add_outlined,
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
                const SectionHeader(title: 'Personal details', bottomGap: 12),
                AppTextField(
                  controller: _nameController,
                  label: 'Full legal name',
                  hint: 'e.g. Sony Mathew',
                  errorText: _nameError,
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _phoneController,
                  label: 'UAE mobile phone',
                  hint: '+971 50 123 4567',
                  errorText: _phoneError,
                  keyboardType: TextInputType.phone,
                  isMono: true,
                  onChanged: (_) {
                    if (_phoneError != null) setState(() => _phoneError = null);
                  },
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _emailController,
                  label: 'Email (optional)',
                  hint: 'name@imlme.com',
                  errorText: _emailError,
                  keyboardType: TextInputType.emailAddress,
                  onChanged: (_) {
                    if (_emailError != null) setState(() => _emailError = null);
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
                const SectionHeader(title: 'Profile', bottomGap: 12),
                Text('Gender', style: AppText.label.copyWith(color: t.textSecondary)),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'FEMALE', label: Text('Female')),
                    ButtonSegment(value: 'MALE', label: Text('Male')),
                  ],
                  selected: {_gender},
                  showSelectedIcon: false,
                  onSelectionChanged: (sel) {
                    if (sel.isNotEmpty) setState(() => _gender = sel.first);
                  },
                ),
                const SizedBox(height: 14),
                SearchableSelectField<String>(
                  label: 'Nationality',
                  value: _selectedNationality,
                  hintText: 'Select or type nationality',
                  allowCustomValue: true,
                  options: _nationalities
                      .map((n) => SearchableOption<String>(value: n, label: n))
                      .toList(),
                  onChanged: (val) {
                    if (val != null && val != _selectedNationality) {
                      setState(() => _selectedNationality = val);
                    }
                  },
                  onCustomValueSubmitted: (val) {
                    setState(() {
                      _selectedNationality = val;
                      if (!_nationalities.contains(val)) {
                        _nationalities.add(val);
                        _nationalities.sort();
                      }
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
