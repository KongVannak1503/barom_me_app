import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../l10n/app_localizations.dart';
import '../../models/leave_entitlement.dart';
import '../../models/leave_request.dart';
import '../../models/request_filter.dart';
import '../../providers/leave_provider.dart';
import '../../themes/app_colors.dart';
import '../../utils/status_localizer.dart';
import 'create_leave_screen.dart';
import 'leave_detail_screen.dart';
import '../../widgets/common/request_filter_bar.dart';
import '../../widgets/common/skeleton.dart';

/// A short message for an error string from the leave provider: no
/// "Exception: " prefix, and no raw Dio / Dart error text (falls back to the
/// localized connection or generic message when the server sent none).
String friendlyLeaveError(String raw, AppLocalizations l10n) {
  final text = raw.replaceFirst('Exception: ', '').trim();
  if (text.startsWith('DioException')) {
    final lower = text.toLowerCase();
    return lower.contains('timeout') || lower.contains('connection')
        ? l10n.checkConnectionTryAgain
        : l10n.somethingWentWrong;
  }
  if (text.isEmpty || text == 'Unexpected response' || text.contains('is not a subtype of')) {
    return l10n.somethingWentWrong;
  }
  return text;
}

class MyLeavesScreen extends ConsumerStatefulWidget {
  const MyLeavesScreen({super.key});

  @override
  ConsumerState<MyLeavesScreen> createState() => _MyLeavesScreenState();
}

class _MyLeavesScreenState extends ConsumerState<MyLeavesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(leaveProvider.notifier).loadInitialData();
    });
  }

  /// Something (requests, balances, or an active filter the user must be able
  /// to clear) is on screen.
  bool _hasData(LeaveState state) =>
      state.leaves.isNotEmpty || state.entitlements.isNotEmpty || state.filter.isActive;

  /// The full-page error: only when the request list itself failed and
  /// nothing is on screen. A stats or balance failure alone keeps the normal
  /// view ("No leave requests yet") and is reported in a snackbar.
  bool _showsErrorView(LeaveState state) => state.error != null && state.listFailed && !_hasData(state);

  /// The request list failed and there is no list to show, but balances are
  /// on screen: an inline error with Retry replaces "No leave requests yet".
  bool _showsListError(LeaveState state) => state.listFailed && state.leaves.isEmpty && !_showsErrorView(state);

  /// Re-fetch from the server. The indicator stays until this completes; on
  /// failure what is on screen stays and the error is shown in a snackbar (when
  /// the error view is shown, it shows the error instead).
  ///
  /// The pull, the app-bar button and Retry share one call while it runs, so a
  /// failure is reported in one snackbar, not one per tap.
  Future<void> _refresh() => _refreshing ??= _refreshAndReport().whenComplete(() => _refreshing = null);

  Future<void>? _refreshing;

  Future<void> _refreshAndReport() async {
    final notifier = ref.read(leaveProvider.notifier);
    await notifier.refresh(strict: true);
    if (!mounted) return;
    final state = ref.read(leaveProvider);
    if (state.error != null && !_showsErrorView(state)) {
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.failedToRefresh}: ${friendlyLeaveError(state.error!, l10n)}')),
      );
    }
  }

  void _openCreate() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreateLeaveScreen()),
    );
  }

  void _openDetail(LeaveRequest leave) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LeaveDetailScreen(leaveRequest: leave)),
    );
  }

  Future<void> _cancelLeave(LeaveRequest leave) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.cancelLeave),
        content: Text(l10n.areYouSureCancelLeave(
          leave.leaveType?.name ?? l10n.leaveRequest,
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.no)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.yesCancel),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await ref.read(leaveProvider.notifier).cancelLeaveRequest(leave.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.leaveRequestCancelled)),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${l10n.failedToCancel}: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(leaveProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.myLeaves),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreate,
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: _buildBody(state),
      ),
    );
  }

  Widget _buildBody(LeaveState state) {
    final l10n = AppLocalizations.of(context)!;
    // Every state is an always-scrollable list so pull-to-refresh still works.
    // Skeleton only before the list was ever loaded (first visit); later
    // visits show what was there, even an empty list, while it refreshes.
    if (state.isLoading && !state.listLoaded && !_hasData(state)) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [SkeletonList(count: 6)],
      );
    }

    if (_showsErrorView(state)) {
      return LayoutBuilder(
        builder: (context, constraints) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: AppColors.textHint),
                    const SizedBox(height: 16),
                    Text(
                      friendlyLeaveError(state.error!, l10n),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(onPressed: _refresh, child: Text(l10n.retry)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        _buildStatsRow(state.stats),
        const SizedBox(height: 20),
        if (state.entitlements.isNotEmpty) ...[
          _buildBalanceSection(state.entitlements),
          const SizedBox(height: 20),
        ],
        RequestFilterBar(
          filter: state.filter,
          leaveTypes: state.leaveTypes,
          onChanged: (f) => ref.read(leaveProvider.notifier).setFilter(f),
        ),
        const SizedBox(height: 12),
        if (_showsListError(state))
          Center(
            key: const Key('leave-list-error'),
            child: Padding(
              padding: const EdgeInsets.only(top: 32),
              child: Column(
                children: [
                  const Icon(Icons.error_outline, size: 48, color: AppColors.textHint),
                  const SizedBox(height: 16),
                  // listError, not error: refresh() clears error when it starts,
                  // and the message should stay while the retry is running.
                  Text(
                    state.listError != null ? friendlyLeaveError(state.listError!, l10n) : l10n.somethingWentWrong,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  if (state.isLoading)
                    const SizedBox(
                      key: Key('leave-list-retrying'),
                      height: 36,
                      width: 36,
                      child: Padding(
                        padding: EdgeInsets.all(6),
                        child: CircularProgressIndicator(strokeWidth: 3),
                      ),
                    )
                  else
                    ElevatedButton(onPressed: _refresh, child: Text(l10n.retry)),
                ],
              ),
            ),
          )
        else if (state.leaves.isEmpty && state.isLoading && !state.listLoaded)
          const Padding(
            key: Key('leave-list-loading'),
            padding: EdgeInsets.only(top: 32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (state.leaves.isEmpty && state.filter.isActive)
          RequestFilterEmpty(
            onClear: () => ref.read(leaveProvider.notifier).setFilter(const RequestFilter()),
          )
        else if (state.leaves.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Column(
                children: [
                  const Icon(Icons.beach_access, size: 64, color: AppColors.textHint),
                  const SizedBox(height: 16),
                  Text(l10n.noLeaveRequestsYet,
                      style: const TextStyle(color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  Text(l10n.tapPlusToCreateOne,
                      style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                ],
              ),
            ),
          )
        else
          ...state.leaves.map((leave) => _buildLeaveCard(leave, state)),
        if (state.isLoading && state.leaves.isNotEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }

  Widget _buildStatsRow(Map<String, dynamic> stats) {
    final l10n = AppLocalizations.of(context)!;
    final pending = stats['total_pending'] as int? ?? 0;
    final approved = stats['total_approved_this_month'] as int? ?? 0;

    return Row(
      children: [
        Expanded(
          child: _statCard(
            icon: Icons.hourglass_empty,
            iconColor: AppColors.warning,
            iconBgColor: AppColors.warning.withValues(alpha: 0.1),
            label: l10n.pending,
            value: pending.toString(),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statCard(
            icon: Icons.check_circle,
            iconColor: AppColors.success,
            iconBgColor: AppColors.success.withValues(alpha: 0.1),
            label: l10n.approved,
            value: approved.toString(),
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceSection(List<LeaveEntitlement> entitlements) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      key: const Key('leave-balance-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.leaveBalance,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 10),
        ...entitlements.map((e) => _buildBalanceCard(e, l10n)),
      ],
    );
  }

  Widget _buildBalanceCard(LeaveEntitlement e, AppLocalizations l10n) {
    final name = e.leaveTypeName ?? e.leaveTypeCode ?? l10n.leaveType;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: _parseColor(e.leaveTypeColor) ?? AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
          ),
          _balanceValue(l10n.entitled, e.entitledDays),
          const SizedBox(width: 16),
          _balanceValue(l10n.remaining, e.remainingDays, highlight: true),
        ],
      ),
    );
  }

  Widget _balanceValue(String label, double days, {bool highlight = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(
          _formatDays(days),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: highlight ? AppColors.success : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  /// 12.0 -> "12", 1.5 -> "1.5".
  static String _formatDays(double days) =>
      days == days.roundToDouble() ? days.toInt().toString() : days.toString();

  Widget _statCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLeaveCard(LeaveRequest leave, LeaveState state) {
    final color = _statusColor(leave.status);
    final l10n = AppLocalizations.of(context)!;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openDetail(leave),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (leave.leaveType != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _parseColor(leave.leaveType!.color) ?? AppColors.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        leave.leaveType!.name,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      statusLabel(l10n, leave.statusDisplay),
                      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Text(leave.dateRangeDisplay, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                ],
              ),
              if (leave.reason.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  leave.reason,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
              if (leave.isCancellable) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    height: 30,
                    child: TextButton.icon(
                      onPressed: state.isSubmitting ? null : () => _cancelLeave(leave),
                      icon: const Icon(Icons.cancel, size: 16),
                      label: Text(l10n.cancel, style: const TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(foregroundColor: AppColors.danger, padding: const EdgeInsets.symmetric(horizontal: 10)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Pending': return AppColors.warning;
      case 'In Review': return AppColors.info;
      case 'Approved': return AppColors.success;
      case 'Rejected': return AppColors.danger;
      case 'Cancelled': return AppColors.textHint;
      default: return AppColors.textSecondary;
    }
  }

  Color? _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    final c = hex.replaceFirst('#', '');
    if (c.length != 6) return null;
    final value = int.tryParse('FF$c', radix: 16);
    return value == null ? null : Color(value);
  }
}
