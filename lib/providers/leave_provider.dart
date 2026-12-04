import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/leave_entitlement.dart';
import '../models/leave_request.dart';
import '../models/leave_type.dart';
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
    );
  }

  /// First load when My Leaves opens (on top of what [peekScreen] restored).
  /// Each part is settled on its own like [refresh]: a part that fails keeps
  /// its previous (saved) value instead of blanking it, and only a failed list
  /// sets [LeaveState.error].
  Future<void> loadInitialData() async {
    state = state.copyWith(isLoading: true, clearError: true);

    // Started together, awaited one by one: none of them can cancel the others.
    final leavesF = _settle(_repo.getMyLeaves(page: 1));
    final typesF = _settle(_repo.getLeaveTypes());
    final statsF = _settle(_repo.getLeaveStats(throwOnError: true));
    final entitlementsF = _settle(_repo.getLeaveEntitlements(throwOnError: true));
    final (leaves, leavesError) = await leavesF;
    final (leaveTypes, _) = await typesF;
    final (stats, _) = await statsF;
    final (entitlements, _) = await entitlementsF;

    state = state.copyWith(
      isLoading: false,
      leaves: leaves?.data,
      leaveTypes: leaveTypes,
      stats: stats,
      entitlements: entitlements,
      currentPage: leaves != null ? 1 : null,
      hasMore: leaves?.hasMore,
      total: leaves?.total,
      listFailed: leavesError != null,
      listError: leavesError?.toString(),
      clearListError: leavesError == null,
      error: leavesError?.toString(),
    );
  }

  Future<void> loadMore() async {
    if (state.isLoading || !state.hasMore) return;
    state = state.copyWith(isLoading: true);
    final nextPage = state.currentPage + 1;
    try {
      final result = await _repo.getMyLeaves(page: nextPage);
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
  /// Only one refresh runs at a time. A user refresh ([strict]) while one is
  /// running joins it (same future, and its stats / balance failures are then
  /// reported too). A refresh after create / cancel waits for the running one
  /// and then fetches again, so it sees the change.
  Future<void> refresh({bool strict = false}) async {
    final running = _refreshing;
    if (running != null) {
      if (strict) {
        _refreshStrict = true;
        return running;
      }
      await running;
      return refresh(strict: strict);
    }
    _refreshStrict = strict;
    // Cleared before any caller awaiting it resumes.
    final future = _doRefresh().whenComplete(() => _refreshing = null);
    _refreshing = future;
    return future;
  }

  Future<void>? _refreshing;
  bool _refreshStrict = false;

  Future<void> _doRefresh() async {
    state = state.copyWith(isLoading: true, clearError: true);

    // Started together, awaited one by one: none of them can cancel the others.
    final leavesF = _settle(_repo.getMyLeaves(page: 1));
    final statsF = _settle(_repo.getLeaveStats(throwOnError: true));
    final entitlementsF = _settle(_repo.getLeaveEntitlements(throwOnError: true));
    final (leaves, leavesError) = await leavesF;
    final (stats, statsError) = await statsF;
    final (entitlements, entitlementsError) = await entitlementsF;

    final error = leavesError ?? (_refreshStrict ? statsError ?? entitlementsError : null);

    state = state.copyWith(
      isLoading: false,
      leaves: leaves?.data,
      stats: stats,
      entitlements: entitlements,
      currentPage: leaves != null ? 1 : null,
      hasMore: leaves?.hasMore,
      total: leaves?.total,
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
      await refresh();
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
      await refresh();
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
      rethrow;
    }
  }
}

final leaveProvider = StateNotifierProvider<LeaveNotifier, LeaveState>((ref) {
  final repo = ref.watch(leaveRepositoryProvider);
  return LeaveNotifier(repo);
});
