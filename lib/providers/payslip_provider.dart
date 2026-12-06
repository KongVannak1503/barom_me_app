import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';

import '../models/payslip.dart';
import '../repositories/payslip_repository.dart';

final payslipRepositoryProvider = Provider<PayslipRepository>((ref) {
  return PayslipRepository();
});

/// Opens a downloaded file with the phone's viewer; throws when none can.
/// Overridden in tests.
final fileOpenerProvider = Provider<Future<void> Function(String path)>((ref) {
  return (path) async {
    final result = await OpenFilex.open(path, type: 'application/pdf', uti: 'com.adobe.pdf');
    if (result.type != ResultType.done) throw Exception(result.message);
  };
});

@immutable
class PayslipListState {
  final bool isLoading;
  final String? error;
  final List<Payslip> payslips;

  const PayslipListState({this.isLoading = false, this.error, this.payslips = const []});

  PayslipListState copyWith({bool? isLoading, String? error, List<Payslip>? payslips, bool clearError = false}) {
    return PayslipListState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      payslips: payslips ?? this.payslips,
    );
  }
}

/// `GET /my-payslips` is not paginated: one refresh loads every payslip.
class PayslipListNotifier extends StateNotifier<PayslipListState> {
  final PayslipRepository _repo;

  PayslipListNotifier(this._repo) : super(_fromSaved(_repo));

  /// Open with the list shown last time; refresh() brings the live one.
  static PayslipListState _fromSaved(PayslipRepository repo) {
    final saved = repo.peekMyPayslips();
    return saved == null ? const PayslipListState() : PayslipListState(payslips: saved);
  }

  /// Bumped by every load: only the newest answer is applied, so a slow
  /// response never replaces a newer list.
  int _generation = 0;

  Future<void> refresh() async {
    final generation = ++_generation;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final payslips = await _repo.getMyPayslips();
      if (!mounted || generation != _generation) return;
      state = state.copyWith(isLoading: false, payslips: payslips);
    } catch (e) {
      if (!mounted || generation != _generation) return;
      state = state.copyWith(isLoading: false, error: e.toString().replaceFirst('Exception: ', ''));
    }
  }
}

final payslipListProvider = StateNotifierProvider<PayslipListNotifier, PayslipListState>((ref) {
  return PayslipListNotifier(ref.watch(payslipRepositoryProvider));
});

@immutable
class PayslipDetailState {
  final bool isLoading;
  final bool isDownloading;
  final String? error;

  /// The server answered 404: the screen shows a translated message.
  final bool notFound;
  final Payslip? payslip;

  const PayslipDetailState({
    this.isLoading = false,
    this.isDownloading = false,
    this.error,
    this.notFound = false,
    this.payslip,
  });

  PayslipDetailState copyWith({
    bool? isLoading,
    bool? isDownloading,
    String? error,
    bool? notFound,
    Payslip? payslip,
    bool clearError = false,
  }) {
    return PayslipDetailState(
      isLoading: isLoading ?? this.isLoading,
      isDownloading: isDownloading ?? this.isDownloading,
      error: clearError ? null : error ?? this.error,
      notFound: clearError ? false : notFound ?? this.notFound,
      payslip: payslip ?? this.payslip,
    );
  }
}

class PayslipDetailNotifier extends StateNotifier<PayslipDetailState> {
  final PayslipRepository _repo;
  final Future<void> Function(String path) _open;
  final int id;

  PayslipDetailNotifier(this._repo, this._open, this.id) : super(const PayslipDetailState());

  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final payslip = await _repo.getPayslip(id);
      if (!mounted || generation != _generation) return;
      state = state.copyWith(isLoading: false, payslip: payslip);
    } on PayslipNotFoundException catch (e) {
      if (!mounted || generation != _generation) return;
      state = state.copyWith(isLoading: false, error: e.toString(), notFound: true);
    } catch (e) {
      if (!mounted || generation != _generation) return;
      state = state.copyWith(isLoading: false, error: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  /// Downloads the PDF and opens it. Throws so the screen can show the error.
  /// On a 404 the stale payslip is dropped so the screen shows its error view.
  Future<void> downloadPdf() async {
    final payslip = state.payslip;
    if (payslip == null || state.isDownloading) return;
    state = state.copyWith(isDownloading: true);
    try {
      final path = await _repo.downloadPdf(payslip);
      // Logged out (or the screen closed) while downloading: open nothing.
      if (!mounted) return;
      await _open(path);
    } on PayslipNotFoundException catch (e) {
      if (mounted) state = PayslipDetailState(error: e.toString(), notFound: true);
      rethrow;
    } finally {
      if (mounted) state = state.copyWith(isDownloading: false);
    }
  }
}

final payslipDetailProvider =
    StateNotifierProvider.autoDispose.family<PayslipDetailNotifier, PayslipDetailState, int>((ref, id) {
  return PayslipDetailNotifier(ref.watch(payslipRepositoryProvider), ref.watch(fileOpenerProvider), id);
});
