import '../models/api_response.dart';
import '../models/attendance_record.dart';
import '../models/employee.dart';
import '../models/outside_work_request.dart';
import '../models/paginated_response.dart';
import '../models/shift.dart';
import '../services/barom_api.dart';
import '../services/reminder_planner.dart';
import '../services/response_cache.dart';
import '../utils/session_helper.dart';

class AttendanceStatusResult {
  final Employee employee;
  final AttendanceRecord? todayAttendance;
  final List<Shift> availableShifts;
  final Shift? rosterShift;

  /// Approved outside-work request covering today, if any.
  final OutsideWorkRequest? outsideWorkPermit;

  const AttendanceStatusResult({
    required this.employee,
    this.todayAttendance,
    required this.availableShifts,
    this.rosterShift,
    this.outsideWorkPermit,
  });
}

class AttendanceRepository {
  final BaromApi _api;

  AttendanceRepository() : _api = BaromApi();

  Future<AttendanceStatusResult> getStatus() async {
    final response = await _api.dio.get('/my-attendance/status');
    final data = response.data as Map<String, dynamic>;
    final result = _parseStatus(data);
    ResponseCache.write(CacheKeys.attendanceStatus, data);
    return result;
  }

  /// The employee's schedule for the next [days] days (sessions and days off),
  /// for check-in reminders. Saved for an offline start.
  Future<List<ReminderDay>> getSchedule({int days = 7}) async {
    final response = await _api.dio.get('/my-attendance/schedule', queryParameters: {'days': days});
    final result = parseSchedule(response.data);
    ResponseCache.write(CacheKeys.mySchedule, response.data);
    return result;
  }

  /// The schedule saved from the last visit, from today on; null if none
  /// (or nothing left of it).
  List<ReminderDay>? peekSchedule({DateTime? now}) {
    final today = now ?? DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    try {
      final days = parseSchedule(ResponseCache.read(CacheKeys.mySchedule))
          .where((d) => !d.date.isBefore(start))
          .toList();
      return days.isEmpty ? null : days;
    } catch (_) {
      return null;
    }
  }

  /// `{"days": [{"date", "working", "sessions": [{"session", "in", "out"}]}]}`.
  /// Throws on another shape. Unknown session names are skipped.
  static List<ReminderDay> parseSchedule(dynamic data) {
    final days = (data as Map<String, dynamic>)['days'] as List<dynamic>;
    return [
      for (final raw in days.cast<Map<String, dynamic>>())
        ReminderDay(
          date: DateTime.parse(raw['date'] as String),
          sessions: {
            if (raw['working'] == true)
              for (final s in (raw['sessions'] as List<dynamic>).cast<Map<String, dynamic>>())
                if (AttendanceSession.values.any((v) => v.name == s['session']))
                  AttendanceSession.values.byName(s['session'] as String): (s['in'] as String?, s['out'] as String?),
          },
        ),
    ];
  }

  /// The status saved from the last visit, for an instant first screen; null if none.
  /// Saved on an earlier day: only the employee is kept (today's punches,
  /// shift and outside-work permit are not known yet).
  AttendanceStatusResult? peekStatus({DateTime? now}) {
    final saved = ResponseCache.read(CacheKeys.attendanceStatus);
    final savedAt = ResponseCache.savedAt(CacheKeys.attendanceStatus);
    if (saved is! Map<String, dynamic> || savedAt == null || saved['employee'] is! Map) return null;
    final today = now ?? DateTime.now();
    final sameDay = savedAt.year == today.year && savedAt.month == today.month && savedAt.day == today.day;
    try {
      return _parseStatus(sameDay ? saved : {'employee': saved['employee']});
    } catch (_) {
      return null; // saved by an older app version with another shape
    }
  }

  AttendanceStatusResult _parseStatus(Map<String, dynamic> data) {
    return AttendanceStatusResult(
      employee: Employee.fromJson(data['employee'] as Map<String, dynamic>),
      todayAttendance: data['attendance'] != null
          ? AttendanceRecord.fromJson(data['attendance'] as Map<String, dynamic>)
          : null,
      availableShifts: (data['available_shifts'] as List<dynamic>?)
              ?.map((e) => Shift.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      rosterShift: data['roster_shift'] != null
          ? Shift.fromJson(data['roster_shift'] as Map<String, dynamic>)
          : null,
      outsideWorkPermit: data['outside_work_permit'] is Map<String, dynamic>
          ? OutsideWorkRequest.fromJson(
              data['outside_work_permit'] as Map<String, dynamic>)
          : null,
    );
  }

  Future<PaginatedResponse<AttendanceRecord>> getHistory({int page = 1, int perPage = 10, String? date}) async {
    final response = await _api.dio.get('/my-attendance/history', queryParameters: {
      'page': page,
      'per_page': perPage,
      if (date != null) 'date': date,
    });
    final data = response.data as Map<String, dynamic>;
    final result = _parseHistory(data);
    // Only the plain first page is what the screen opens with.
    if (page == 1 && date == null) ResponseCache.write(CacheKeys.attendanceHistory, data);
    return result;
  }

  /// The first history page saved from the last visit; null if none.
  PaginatedResponse<AttendanceRecord>? peekHistory() {
    final saved = ResponseCache.read(CacheKeys.attendanceHistory);
    if (saved is! Map<String, dynamic>) return null;
    try {
      return _parseHistory(saved);
    } catch (_) {
      return null;
    }
  }

  PaginatedResponse<AttendanceRecord> _parseHistory(Map<String, dynamic> data) {
    return PaginatedResponse.fromJson(
      data,
      (item) => AttendanceRecord.fromJson(item as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<AttendanceRecord>> clockIn({
    required double latitude,
    required double longitude,
    int? shiftId,
    String? punchType,
  }) async {
    // DioException propagates; AttendanceStatusNotifier turns it into a message.
    final response = await _api.dio.post('/my-attendance/clock-in', data: {
      'latitude': latitude,
      'longitude': longitude,
      if (shiftId != null) 'shift_id': shiftId,
      if (punchType != null) 'punch_type': punchType,
    });
    final json = response.data as Map<String, dynamic>;
    return ApiResponse.fromJson(
      json,
      (data) => AttendanceRecord.fromJson(data as Map<String, dynamic>),
    );
  }
}
