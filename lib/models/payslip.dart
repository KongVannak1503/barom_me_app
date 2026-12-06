import 'package:flutter/foundation.dart';

/// Money and quantities arrive as strings ("488.05": Laravel decimal casts);
/// older or hand-made answers may send numbers.
double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

double? _toDoubleOrNull(dynamic value) => value == null ? null : _toDouble(value);

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

/// One row of a payslip (`payslip_lines`). [section] is one of `earning`,
/// `deduction`, `tax`, `nssf_employee`, `nssf_employer`.
@immutable
class PayslipLine {
  final String section;
  final String code;
  final String label;
  final double? quantity;
  final double amount;

  const PayslipLine({
    required this.section,
    required this.code,
    required this.label,
    this.quantity,
    required this.amount,
  });

  factory PayslipLine.fromJson(Map<String, dynamic> json) => PayslipLine(
        section: json['section'] as String? ?? '',
        code: json['code'] as String? ?? '',
        label: json['label'] as String? ?? '',
        quantity: _toDoubleOrNull(json['quantity']),
        amount: _toDouble(json['amount']),
      );

  bool get isEarning => section == 'earning';

  /// What the employee pays: their NSSF share, salary tax and other deductions
  /// (the employer's NSSF share is not taken from the pay).
  bool get isDeduction => section == 'nssf_employee' || section == 'tax' || section == 'deduction';
}

/// The signed-in employee's payslip (`GET /my-payslips`, `/my-payslips/{id}`).
/// The list answer has no [lines]; the detail answer has them.
@immutable
class Payslip {
  final int id;
  final String currency;
  final double gross;
  final double salaryTax;
  final double nssfEmployee;
  final double otherDeductions;
  final double netPay;

  /// From the payroll run.
  final int year;
  final int month;
  final String? runStatus;
  final String? periodStart;
  final String? periodEnd;

  final num? daysWorked;
  final num? unpaidDays;
  final List<PayslipLine> lines;

  const Payslip({
    required this.id,
    this.currency = 'USD',
    this.gross = 0,
    this.salaryTax = 0,
    this.nssfEmployee = 0,
    this.otherDeductions = 0,
    this.netPay = 0,
    required this.year,
    required this.month,
    this.runStatus,
    this.periodStart,
    this.periodEnd,
    this.daysWorked,
    this.unpaidDays,
    this.lines = const [],
  });

  factory Payslip.fromJson(Map<String, dynamic> json) {
    final run = json['run'] is Map<String, dynamic> ? json['run'] as Map<String, dynamic> : const <String, dynamic>{};
    final inputs = json['inputs'] is Map<String, dynamic> ? json['inputs'] as Map<String, dynamic> : const <String, dynamic>{};
    final rawLines = json['lines'] is List ? json['lines'] as List : const [];
    return Payslip(
      id: _toInt(json['id']),
      currency: (json['currency'] as String?)?.trim().isNotEmpty == true ? json['currency'] as String : 'USD',
      gross: _toDouble(json['gross']),
      salaryTax: _toDouble(json['salary_tax']),
      nssfEmployee: _toDouble(json['nssf_employee']),
      otherDeductions: _toDouble(json['other_deductions']),
      netPay: _toDouble(json['net_pay']),
      year: _toInt(run['year']),
      month: _toInt(run['month']),
      runStatus: run['status'] as String?,
      periodStart: run['period_start'] as String?,
      periodEnd: run['period_end'] as String?,
      daysWorked: inputs['days_worked'] is num ? inputs['days_worked'] as num : null,
      unpaidDays: inputs['unpaid_days'] is num ? inputs['unpaid_days'] as num : null,
      lines: rawLines.whereType<Map<String, dynamic>>().map(PayslipLine.fromJson).toList(),
    );
  }

  List<PayslipLine> get earnings => lines.where((l) => l.isEarning).toList();
  List<PayslipLine> get deductions => lines.where((l) => l.isDeduction).toList();

  double get totalDeductions => nssfEmployee + salaryTax + otherDeductions;

  bool get isPaid => runStatus == 'paid';

  /// The pay month, or null when the run is missing.
  DateTime? get periodMonth => (year > 0 && month >= 1 && month <= 12) ? DateTime(year, month) : null;

  /// "payslip-2026-11.pdf"
  String get pdfFileName =>
      'payslip-${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}.pdf';
}
