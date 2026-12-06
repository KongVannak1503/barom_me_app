import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../../models/payslip.dart';
import '../../providers/payslip_provider.dart';
import '../../themes/app_colors.dart';
import '../../utils/date_formatter.dart';
import '../../utils/money_formatter.dart';
import '../../widgets/common/skeleton.dart';

/// "November 2026"
String payslipMonthLabel(Payslip payslip) {
  final month = payslip.periodMonth;
  return month == null ? '-' : DateFormat('MMMM yyyy').format(month);
}

/// "Nov 01, 2026 – Nov 30, 2026", or null when the run has no period.
String? payslipPeriodLabel(Payslip payslip) {
  final start = payslip.periodStart;
  final end = payslip.periodEnd;
  if (start == null || end == null) return null;
  return '${DateFormatter.formatDisplayFromIso(start)} – ${DateFormatter.formatDisplayFromIso(end)}';
}

/// Small coloured badge: "Paid" or "Approved" (the only runs employees see).
class PayslipStatusBadge extends StatelessWidget {
  final Payslip payslip;
  const PayslipStatusBadge({super.key, required this.payslip});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final color = payslip.isPaid ? AppColors.success : AppColors.info;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        payslip.isPaid ? l10n.payrollPaid : l10n.approved,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class MyPayslipsScreen extends ConsumerStatefulWidget {
  const MyPayslipsScreen({super.key});

  @override
  ConsumerState<MyPayslipsScreen> createState() => _MyPayslipsScreenState();
}

class _MyPayslipsScreenState extends ConsumerState<MyPayslipsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(payslipListProvider.notifier).refresh();
    });
  }

  Future<void> _refresh() => ref.read(payslipListProvider.notifier).refresh();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(payslipListProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.myPayslips),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh)],
      ),
      body: RefreshIndicator(onRefresh: _refresh, child: _buildBody(state, l10n)),
    );
  }

  Widget _buildBody(PayslipListState state, AppLocalizations l10n) {
    if (state.isLoading && state.payslips.isEmpty) {
      // A list so pull-to-refresh still works.
      return ListView(
        key: const Key('payslips-loading'),
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [SkeletonList(count: 6)],
      );
    }

    if (state.error != null && state.payslips.isEmpty) {
      return ListView(
        key: const Key('payslips-error'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 96, 24, 24),
        children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.textHint),
          const SizedBox(height: 16),
          Text(
            state.error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Center(child: ElevatedButton(onPressed: _refresh, child: Text(l10n.retry))),
        ],
      );
    }

    if (state.payslips.isEmpty) {
      return ListView(
        key: const Key('payslips-empty'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 96, 24, 24),
        children: [
          const Icon(Icons.receipt_long, size: 64, color: AppColors.textHint),
          const SizedBox(height: 16),
          Text(
            l10n.noPayslipsYet,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.payslipsAppearWhenApproved,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textHint, fontSize: 12),
          ),
        ],
      );
    }

    return ListView(
      key: const Key('payslips-list'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [for (final p in state.payslips) _buildCard(p, l10n)],
    );
  }

  Widget _buildCard(Payslip payslip, AppLocalizations l10n) {
    final period = payslipPeriodLabel(payslip);
    return Card(
      key: Key('payslip-card-${payslip.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/payslips/${payslip.id}', extra: payslip),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.receipt_long, size: 20, color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      payslipMonthLabel(payslip),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                    if (period != null) ...[
                      const SizedBox(height: 4),
                      Text(period, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                    const SizedBox(height: 6),
                    PayslipStatusBadge(payslip: payslip),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(l10n.netPay, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Text(
                    formatMoney(payslip.netPay, payslip.currency),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: AppColors.textHint),
            ],
          ),
        ),
      ),
    );
  }
}
