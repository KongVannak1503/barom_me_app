import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../l10n/app_localizations.dart';
import '../../models/leave_type.dart';
import '../../models/request_filter.dart';
import '../../themes/app_colors.dart';
import '../../utils/status_localizer.dart';

/// The list state when filters match nothing (distinct from "no requests
/// yet"), with a button to clear the filters.
class RequestFilterEmpty extends StatelessWidget {
  final VoidCallback onClear;

  const RequestFilterEmpty({super.key, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      key: const Key('filter-empty'),
      child: Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Column(
          children: [
            const Icon(Icons.filter_alt_off_outlined, size: 56, color: AppColors.textHint),
            const SizedBox(height: 16),
            Text(
              l10n.noRequestsMatchFilters,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onClear, child: Text(l10n.clearFilters)),
          ],
        ),
      ),
    );
  }
}

/// A row of filter chips for a request list: status, dates and (when
/// [leaveTypes] is given) leave type, plus "Clear filters" while any is set.
/// Each chip opens a bottom sheet; the new filter is passed to [onChanged].
class RequestFilterBar extends StatelessWidget {
  final RequestFilter filter;
  final ValueChanged<RequestFilter> onChanged;

  /// Leave types to filter by; null hides the leave type chip.
  final List<LeaveType>? leaveTypes;

  const RequestFilterBar({
    super.key,
    required this.filter,
    required this.onChanged,
    this.leaveTypes,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final types = leaveTypes;
    final typeName = filter.leaveTypeId == null
        ? null
        : types?.where((t) => t.id == filter.leaveTypeId).map((t) => t.name).firstOrNull;

    return SingleChildScrollView(
      key: const Key('request-filter-bar'),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _chip(
            key: const Key('filter-status'),
            icon: Icons.flag_outlined,
            label: filter.status == null ? l10n.filterAllStatuses : statusLabel(l10n, filter.status!),
            active: filter.status != null,
            onTap: () => _pickStatus(context),
          ),
          const SizedBox(width: 8),
          _chip(
            key: const Key('filter-date'),
            icon: Icons.date_range,
            label: filter.hasDate ? _dateLabel(context) : l10n.filterAllDates,
            active: filter.hasDate,
            onTap: () => _pickDate(context),
          ),
          if (types != null) ...[
            const SizedBox(width: 8),
            _chip(
              key: const Key('filter-leave-type'),
              icon: Icons.category_outlined,
              label: typeName ?? l10n.filterAllTypes,
              active: filter.leaveTypeId != null,
              onTap: () => _pickLeaveType(context, types),
            ),
          ],
          if (filter.isActive) ...[
            const SizedBox(width: 4),
            TextButton.icon(
              key: const Key('filter-clear'),
              onPressed: () => onChanged(const RequestFilter()),
              icon: const Icon(Icons.close, size: 16),
              label: Text(l10n.clearFilters, style: const TextStyle(fontSize: 12)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip({
    required Key key,
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final color = active ? AppColors.primary : AppColors.textSecondary;
    return ActionChip(
      key: key,
      onPressed: onTap,
      avatar: Icon(icon, size: 16, color: color),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: active ? FontWeight.w600 : null)),
          Icon(Icons.arrow_drop_down, size: 18, color: color),
        ],
      ),
      backgroundColor: active ? AppColors.primary.withValues(alpha: 0.08) : AppColors.surface,
      side: BorderSide(color: active ? AppColors.primary : AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  String _dateLabel(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final from = filter.from, to = filter.to;
    if (from != null && to != null) {
      final (monthStart, monthEnd) = RequestFilter.monthOf(from);
      if (from == monthStart && to == monthEnd) return DateFormat.yMMM(locale).format(from);
      return '${DateFormat.MMMd(locale).format(from)} – ${DateFormat.yMMMd(locale).format(to)}';
    }
    final day = from ?? to!;
    return DateFormat.yMMMd(locale).format(day);
  }

  /// A bottom sheet of options; returns the chosen value, or null if dismissed.
  Future<T?> _sheet<T>(BuildContext context, List<(T, String, bool)> options) {
    return showModalBottomSheet<T>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final (value, label, selected) in options)
              ListTile(
                title: Text(label),
                trailing: selected ? const Icon(Icons.check, color: AppColors.primary) : null,
                onTap: () => Navigator.pop(ctx, value),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickStatus(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    // '' = all statuses (null means the sheet was dismissed).
    final picked = await _sheet<String>(context, [
      ('', l10n.filterAllStatuses, filter.status == null),
      for (final s in RequestFilter.statuses) (s, statusLabel(l10n, s), filter.status == s),
    ]);
    if (picked == null) return;
    onChanged(picked.isEmpty ? filter.copyWith(clearStatus: true) : filter.copyWith(status: picked));
  }

  Future<void> _pickLeaveType(BuildContext context, List<LeaveType> types) async {
    final l10n = AppLocalizations.of(context)!;
    // 0 = all types.
    final picked = await _sheet<int>(context, [
      (0, l10n.filterAllTypes, filter.leaveTypeId == null),
      for (final t in types) (t.id, t.name, filter.leaveTypeId == t.id),
    ]);
    if (picked == null) return;
    onChanged(picked == 0 ? filter.copyWith(clearLeaveType: true) : filter.copyWith(leaveTypeId: picked));
  }

  Future<void> _pickDate(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final thisMonth = RequestFilter.monthOf(now);
    final lastMonth = RequestFilter.monthOf(DateTime(now.year, now.month - 1, 1));
    bool isRange((DateTime, DateTime) r) => filter.from == r.$1 && filter.to == r.$2;

    final picked = await _sheet<String>(context, [
      ('all', l10n.filterAllDates, !filter.hasDate),
      ('this', l10n.filterThisMonth, isRange(thisMonth)),
      ('last', l10n.filterLastMonth, isRange(lastMonth)),
      ('custom', l10n.filterCustomRange, filter.hasDate && !isRange(thisMonth) && !isRange(lastMonth)),
    ]);
    if (picked == null || !context.mounted) return;

    switch (picked) {
      case 'all':
        onChanged(filter.copyWith(clearDates: true));
      case 'this':
        onChanged(filter.copyWith(from: thisMonth.$1, to: thisMonth.$2));
      case 'last':
        onChanged(filter.copyWith(from: lastMonth.$1, to: lastMonth.$2));
      case 'custom':
        final range = await showDateRangePicker(
          context: context,
          firstDate: DateTime(now.year - 5),
          lastDate: DateTime(now.year + 2, 12, 31),
          initialDateRange: filter.from != null && filter.to != null
              ? DateTimeRange(start: filter.from!, end: filter.to!)
              : null,
        );
        if (range == null) return;
        final start = DateTime(range.start.year, range.start.month, range.start.day);
        final end = DateTime(range.end.year, range.end.month, range.end.day);
        onChanged(filter.copyWith(from: start, to: end));
    }
  }
}
