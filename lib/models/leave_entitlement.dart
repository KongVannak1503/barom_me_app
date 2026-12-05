class LeaveEntitlement {
  final int id;
  final int employeeId;
  final int leaveTypeId;
  final int year;
  final double entitledDays;
  final double usedDays;
  final double remainingDays;
  final String? leaveTypeName;
  final String? leaveTypeCode;
  final String? leaveTypeColor;

  const LeaveEntitlement({
    required this.id,
    required this.employeeId,
    required this.leaveTypeId,
    required this.year,
    required this.entitledDays,
    required this.usedDays,
    required this.remainingDays,
    this.leaveTypeName,
    this.leaveTypeCode,
    this.leaveTypeColor,
  });

  factory LeaveEntitlement.fromJson(Map<String, dynamic> json) {
    return LeaveEntitlement(
      id: _toNum(json['id'])?.toInt() ?? 0,
      employeeId: _toNum(json['employee_id'])?.toInt() ?? 0,
      leaveTypeId: _toNum(json['leave_type_id'])?.toInt() ?? 0,
      year: _toNum(json['year'])?.toInt() ?? DateTime.now().year,
      // The API sends days as decimal strings ("18.0", Laravel decimal:1 cast).
      entitledDays: _toNum(json['entitled_days'])?.toDouble() ?? 0,
      usedDays: _toNum(json['used_days'])?.toDouble() ?? 0,
      remainingDays: _toNum(json['remaining_days'])?.toDouble() ?? 0,
      leaveTypeName: json['leave_type'] is Map
          ? (json['leave_type'] as Map)['name'] as String?
          : null,
      leaveTypeCode: json['leave_type'] is Map
          ? (json['leave_type'] as Map)['code'] as String?
          : null,
      leaveTypeColor: json['leave_type'] is Map
          ? (json['leave_type'] as Map)['color'] as String?
          : null,
    );
  }

  /// A number sent as a JSON number or as a numeric string; null otherwise.
  static num? _toNum(Object? value) {
    if (value is num) return value;
    if (value == null) return null;
    return num.tryParse(value.toString());
  }
}
