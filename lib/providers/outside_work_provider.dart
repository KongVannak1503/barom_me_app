import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/outside_work_request.dart';
import '../models/request_filter.dart';
import '../repositories/outside_work_repository.dart';

final outsideWorkRepositoryProvider = Provider<OutsideWorkRepository>((ref) {
  return OutsideWorkRepository();
});

@immutable
class OutsideWorkState {
  final bool isLoading;
  final bool isSubmitting;
  final String? error;
  final List<OutsideWorkRequest> requests;
  final int currentPage;
  final bool hasMore;
  final int total;

  /// Filters for the list (sent to the server).
  final RequestFilter filter;

  /// The list for the current filter has been loaded at least once (or was
  /// restored from the last visit). Until then the screen shows the loading
  /// skeleton; after it, even an empty list shows at once ("No requests yet")
  /// while a refresh runs quietly. A new filter clears it.
  final bool listLoaded;

  const OutsideWorkState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.error,
    this.requests = const [],
    this.currentPage = 1,
    this.hasMore = false,
    this.total = 0,
    this.filter = const RequestFilter(),
    this.listLoaded = false,
  });

  OutsideWorkState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    String? error,
    List<OutsideWorkRequest>? requests,
    int? currentPage,
    bool? hasMore,
    int? total,
    RequestFilter? filter,
    bool? listLoaded,
    bool clearError = false,
  }) {
    return OutsideWorkState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : error ?? this.error,
      requests: requests ?? this.requests,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      total: total ?? this.total,
      filter: filter ?? this.filter,
      listLoaded: listLoaded ?? this.listLoaded,
    );
  }
}

class OutsideWorkNotifier extends StateNotifier<OutsideWorkState> {
  final OutsideWorkRepository _repo;

  OutsideWorkNotifier(this._repo) : super(_fromSaved(_repo));

  /// Open with the list shown last time; refresh() brings the live one.
  static OutsideWorkState _fromSaved(OutsideWorkRepository repo) {
    final saved = repo.peekMyRequests();
    if (saved == null) return const OutsideWorkState();
    return OutsideWorkState(requests: saved.data, hasMore: saved.hasMore, total: saved.total, listLoaded: true);
  }

  /// Bumped by every first-page load: only the newest one is applied, so a
  /// slow response for an old filter never replaces the current list.
  int _generation = 0;

  Future<void> refresh() async {
    final generation = ++_generation;
    final filter = state.filter;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _repo.getMyRequests(page: 1, filter: filter);
      if (!mounted || generation != _generation) return;
      state = state.copyWith(
        isLoading: false,
        requests: result.data,
        currentPage: 1,
        hasMore: result.hasMore,
        total: result.total,
        listLoaded: true,
      );
    } catch (e) {
      if (!mounted || generation != _generation) return;
      state = state.copyWith(isLoading: false, error: e.toString(), listLoaded: true);
    }
  }

  /// Show the list for [filter]: the old list is cleared and loaded again.
  Future<void> setFilter(RequestFilter filter) {
    if (filter == state.filter) return Future.value();
    state = state.copyWith(filter: filter, requests: const [], currentPage: 1, hasMore: false, total: 0, listLoaded: false);
    return refresh();
  }

  Future<void> loadMore() async {
    if (state.isLoading || !state.hasMore) return;
    state = state.copyWith(isLoading: true);
    final nextPage = state.currentPage + 1;
    final generation = _generation;
    try {
      final result = await _repo.getMyRequests(page: nextPage, filter: state.filter);
      if (!mounted || generation != _generation) return;
      state = state.copyWith(
        isLoading: false,
        requests: [...state.requests, ...result.data],
        currentPage: nextPage,
        hasMore: result.hasMore,
        total: result.total,
      );
    } catch (e) {
      if (!mounted || generation != _generation) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
  /// Returns whether the request was auto-approved.
  Future<bool> createRequest({
    required String startDate,
    String? endDate,
    required String reason,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final result = await _repo.createRequest(
        startDate: startDate,
        endDate: endDate,
        reason: reason,
      );
      state = state.copyWith(isSubmitting: false);
      await refresh();
      return result.autoApproved;
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> cancelRequest(int id) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repo.cancelRequest(id);
      state = state.copyWith(isSubmitting: false);
      await refresh();
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
      rethrow;
    }
  }
}

final outsideWorkProvider =
    StateNotifierProvider<OutsideWorkNotifier, OutsideWorkState>((ref) {
      final repo = ref.watch(outsideWorkRepositoryProvider);
      return OutsideWorkNotifier(repo);
    });
