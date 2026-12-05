import 'package:flutter/foundation.dart';

/// Optional filters for the employee's own request lists (My Leaves, Outside
/// Work). Sent to the server as query parameters, so they apply to every page,
/// not just the one loaded.
@immutable
class RequestFilter {
  /// Pending / Approved / Rejected / Cancelled; null = all.
  final String? status;

  /// Leave type id (My Leaves only); null = all.
  final int? leaveTypeId;

  /// Requests whose dates overlap [from]..[to] (inclusive); null = no limit.
  final DateTime? from;
  final DateTime? to;

  const RequestFilter({this.status, this.leaveTypeId, this.from, this.to});

  static const statuses = ['Pending', 'Approved', 'Rejected', 'Cancelled'];

  bool get isActive => status != null || leaveTypeId != null || from != null || to != null;

  bool get hasDate => from != null || to != null;

  /// The first and last day of the month containing [day].
  static (DateTime, DateTime) monthOf(DateTime day) =>
      (DateTime(day.year, day.month, 1), DateTime(day.year, day.month + 1, 0));

  RequestFilter copyWith({
    String? status,
    int? leaveTypeId,
    DateTime? from,
    DateTime? to,
    bool clearStatus = false,
    bool clearLeaveType = false,
    bool clearDates = false,
  }) {
    return RequestFilter(
      status: clearStatus ? null : status ?? this.status,
      leaveTypeId: clearLeaveType ? null : leaveTypeId ?? this.leaveTypeId,
      from: clearDates ? null : from ?? this.from,
      to: clearDates ? null : to ?? this.to,
    );
  }

  /// Query parameters for the list endpoints (only the filters that are set).
  Map<String, dynamic> toQuery() => {
        if (status != null) 'status': status,
        if (leaveTypeId != null) 'leave_type_id': leaveTypeId,
        if (from != null) 'from': _ymd(from!),
        if (to != null) 'to': _ymd(to!),
      };

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is RequestFilter &&
      other.status == status &&
      other.leaveTypeId == leaveTypeId &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(status, leaveTypeId, from, to);
}
