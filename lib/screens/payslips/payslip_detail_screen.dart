import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../models/payslip.dart';
import '../../providers/payslip_provider.dart';
import '../../repositories/payslip_repository.dart';
import '../../themes/app_colors.dart';
import '../../utils/money_formatter.dart';
import '../../widgets/common/skeleton.dart';
import 'my_payslips_screen.dart';

class PayslipDetailScreen extends ConsumerStatefulWidget {
  final int payslipId;

  /// The list's copy (no lines), shown in the header while the full payslip loads.
  final Payslip? summary;

  const PayslipDetailScreen({super.key, required this.payslipId, this.summary});

  @override
  ConsumerState<PayslipDetailScreen> createState() => _PayslipDetailScreenState();
}

class _PayslipDetailScreenState extends ConsumerState<PayslipDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(payslipDetailProvider(widget.payslipId).notifier).load();
    });
  }

  Future<void> _load() => ref.read(payslipDetailProvider(widget.payslipId).notifier).load();

  Future<void> _download() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref.read(payslipDetailProvider(widget.payslipId).notifier).downloadPdf();
    } on PayslipNotFoundException {
      // The notifier now shows the "no longer available" view; the list
      // still has the payslip, so load it again.
      if (!mounted) return;
      ref.read(payslipListProvider.notifier).refresh();
    } on PayslipSessionChangedException {
      // Logged out while downloading: nothing to show.
    } catch (e) {
      if (!mounted) return;
      final message = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message.isEmpty ? l10n.couldNotOpenPdf : '${l10n.couldNotOpenPdf}: $message')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(payslipDetailProvider(widget.payslipId));
    final payslip = state.payslip;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.payslipDetails)),
      bottomNavigationBar: payslip == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: ElevatedButton.icon(
                  key: const Key('payslip-download-pdf'),
                  onPressed: state.isDownloading ? null : _download,
                  icon: state.isDownloading
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.picture_as_pdf),
                  label: Text(l10n.downloadPdf),
                ),
              ),
            ),
      body: RefreshIndicator(onRefresh: _load, child: _buildBody(state, l10n)),
    );
  }

  Widget _buildBody(PayslipDetailState state, AppLocalizations l10n) {
    final payslip = state.payslip;
    final header = payslip ?? widget.summary;

    if (payslip == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (header != null) _buildHeader(header, l10n),
          if (state.error != null)
            Padding(
              key: const Key('payslip-detail-error'),
              padding: const EdgeInsets.only(top: 48),
              child: Column(
                children: [
                  const Icon(Icons.error_outline, size: 48, color: AppColors.textHint),
                  const SizedBox(height: 16),
                  Text(
                    state.notFound ? l10n.payslipNoLongerAvailable : state.error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: _load, child: Text(l10n.retry)),
                ],
              ),
            )
          else
            const SkeletonList(count: 4, padding: EdgeInsets.only(top: 16)),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        _buildHeader(payslip, l10n),
        if (payslip.daysWorked != null) ...[
          const SizedBox(height: 12),
          Text(
            '${l10n.daysWorked}: ${_qty(payslip.daysWorked!.toDouble())}'
            ' · ${l10n.unpaidDays}: ${_qty((payslip.unpaidDays ?? 0).toDouble())}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
        const SizedBox(height: 16),
        _buildSection(
          key: const Key('payslip-earnings'),
          title: l10n.earnings,
          lines: payslip.earnings,
          totalLabel: l10n.grossPay,
          total: payslip.gross,
          currency: payslip.currency,
        ),
        const SizedBox(height: 16),
        _buildSection(
          key: const Key('payslip-deductions'),
          title: l10n.deductions,
          lines: payslip.deductions,
          totalLabel: l10n.totalDeductions,
          total: payslip.totalDeductions,
          currency: payslip.currency,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.netPay,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
              ),
              Text(
                formatMoney(payslip.netPay, payslip.currency),
                key: const Key('payslip-net-pay'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(Payslip payslip, AppLocalizations l10n) {
    final period = payslipPeriodLabel(payslip);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                payslipMonthLabel(payslip),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
              if (period != null) ...[
                const SizedBox(height: 4),
                Text(period, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ],
          ),
        ),
        PayslipStatusBadge(payslip: payslip),
      ],
    );
  }

  Widget _buildSection({
    required Key key,
    required String title,
    required List<PayslipLine> lines,
    required String totalLabel,
    required double total,
    required String currency,
  }) {
    const rowStyle = TextStyle(fontSize: 13, color: AppColors.textPrimary);
    const totalStyle = TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary);
    return Container(
      key: key,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          if (lines.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text('-', style: TextStyle(color: AppColors.textHint)),
            ),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      line.quantity != null ? '${line.label} (${_qty(line.quantity!)})' : line.label,
                      style: rowStyle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(formatMoney(line.amount, currency), style: rowStyle),
                ],
              ),
            ),
          const Divider(height: 16, color: AppColors.border),
          Row(
            children: [
              Expanded(child: Text(totalLabel, style: totalStyle)),
              Text(formatMoney(total, currency), style: totalStyle),
            ],
          ),
        ],
      ),
    );
  }

  /// 22 → "22", 1.5 → "1.5"
  String _qty(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
}
