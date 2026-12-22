import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'empty_state.dart';

class SearchableOption<T> {
  final T value;
  final String label;
  final String? subtitle;

  const SearchableOption({
    required this.value,
    required this.label,
    this.subtitle,
  });
}

class SearchableSelectField<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<SearchableOption<T>> options;
  final ValueChanged<T?> onChanged;
  final String? hintText;
  final String? errorText;
  final Widget? prefixIcon;
  final bool allowCustomValue;
  final ValueChanged<String>? onCustomValueSubmitted;
  final bool isCompact;

  const SearchableSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.hintText,
    this.errorText,
    this.prefixIcon,
    this.allowCustomValue = false,
    this.onCustomValueSubmitted,
    this.isCompact = false,
  });

  const SearchableSelectField.compact({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.hintText,
    this.errorText,
    this.prefixIcon,
    this.allowCustomValue = false,
    this.onCustomValueSubmitted,
  }) : isCompact = true;

  String get _displayLabel {
    final match = options.where((o) => o.value == value).toList();
    if (match.isNotEmpty) {
      return match.first.label;
    }
    if (value != null && value.toString().isNotEmpty) {
      return value.toString();
    }
    return hintText ?? 'Select $label';
  }

  bool get _hasValue {
    if (value == null) return false;
    if (value is String && (value as String).trim().isEmpty) return false;
    return true;
  }

  void _showSelectionSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return _SearchableOptionsSheet<T>(
          label: label,
          currentValue: value,
          options: options,
          allowCustomValue: allowCustomValue,
          onCustomValueSubmitted: onCustomValueSubmitted,
          onSelected: (val) {
            Navigator.pop(ctx);
            onChanged(val);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final hasError = errorText != null && errorText!.isNotEmpty;

    if (isCompact) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showSelectionSheet(context),
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
            child: Center(
              widthFactor: 1.0,
              child: Container(
                constraints: const BoxConstraints(minHeight: 38),
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: _hasValue ? t.borderStrong : t.borderSubtle,
                    width: 1.0,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (prefixIcon != null) ...[
                      prefixIcon!,
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        _displayLabel,
                        style: AppText.label.copyWith(
                          color: _hasValue ? t.textPrimary : t.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.keyboard_arrow_down_rounded, color: t.textMuted, size: 18),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label.isNotEmpty) ...[
          Text(
            label,
            style: AppText.label.copyWith(color: t.textSecondary),
          ),
          const SizedBox(height: 6),
        ],
        Material(
          color: t.surface,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: InkWell(
            onTap: () => _showSelectionSheet(context),
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(
                  color: hasError ? t.danger : t.borderSubtle,
                  width: 1.0,
                ),
              ),
              child: Row(
                children: [
                  if (prefixIcon != null) ...[
                    prefixIcon!,
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      _displayLabel,
                      style: AppText.body.copyWith(
                        fontWeight: _hasValue ? FontWeight.w500 : FontWeight.w400,
                        color: _hasValue ? t.textPrimary : t.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down_rounded, color: t.textMuted, size: 20),
                ],
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 5),
          Text(
            errorText!,
            style: AppText.caption.copyWith(color: t.danger),
          ),
        ],
      ],
    );
  }
}

class _SearchableOptionsSheet<T> extends StatefulWidget {
  final String label;
  final T? currentValue;
  final List<SearchableOption<T>> options;
  final ValueChanged<T> onSelected;
  final bool allowCustomValue;
  final ValueChanged<String>? onCustomValueSubmitted;

  const _SearchableOptionsSheet({
    required this.label,
    required this.currentValue,
    required this.options,
    required this.onSelected,
    this.allowCustomValue = false,
    this.onCustomValueSubmitted,
  });

  @override
  State<_SearchableOptionsSheet<T>> createState() => _SearchableOptionsSheetState<T>();
}

class _SearchableOptionsSheetState<T> extends State<_SearchableOptionsSheet<T>> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleCustomSelect(String query) {
    final clean = query.trim();
    if (clean.isEmpty) return;
    if (widget.onCustomValueSubmitted != null) {
      widget.onCustomValueSubmitted!(clean);
    }
    if (T == String) {
      widget.onSelected(clean as T);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final media = MediaQuery.of(context);
    final maxHeight = media.size.height * 0.85;
    final keyboardHeight = media.viewInsets.bottom;

    final q = _query.toLowerCase().trim();
    final filtered = q.isEmpty
        ? widget.options
        : widget.options.where((o) {
            final l = o.label.toLowerCase();
            final s = o.subtitle?.toLowerCase() ?? '';
            return l.contains(q) || s.contains(q);
          }).toList();

    final hasExactMatch = q.isNotEmpty &&
        widget.options.any((o) =>
            o.label.toLowerCase() == q || o.value.toString().toLowerCase() == q);
    final showCustomOption = widget.allowCustomValue && q.isNotEmpty && !hasExactMatch;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: t.borderStrong,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Select ${widget.label.replaceAll('*', '').trim()}',
                      style: AppText.titleLarge.copyWith(color: t.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, size: 20, color: t.textMuted),
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 10),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                style: AppText.body.copyWith(color: t.textPrimary),
                decoration: InputDecoration(
                  hintText: widget.allowCustomValue
                      ? 'Search or type a new value...'
                      : 'Search options...',
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: t.textMuted),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                ),
                onChanged: (val) => setState(() => _query = val),
                onSubmitted: (val) {
                  final clean = val.trim();
                  if (clean.isEmpty) return;
                  final lower = clean.toLowerCase();
                  final exactMatch = filtered
                      .where((o) =>
                          o.label.toLowerCase() == lower ||
                          o.value.toString().toLowerCase() == lower)
                      .firstOrNull;
                  if (exactMatch != null) {
                    widget.onSelected(exactMatch.value);
                  } else if (widget.allowCustomValue) {
                    _handleCustomSelect(clean);
                  } else if (filtered.isNotEmpty) {
                    widget.onSelected(filtered.first.value);
                  }
                },
              ),
            ),
            Divider(height: 1, color: t.borderSubtle),
            if (showCustomOption) ...[
              InkWell(
                onTap: () => _handleCustomSelect(_query),
                child: Container(
                  color: t.accentSoft,
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Icon(Icons.add_circle_outline_rounded, size: 18, color: t.accent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Use "${_query.trim()}"',
                              style: AppText.bodyBold.copyWith(color: t.accent),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Add this custom value',
                              style: AppText.caption.copyWith(color: t.accent),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Divider(height: 1, color: t.borderSubtle),
            ],
            Flexible(
              child: (filtered.isEmpty && !showCustomOption)
                  ? const EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No results found',
                      description: 'Try a different search term.',
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => Divider(height: 1, color: t.borderSubtle),
                      itemBuilder: (context, index) {
                        final opt = filtered[index];
                        final isSelected = opt.value == widget.currentValue;
                        return InkWell(
                          onTap: () => widget.onSelected(opt.value),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
                            color: isSelected ? t.accentSoft : Colors.transparent,
                            padding: const EdgeInsetsDirectional.symmetric(horizontal: 16, vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        opt.label,
                                        style: AppText.bodyBold.copyWith(
                                          color: isSelected ? t.accent : t.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (opt.subtitle != null && opt.subtitle!.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          opt.subtitle!,
                                          style: AppText.caption.copyWith(
                                            color: isSelected ? t.accent.withOpacity(0.9) : t.textMuted,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (isSelected) ...[
                                  const SizedBox(width: 8),
                                  Icon(Icons.check_rounded, color: t.accent, size: 20),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
