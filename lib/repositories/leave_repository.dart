import 'package:dio/dio.dart';
import '../models/api_response.dart';
import '../models/leave_entitlement.dart';
import '../models/leave_request.dart';
import '../models/leave_type.dart';
import '../models/paginated_response.dart';
import '../models/request_filter.dart';
import '../services/barom_api.dart';
import '../services/response_cache.dart';

class LeaveRepository {
  final BaromApi _api;

  LeaveRepository() : _api = BaromApi();

  Future<PaginatedResponse<LeaveRequest>> getMyLeaves({
    int page = 1,
    int perPage = 20,
    RequestFilter filter = const RequestFilter(),
  }) async {
    final response = await _api.dio.get('/leave-requests/my-leaves', queryParameters: {
      'page': page,
      'per_page': perPage,
      ...filter.toQuery(),
    });
    final data = response.data as Map<String, dynamic>;
    final result = _parseMyLeaves(data);
    // Only the plain first page is what the screen opens with.
    if (page == 1 && !filter.isActive) ResponseCache.write(CacheKeys.myLeaves, data);
    return result;
  }

  PaginatedResponse<LeaveRequest> _parseMyLeaves(Map<String, dynamic> data) => PaginatedResponse.fromJson(
        data,
        (item) => LeaveRequest.fromJson(item as Map<String, dynamic>),
      );

  List<LeaveType> _parseLeaveTypes(Map<String, dynamic> data) {
    final items = data['data'] as List<dynamic>? ?? [];
    return items
        .map((e) => LeaveType.fromJson(e as Map<String, dynamic>))
        .where((t) => t.status == 'Active')
        .toList();
  }

  List<LeaveEntitlement> _parseEntitlements(Map<String, dynamic> data) {
    final items = data['data'] as List<dynamic>? ?? [];
    return items.map((e) => LeaveEntitlement.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Everything the Leaves screen showed last time (null if never opened), so it
  /// opens at once and refreshes in the background.
  ({
    PaginatedResponse<LeaveRequest> leaves,
    List<LeaveType> types,
    Map<String, dynamic> stats,
    List<LeaveEntitlement> entitlements,
  })? peekScreen() {
    final leaves = ResponseCache.read(CacheKeys.myLeaves);
    if (leaves is! Map<String, dynamic>) return null;
    try {
      final types = ResponseCache.read(CacheKeys.leaveTypes);
      final stats = ResponseCache.read(CacheKeys.leaveStats);
      final entitlements = ResponseCache.read(CacheKeys.leaveEntitlements);
      return (
        leaves: _parseMyLeaves(leaves),
        types: types is Map<String, dynamic> ? _parseLeaveTypes(types) : <LeaveType>[],
        stats: stats is Map<String, dynamic> ? stats : <String, dynamic>{},
        entitlements: entitlements is Map<String, dynamic> ? _parseEntitlements(entitlements) : <LeaveEntitlement>[],
      );
    } catch (_) {
      return null;
    }
  }

  Future<LeaveRequest> getLeaveDetail(int id) async {
    final response = await _api.dio.get('/leave-requests/$id');
    final data = response.data as Map<String, dynamic>;
    if (data['success'] == true && data['data'] != null) {
      return LeaveRequest.fromJson(data['data'] as Map<String, dynamic>);
    }
    throw Exception('Failed to load leave detail');
  }

  Future<ApiResponse<LeaveRequest>> createLeaveRequest({
    required int leaveTypeId,
    required String startDate,
    required String endDate,
    required String reason,
    bool halfDay = false,
    String? halfDaySession,
    String? contactDuringLeave,
  }) async {
    try {
      final response = await _api.dio.post('/leave-requests', data: {
        'leave_type_id': leaveTypeId,
        'start_date': startDate,
        'end_date': endDate,
        'reason': reason,
        'half_day': halfDay,
        if (halfDaySession != null) 'half_day_session': halfDaySession,
        if (contactDuringLeave != null) 'contact_during_leave': contactDuringLeave,
      });
      final json = response.data as Map<String, dynamic>;
      return ApiResponse.fromJson(
        json,
        (data) => LeaveRequest.fromJson(data as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<void> cancelLeaveRequest(int id) async {
    try {
      await _api.dio.patch('/leave-request-actions/$id/cancel');
    } on DioException catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<List<LeaveType>> getLeaveTypes() async {
    final response = await _api.dio.get('/leave-types', queryParameters: {
      'per_page': 100,
    });
    final data = response.data as Map<String, dynamic>;
    final types = _parseLeaveTypes(data);
    ResponseCache.write(CacheKeys.leaveTypes, data);
    return types;
  }

  /// With [throwOnError] a failed request throws instead of returning an empty
  /// map (pull-to-refresh keeps what is on screen rather than blanking it).
  Future<Map<String, dynamic>> getLeaveStats({bool throwOnError = false}) async {
    try {
      final response = await _api.dio.get('/leave-requests/stats');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        final stats = data['data'] as Map<String, dynamic>;
        ResponseCache.write(CacheKeys.leaveStats, stats);
        return stats;
      }
      if (throwOnError) throw Exception('Unexpected response');
      return {};
    } on DioException catch (e) {
      if (throwOnError) throw Exception(_extractError(e));
      return {};
    } catch (e) {
      if (throwOnError) throw Exception('Unexpected response');
      return {};
    }
  }

  /// The logged-in employee's own balances for the current year
  /// (`GET /leave-entitlements/my`, leave type included). Always asks the server
  /// (the saved copy is only written, never read here).
  /// With [throwOnError] a failed request throws instead of returning an empty
  /// list (pull-to-refresh keeps the balances on screen rather than blanking them).
  /// A response that cannot be parsed counts as a failed request, so it never
  /// takes the rest of the screen down with it. A 404 (older backend without
  /// the endpoint) is an empty list, never an error; so is a 403 (the company
  /// has the leaves module disabled, while the request list is not gated).
  Future<List<LeaveEntitlement>> getLeaveEntitlements({bool throwOnError = false}) async {
    try {
      final response = await _api.dio.get('/leave-entitlements/my', queryParameters: {
        'year': DateTime.now().year,
      });
      final data = response.data as Map<String, dynamic>;
      final entitlements = _parseEntitlements(data);
      ResponseCache.write(CacheKeys.leaveEntitlements, data);
      return entitlements;
    } on DioException catch (e) {
      // A backend without /leave-entitlements/my routes it to show(): 404.
      // That means "no balances to show", not a failure.
      // A 403 is the leaves module being disabled for the company: no balances.
      final status = e.response?.statusCode;
      if (status == 404 || status == 403) return [];
      if (throwOnError) throw Exception(_extractError(e));
      return [];
    } catch (e) {
      if (throwOnError) throw Exception('Unexpected response');
      return [];
    }
  }

  String _extractError(DioException e) {
    if (e.response?.data is Map) {
      final data = e.response!.data as Map<String, dynamic>;
      return (data['message'] ?? data['error'] ?? e.toString()) as String;
    }
    return e.toString();
  }
}
