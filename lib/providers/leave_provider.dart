import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/leave_entitlement.dart';
import '../models/leave_request.dart';
import '../models/leave_type.dart';
import '../models/request_filter.dart';
import '../repositories/leave_repository.dart';

final leaveRepositoryProvider = Provider<LeaveRepository>((ref) {
  return LeaveRepository();
});

@immutable
class LeaveState {
  final bool isLoading;
  final bool isSubmitting;
  final String? error;
  final List<LeaveRequest> leaves;
  final List<LeaveType> leaveTypes;
  final List<LeaveEntitlement> entitlements;
  final Map<String, dynamic> stats;
  final int currentPage;
  final bool hasMore;
  final int total;

  /// The last load / refresh of the request list itself failed ([error] can
  /// also come from stats or balances alone, which keep the list usable).
  final bool listFailed;

  /// The error of the last failed list load. Unlike [error] it is not cleared
  /// when a refresh starts, only when the list loads, so the inline list error
  /// keeps its message while a retry is running.
  final String? listError;

  /// Filters for the request list (sent to the server). Stats and balances
  /// are never filtered.
  final RequestFilter filter;

  /// The list for the current filter has been loaded at least once (or was
  /// restored from the last visit). Until then the screen shows the loading
  /// skeleton; after it, even an empty list shows at once ("No requests yet")
  /// while a refresh runs quietly. A new filter clears it.
  final bool listLoaded;

  const LeaveState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.error,
    this.leaves = const [],
    this.leaveTypes = const [],
    this.entitlements = const [],
    this.stats = const {},
    this.currentPage = 1,
    this.hasMore = false,
    this.total = 0,
    this.listFailed = false,
    this.listError,
    this.filter = const RequestFilter(),
    this.listLoaded = false,
  });

  LeaveState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    String? error,
    List<LeaveRequest>? leaves,
    List<LeaveType>? leaveTypes,
    List<LeaveEntitlement>? entitlements,
    Map<String, dynamic>? stats,
    int? currentPage,
    bool? hasMore,
    int? total,
    bool? listFailed,
    String? listError,
    RequestFilter? filter,
    bool? listLoaded,
    bool clearError = false,
    bool clearListError = false,
  }) {
    return LeaveState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : error ?? this.error,
      leaves: leaves ?? this.leaves,
      leaveTypes: leaveTypes ?? this.leaveTypes,
      entitlements: entitlements ?? this.entitlements,
      stats: stats ?? this.stats,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      total: total ?? this.total,
      listFailed: listFailed ?? this.listFailed,
      listError: clearListError ? null : listError ?? this.listError,
      filter: filter ?? this.filter,
      listLoaded: listLoaded ?? this.listLoaded,
    );
  }
}

class LeaveNotifier extends StateNotifier<LeaveState> {
  final LeaveRepository _repo;

  LeaveNotifier(this._repo) : super(_fromSaved(_repo));

  /// Open with what the screen showed last time; loadInitialData() refreshes it.
  static LeaveState _fromSaved(LeaveRepository repo) {
    final saved = repo.peekScreen();
    if (saved == null) return const LeaveState();
    return LeaveState(
      leaves: saved.leaves.data,
      leaveTypes: saved.types,
      stats: saved.stats,
      entitlements: saved.entitlements,
      hasMore: saved.leaves.hasMore,
      total: saved.leaves.total,
      listLoaded: true,
    );
  }

  /// First load when My Leaves opens (on top of what [peekScreen] restored).
  /// Each part is settled on its own like [refresh]: a part that fails keeps
  /// its previous (saved) value instead of blanking it, and only a failed list
  /// sets [LeaveState.error].
  ///
  /// It shares the single-flight guard of [refresh]: while a load or refresh
  /// is running it joins that one instead of starting a second set of requests.
  Future<void> loadInitialData() {
    final busy = _followUp ?? _running;
    if (busy != null) return busy;
    return _start(strict: false, withTypes: true);
  }

  /// Show the request list for [filter]. The list on screen belonged to the
  /// old filter, so it is cleared and loaded again (through the same
  /// single-flight guard as [refresh]: a load already running is followed by
  /// one fetch with the new filter, and its own result is not shown).
  Future<void> setFilter(RequestFilter filter) {
    if (filter == state.filter) return Future.value();
    state = state.copyWith(
      filter: filter,
      leaves: const [],
      currentPage: 1,
      hasMore: false,
      total: 0,
      listFailed: false,
      listLoaded: false,
      clearListError: true,
    );
    return refresh();
  }

  Future<void> loadMore() async {
    if (state.isLoading || !state.hasMore) return;
    state = state.copyWith(isLoading: true);
    final nextPage = state.currentPage + 1;
    final filter = state.filter;
    try {
      final result = await _repo.getMyLeaves(page: nextPage, filter: filter);
      if (!mounted) return;
      if (state.filter != filter) {
        state = state.copyWith(isLoading: false);
        return;
      }
      state = state.copyWith(
        isLoading: false,
        leaves: [...state.leaves, ...result.data],
        currentPage: nextPage,
        hasMore: result.hasMore,
        total: result.total,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Fetch the list, stats and balances again from the server. Each part is
  /// applied on its own: a fresh list is always shown, and stats / balances
  /// that fail to load keep their previous values (never blanked).
  ///
  /// [LeaveState.error] is set when the list fails, and with [strict] (user
  /// pull-to-refresh, which reports it) also when stats or balances fail.
  /// After create / cancel (no one to report it) a stats or balance failure
  /// is silent.
  ///
  /// Only one load runs at a time ([loadInitialData] included). A user refresh
  /// ([strict]) while one is running joins it (same future, and its stats /
  /// balance failures are then reported too). A refresh after create / cancel
  /// while one is running schedules one follow-up fetch after it, so it sees
  /// the change; every such caller shares that single follow-up.
  Future<void> refresh({bool strict = false}) {
    final running = _running;
    if (running == null) return _start(strict: strict);
    if (strict) {
      _strict = true;
      return running;
    }
    return _followUp ??= running.then((_) {
      _followUp = null;
      return _start(strict: false);
    });
  }

  /// Whether a load or refresh is running right now.
  bool get _busy => _running != null;

  /// The load or refresh in flight.
  Future<void>? _running;

  /// The one refresh queued after [_running] (create / cancel during a load).
  Future<void>? _followUp;
  bool _strict = false;

  Future<void> _start({required bool strict, bool withTypes = false}) {
    _strict = strict;
    // Cleared before any caller awaiting it resumes.
    final future = _load(withTypes: withTypes).whenComplete(() => _running = null);
    _running = future;
    return future;
  }

  Future<void> _load({required bool withTypes}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final filter = state.filter;

    // Started together, awaited one by one: none of them can cancel the others.
    final leavesF = _settle(_repo.getMyLeaves(page: 1, filter: filter));
    final typesF = withTypes ? _settle(_repo.getLeaveTypes()) : null;
    final statsF = _settle(_repo.getLeaveStats(throwOnError: true));
    final entitlementsF = _settle(_repo.getLeaveEntitlements(throwOnError: true));
    final (leaves, leavesError) = await leavesF;
    final (leaveTypes, _) = typesF != null ? await typesF : (null, null);
    final (stats, statsError) = await statsF;
    final (entitlements, entitlementsError) = await entitlementsF;
    if (!mounted) return;

    // The filter changed while this ran: its list is for the old filter and is
    // not shown (setFilter queued a fetch for the new one). Stats, balances and
    // types are not filtered and still apply.
    if (state.filter != filter) {
      state = state.copyWith(
        leaveTypes: leaveTypes,
        stats: stats,
        entitlements: entitlements,
        error: _strict ? (statsError ?? entitlementsError)?.toString() : null,
      );
      return;
    }

    final error = leavesError ?? (_strict ? statsError ?? entitlementsError : null);

    state = state.copyWith(
      isLoading: false,
      leaves: leaves?.data,
      leaveTypes: leaveTypes,
      stats: stats,
      entitlements: entitlements,
      currentPage: leaves != null ? 1 : null,
      hasMore: leaves?.hasMore,
      total: leaves?.total,
      listLoaded: true,
      listFailed: leavesError != null,
      listError: leavesError?.toString(),
      clearListError: leavesError == null,
      error: error?.toString(),
    );
  }

  static Future<(T?, Object?)> _settle<T>(Future<T> future) async {
    try {
      return (await future, null);
    } catch (e) {
      return (null, e);
    }
  }

  Future<void> createLeaveRequest({
    required int leaveTypeId,
    required String startDate,
    required String endDate,
    required String reason,
    bool halfDay = false,
    String? halfDaySession,
    String? contactDuringLeave,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repo.createLeaveRequest(
        leaveTypeId: leaveTypeId,
        startDate: startDate,
        endDate: endDate,
        reason: reason,
        halfDay: halfDay,
        halfDaySession: halfDaySession,
        contactDuringLeave: contactDuringLeave,
      );
      state = state.copyWith(isSubmitting: false);
      await _refreshAfterChange();
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> cancelLeaveRequest(int id) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repo.cancelLeaveRequest(id);
      state = state.copyWith(isSubmitting: false);
      await _refreshAfterChange();
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
      rethrow;
    }
  }

  /// Show a create / cancel. When nothing is loading, waits for the fresh data
  /// (one round-trip). When a load is running, the change is already saved on
  /// the server: queue the follow-up refresh and return without waiting two
  /// round-trips for it.
  Future<void> _refreshAfterChange() async {
    if (_busy) {
      unawaited(refresh());
    } else {
      await refresh();
    }
  }
}

final leaveProvider = StateNotifierProvider<LeaveNotifier, LeaveState>((ref) {
  final repo = ref.watch(leaveRepositoryProvider);
  return LeaveNotifier(repo);
});
