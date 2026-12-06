import 'package:intl/intl.dart';

final _amount = NumberFormat('#,##0.00', 'en');

/// "USD 1,234.50" / "KHR 2,000,000.00": the currency code from the API, then
/// the amount with two decimals, as on the payslip PDF.
String formatMoney(double amount, String currency) {
  final code = currency.trim().toUpperCase();
  final text = _amount.format(amount);
  return code.isEmpty ? text : '$code $text';
}
