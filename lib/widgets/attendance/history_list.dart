import 'package:flutter/material.dart';
import '../../models/attendance_record.dart';
import '../../providers/attendance_provider.dart';
import '../../themes/app_colors.dart';
import '../../utils/date_formatter.dart';
import '../common/skeleton.dart';

class HistoryList extends StatelessWidget {
  final AttendanceHistoryState? history;
  final bool isLoading;
  final VoidCallback? onLoadMore;
  final String? error;

  const HistoryList({
    super.key,
    this.history,
    this.isLoading = false,
    this.onLoadMore,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(error!, style: const TextStyle(color: AppColors.danger)),
      );
    }

    if (isLoading && history == null) {
      return const SkeletonList(count: 4, card: false, padding: EdgeInsets.zero);
    }

    final items = history?.items ?? [];
    final hasMore = history?.hasMore ?? false;
    final isLoadingMore = history?.isLoadingMore ?? false;

    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: Text('No attendance records yet', style: TextStyle(color: AppColors.textSecondary)),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length + (hasMore ? 1 : 0),
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        if (index >= items.length) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Center(
              child: isLoadingMore
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : TextButton(
                      onPressed: onLoadMore,
                      child: const Text('Load more'),
                    ),
            ),
          );
        }
        return _buildHistoryItem(context, items[index]);
      },
    );
  }

  Widget _buildHistoryItem(BuildContext context, AttendanceRecord record) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: record.hasCheckedIn
            ? (record.hasCheckedOut ? AppColors.textHint.withValues(alpha: 0.2) : AppColors.success.withValues(alpha: 0.2))
            : AppColors.warning.withValues(alpha: 0.2),
        child: Icon(
          record.hasCheckedOut
              ? Icons.check_circle
              : record.hasCheckedIn
                  ? Icons.play_circle
                  : Icons.pending,
          color: record.hasCheckedOut
              ? AppColors.success
              : record.hasCheckedIn
                  ? AppColors.success
                  : AppColors.warning,
          size: 20,
        ),
      ),
      title: Text(
        DateFormatter.formatDisplayFromIso(record.date),
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        'In: ${record.checkInTime ?? '--'}  Out: ${record.checkOutTime ?? '--'}',
        style: const TextStyle(fontSize: 12),
      ),
      trailing: record.shift != null
          ? Text(
              record.shift!.displayName,
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            )
          : null,
    );
  }
}
