import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class PromoterAuditPage extends StatefulWidget {
  final int? promoterId;
  final String? promoterName;
  final String? promoterPhone;
  final int? projectId;
  final int? storeId;
  final String? storeName;

  const PromoterAuditPage({
    super.key,
    this.promoterId,
    this.promoterName,
    this.promoterPhone,
    this.projectId,
    this.storeId,
    this.storeName,
  });

  @override
  State<PromoterAuditPage> createState() => _PromoterAuditPageState();
}

class _PromoterAuditPageState extends State<PromoterAuditPage> {
  List<ProjectModel> _projects = [];
  List<StoreModel> _stores = [];
  List<PromoterModel> _promoters = [];

  ProjectModel? _selectedProject;
  StoreModel? _selectedStore;
  PromoterModel? _selectedPromoter;

  // Honest unrated defaults: supervisor must explicitly score all 4 dimensions.
  int _grooming = 0;
  int _pitch = 0;
  int _engagement = 0;
  int _punctuality = 0;
  final _feedbackController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadFormData();
  }

  @override
  void dispose() {
    _feedbackController.dispose();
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

        if (widget.projectId != null) {
          _selectedProject = _projects.where((p) => p.id == widget.projectId).firstOrNull;
        }
        _selectedProject ??= _projects.isNotEmpty ? _projects.first : null;

        if (widget.storeId != null) {
          _selectedStore = _stores.where((s) => s.id == widget.storeId).firstOrNull;
        }
        _selectedStore ??= _stores.isNotEmpty ? _stores.first : null;

        if (widget.promoterId != null) {
          _selectedPromoter = _promoters.where((p) => p.id == widget.promoterId).firstOrNull;
        }
        if (_selectedPromoter == null && widget.promoterName != null) {
          _selectedPromoter = _promoters
              .where((p) => p.name.toLowerCase() == widget.promoterName!.toLowerCase())
              .firstOrNull;
        }
        _selectedPromoter ??= _promoters.isNotEmpty ? _promoters.first : null;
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
        _loadError = 'Unable to load audit options. Check connection and retry.';
      });
    }
  }

  int get _scoredCount =>
      (_grooming > 0 ? 1 : 0) +
      (_pitch > 0 ? 1 : 0) +
      (_engagement > 0 ? 1 : 0) +
      (_punctuality > 0 ? 1 : 0);

  bool get _allScored => _scoredCount == 4;

  double get _overallScore {
    if (_scoredCount == 0) return 0;
    return (_grooming + _pitch + _engagement + _punctuality) / _scoredCount;
  }

  Future<void> _handleSubmit() async {
    if (!_allScored ||
        _selectedProject == null ||
        _selectedStore == null ||
        _selectedPromoter == null) {
      return;
    }

    setState(() => _isSaving = true);
    final success = await ApiService.submitEvaluation(
      projectId: _selectedProject!.id,
      storeId: _selectedStore!.id,
      promoterId: _selectedPromoter!.id,
      supervisorId: ApiService.currentUser?.id ?? 1,
      grooming: _grooming,
      pitch: _pitch,
      engagement: _engagement,
      punctuality: _punctuality,
      feedback: _feedbackController.text.trim().isEmpty ? null : _feedbackController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      AppHaptics.confirm();
      unawaited(NotificationService.show(
        title: 'Audit submitted',
        body: '${_selectedPromoter!.name} scored ${_overallScore.toStringAsFixed(1)} / 5.0.',
      ));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Audit submitted for ${_selectedPromoter!.name} (${_overallScore.toStringAsFixed(1)} / 5.0).',
          ),
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: context.tokens.danger,
          content: const Text('Could not submit audit. Try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final canSubmit = !_isSaving &&
        !_isLoading &&
        _allScored &&
        _selectedPromoter != null &&
        _selectedStore != null &&
        _selectedProject != null;

    return AppScreenScaffold(
      bottomClearance: false,
      leading: const BackButton(),
      title: 'Promoter audit',
      subtitle: _selectedPromoter?.name ?? 'Score field performance',
      actions: [
        if (_scoredCount > 0)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: Center(
              child: StatusBadge(
                label: _overallScore.toStringAsFixed(1),
                icon: Icons.star_rounded,
                variant: _overallScore >= 4.0 ? StatusVariant.success : StatusVariant.warning,
              ),
            ),
          ),
      ],
      floatingBottom: StickyActionBar(
        summaryText: _allScored
            ? '${_selectedPromoter?.name ?? "Promoter"} · ${_overallScore.toStringAsFixed(1)} / 5.0'
            : 'Rate all 4 criteria ($_scoredCount/4)',
        primaryLabel: _isSaving ? 'Submitting...' : 'Submit scorecard',
        primaryIcon: Icons.check_rounded,
        primaryLoading: _isSaving,
        onPrimaryPressed: canSubmit ? _handleSubmit : null,
      ),
      body: _isLoading
          ? const AppSkeletonList(count: 3)
          : _loadError != null
              ? EmptyState.error(message: _loadError!, onRetry: _loadFormData)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Live radial score gauge hero card
                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          ProgressRing(
                            progress: _overallScore / 5.0,
                            size: 68,
                            strokeWidth: 7,
                            color: _scoredCount == 0
                                ? t.borderStrong
                                : (_overallScore >= 4.0 ? t.success : t.warning),
                            trackColor: t.surfaceSubtle,
                            center: AnimatedRollingNumber(
                              value: _overallScore,
                              fractionDigits: 1,
                              style: AppText.title.copyWith(
                                fontWeight: FontWeight.w800,
                                color: t.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _scoredCount == 0
                                      ? 'Scorecard ready'
                                      : (_overallScore >= 4.5
                                          ? 'Excellent execution'
                                          : (_overallScore >= 3.5
                                              ? 'Solid performance'
                                              : 'Needs coaching')),
                                  style: AppText.title.copyWith(color: t.textPrimary),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$_scoredCount of 4 criteria rated',
                                  style: AppText.caption.copyWith(color: t.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SectionHeader(title: 'Audit target', bottomGap: 12),
                          SearchableSelectField<PromoterModel>(
                            label: 'Promoter',
                            value: _selectedPromoter,
                            options: _promoters
                                .map((p) => SearchableOption<PromoterModel>(
                                      value: p,
                                      label: p.name,
                                      subtitle:
                                          '${p.phone}${p.nationality != null ? " · ${p.nationality}" : ""}',
                                    ))
                                .toList(),
                            onChanged: (p) => setState(() => _selectedPromoter = p),
                          ),
                          const SizedBox(height: 14),
                          SearchableSelectField<StoreModel>(
                            label: 'Store',
                            value: _selectedStore,
                            options: _stores
                                .map((s) => SearchableOption<StoreModel>(
                                      value: s,
                                      label: s.storeName,
                                      subtitle: '${s.retailer} · ${s.emirate}',
                                    ))
                                .toList(),
                            onChanged: (s) => setState(() => _selectedStore = s),
                          ),
                          const SizedBox(height: 14),
                          SearchableSelectField<ProjectModel>(
                            label: 'Campaign',
                            value: _selectedProject,
                            options: _projects
                                .map((p) => SearchableOption<ProjectModel>(
                                      value: p,
                                      label: p.name,
                                      subtitle: p.clientName.isNotEmpty
                                          ? p.clientName
                                          : 'Direct client',
                                    ))
                                .toList(),
                            onChanged: (p) => setState(() => _selectedProject = p),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SectionHeader(title: 'Scoring criteria', bottomGap: 12),
                          _buildCriteriaRow(
                            title: 'Uniform grooming and badge',
                            description: 'Ironed uniform, visible badge, tidy footwear',
                            score: _grooming,
                            onChanged: (v) => setState(() => _grooming = v),
                            t: t,
                          ),
                          Divider(height: 24, color: t.borderSubtle),
                          _buildCriteriaRow(
                            title: 'Product pitch and brand script',
                            description: 'Accurate benefits, pricing, objection handling',
                            score: _pitch,
                            onChanged: (v) => setState(() => _pitch = v),
                            t: t,
                          ),
                          Divider(height: 24, color: t.borderSubtle),
                          _buildCriteriaRow(
                            title: 'Shopper engagement',
                            description: 'Active posture, greeting, sample handovers',
                            score: _engagement,
                            onChanged: (v) => setState(() => _engagement = v),
                            t: t,
                          ),
                          Divider(height: 24, color: t.borderSubtle),
                          _buildCriteriaRow(
                            title: 'Punctuality and stand hygiene',
                            description: 'On-time arrival, clean tray, neat POSM',
                            score: _punctuality,
                            onChanged: (v) => setState(() => _punctuality = v),
                            t: t,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: AppTextField(
                        controller: _feedbackController,
                        label: 'Coaching notes (optional)',
                        hint: 'Record strengths and one concrete follow-up action.',
                        maxLines: 3,
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildCriteriaRow({
    required String title,
    required String description,
    required int score,
    required ValueChanged<int> onChanged,
    required AppTokens t,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: AppText.bodyBold.copyWith(color: t.textPrimary),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              score == 0 ? 'Unrated' : '$score / 5',
              style: AppText.mono.copyWith(
                fontSize: 11.5,
                color: score == 0
                    ? t.textMuted
                    : (score >= 4 ? t.success : t.warning),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(description, style: AppText.caption.copyWith(color: t.textMuted)),
        const SizedBox(height: 8),
        Row(
          children: List.generate(5, (index) {
            final val = index + 1;
            final isFilled = score > 0 && val <= score;
            return Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: index == 0 ? 0 : 3,
                  end: index == 4 ? 0 : 3,
                ),
                child: Semantics(
                  button: true,
                  selected: score == val,
                  label: '$title $val of 5',
                  child: PressScale(
                    scale: 0.91,
                    child: Material(
                      color: isFilled ? t.warningSoft : t.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: InkWell(
                        onTap: () {
                          AppHaptics.light();
                          onChanged(val);
                        },
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: AnimatedContainer(
                          duration: AppMotion.duration(context, AppMotion.quick),
                          curve: AppMotion.easeOutStrong,
                          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: isFilled
                                ? Border.all(color: t.warning.withValues(alpha: 0.35), width: 1.0)
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedScale(
                                scale: isFilled ? 1.12 : 1.0,
                                duration: AppMotion.duration(context, AppMotion.quick),
                                curve: AppMotion.easeOutStrong,
                                child: Icon(
                                  Icons.star_rounded,
                                  size: 16,
                                  color: isFilled ? t.warning : t.textMuted,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '$val',
                                style: AppText.mono.copyWith(
                                  fontSize: 12,
                                  fontWeight: isFilled ? FontWeight.w700 : FontWeight.w500,
                                  color: isFilled ? t.warning : t.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
