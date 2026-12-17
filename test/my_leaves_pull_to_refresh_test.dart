import 'dart:async';

import 'package:barom_me_app/l10n/app_localizations.dart';
import 'package:barom_me_app/models/api_response.dart';
import 'package:barom_me_app/models/leave_entitlement.dart';
import 'package:barom_me_app/models/leave_request.dart';
import 'package:barom_me_app/models/leave_type.dart';
import 'package:barom_me_app/models/paginated_response.dart';
import 'package:barom_me_app/models/request_filter.dart';
import 'package:barom_me_app/providers/leave_provider.dart';
import 'package:barom_me_app/repositories/leave_repository.dart';
import 'package:barom_me_app/screens/leaves/my_leaves_screen.dart';
import 'package:barom_me_app/services/barom_api.dart';
import 'package:barom_me_app/widgets/common/skeleton.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

LeaveEntitlement _annual({required double entitled, required double remaining}) => LeaveEntitlement(
      id: 1,
      employeeId: 7,
      leaveTypeId: 3,
      year: 2026,
      entitledDays: entitled,
      usedDays: entitled - remaining,
      remainingDays: remaining,
      leaveTypeName: 'Annual Leave',
      leaveTypeColor: '#3B82F6',
    );

LeaveRequest _leave(int id, {String status = 'Pending'}) => LeaveRequest.fromJson({
      'id': id,
      'employee_id': 7,
      'leave_type_id': 4,
      'start_date': '2026-12-07',
      'end_date': '2026-12-07',
      'reason': 'Flu',
      'status': status,
      'leave_type': {'name': 'Sick Leave', 'code': 'SL'},
    });

/// A repository that never touches the network: answers come from the test.
/// Like the real one, stats and balances that fail return empty unless
/// `throwOnError` is set, in which case they throw.
class _FakeLeaveRepository extends LeaveRepository {
  List<LeaveEntitlement> entitlements;
  List<LeaveRequest> leaves = [];
  Map<String, dynamic> stats = {};
  bool failLeaves = false;
  bool failStats = false;
  bool failEntitlements = false;
  Object error = Exception('No connection');
  Completer<void>? hold;
  int entitlementCalls = 0;
  int myLeavesCalls = 0;
  int createCalls = 0;

  /// Answer with the list as it was when the request was sent (a slow
  /// response that predates a later change), not as it is when it is released.
  bool snapshotLeaves = false;

  _FakeLeaveRepository(this.entitlements);

  /// Every request fails.
  set fail(bool value) => failLeaves = failStats = failEntitlements = value;

  Future<void> _wait() async {
    final h = hold;
    if (h != null) await h.future;
  }

  @override
  Future<PaginatedResponse<LeaveRequest>> getMyLeaves({
    int page = 1,
    int perPage = 20,
    RequestFilter filter = const RequestFilter(),
  }) async {
    myLeavesCalls++;
    final sent = leaves;
    await _wait();
    if (failLeaves) throw error;
    final data = snapshotLeaves ? sent : leaves;
    return PaginatedResponse(data: data, currentPage: 1, lastPage: 1, total: data.length, perPage: 20);
  }

  @override
  Future<List<LeaveType>> getLeaveTypes() async => [];

  @override
  Future<Map<String, dynamic>> getLeaveStats({bool throwOnError = false}) async {
    await _wait();
    if (failStats) {
      if (throwOnError) throw error;
      return {};
    }
    return stats;
  }

  @override
  Future<List<LeaveEntitlement>> getLeaveEntitlements({bool throwOnError = false}) async {
    entitlementCalls++;
    await _wait();
    if (failEntitlements) {
      if (throwOnError) throw error;
      return [];
    }
    return entitlements;
  }

  @override
  Future<void> cancelLeaveRequest(int id) async {}

  @override
  Future<ApiResponse<LeaveRequest>> createLeaveRequest({
    required int leaveTypeId,
    required String startDate,
    required String endDate,
    required String reason,
    bool halfDay = false,
    String? halfDaySession,
    String? contactDuringLeave,
  }) async {
    createCalls++;
    return const ApiResponse(success: true);
  }

  /// What the screen showed last time (restored before loadInitialData()).
  ({
    PaginatedResponse<LeaveRequest> leaves,
    List<LeaveType> types,
    Map<String, dynamic> stats,
    List<LeaveEntitlement> entitlements,
  })? saved;

  @override
  peekScreen() => saved;
}

({
  PaginatedResponse<LeaveRequest> leaves,
  List<LeaveType> types,
  Map<String, dynamic> stats,
  List<LeaveEntitlement> entitlements,
}) _savedScreen({
  List<LeaveRequest> leaves = const [],
  Map<String, dynamic> stats = const {},
  List<LeaveEntitlement> entitlements = const [],
}) =>
    (
      leaves: PaginatedResponse(data: leaves, currentPage: 1, lastPage: 1, total: leaves.length, perPage: 20),
      types: <LeaveType>[],
      stats: stats,
      entitlements: entitlements,
    );

void main() {
  Future<void> pumpScreen(WidgetTester tester, _FakeLeaveRepository repo) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [leaveRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MyLeavesScreen(),
      ),
    ));
    await tester.pump(); // post-frame: loadInitialData()
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> pullDown(WidgetTester tester) async {
    await tester.fling(find.byType(ListView).first, const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('first visit: the loading skeleton', (tester) async {
    final repo = _FakeLeaveRepository([])..hold = Completer<void>();
    await pumpScreen(tester, repo);
    expect(find.byType(SkeletonList), findsOneWidget);
    repo.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonList), findsNothing);
    expect(find.text('No leave requests yet'), findsOneWidget);
  });

  testWidgets('seen before with no requests: shown at once, no skeleton or spinner while it refreshes',
      (tester) async {
    final repo = _FakeLeaveRepository([])
      ..saved = _savedScreen()
      ..hold = Completer<void>();
    await pumpScreen(tester, repo);
    expect(find.byType(SkeletonList), findsNothing);
    expect(find.byKey(const Key('leave-list-loading')), findsNothing);
    expect(find.text('No leave requests yet'), findsOneWidget);
    repo.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('No leave requests yet'), findsOneWidget);
  });

  testWidgets('shows entitled and remaining days per leave type', (tester) async {
    final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12.5)]);
    await pumpScreen(tester, repo);

    expect(find.byKey(const Key('leave-balance-section')), findsOneWidget);
    expect(find.text('Leave balance'), findsOneWidget);
    expect(find.text('Annual Leave'), findsOneWidget);
    expect(find.text('Entitled'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('Remaining'), findsOneWidget);
    expect(find.text('12.5'), findsOneWidget);
  });

  testWidgets('no balances: no balance section', (tester) async {
    await pumpScreen(tester, _FakeLeaveRepository([]));
    expect(find.byKey(const Key('leave-balance-section')), findsNothing);
    expect(find.text('No leave requests yet'), findsOneWidget);
  });

  testWidgets('pulling down re-fetches the balances, even with no requests; the indicator waits for it',
      (tester) async {
    final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)]);
    await pumpScreen(tester, repo);
    expect(repo.entitlementCalls, 1);

    repo.entitlements = [_annual(entitled: 18, remaining: 10)];
    repo.hold = Completer<void>();
    await pullDown(tester);

    expect(repo.entitlementCalls, 2);
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);

    repo.hold!.complete();
    repo.hold = null;
    await tester.pumpAndSettle();

    expect(find.byType(RefreshProgressIndicator), findsNothing);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('12'), findsNothing);
  });

  testWidgets('a failed refresh keeps the balances and shows the error in a snackbar', (tester) async {
    final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)]);
    await pumpScreen(tester, repo);

    repo.fail = true;
    await pullDown(tester);
    await tester.pumpAndSettle();

    expect(repo.entitlementCalls, 2);
    expect(find.text('Annual Leave'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('Could not refresh'), findsOneWidget);
  });

  testWidgets('only the balances fail on refresh: new list shown, old balances kept, snackbar', (tester) async {
    final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)]);
    await pumpScreen(tester, repo);

    repo.leaves = [_leave(1)];
    repo.entitlements = [_annual(entitled: 18, remaining: 10)];
    repo.failEntitlements = true;
    await pullDown(tester);
    await tester.pumpAndSettle();

    expect(repo.myLeavesCalls, 2);
    expect(find.text('Sick Leave'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('10'), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Could not refresh: No connection'), findsOneWidget);
  });

  testWidgets('only the stats fail on refresh: new list shown, old stats and balances kept, snackbar',
      (tester) async {
    final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)])..stats = {'total_pending': 4};
    await pumpScreen(tester, repo);
    expect(find.text('4'), findsOneWidget);

    repo.leaves = [_leave(1)];
    repo.stats = {'total_pending': 7};
    repo.failStats = true;
    await pullDown(tester);
    await tester.pumpAndSettle();

    expect(find.text('Sick Leave'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('7'), findsNothing);
    expect(find.text('12'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('Could not refresh'), findsOneWidget);
  });

  testWidgets('the snackbar shows a short message, not the raw Dio error', (tester) async {
    final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)]);
    await pumpScreen(tester, repo);

    repo.error = Exception('DioException [connection timeout]: The request connection took longer than '
        '0:00:15.000000 and it was aborted.');
    repo.failEntitlements = true;
    await pullDown(tester);
    await tester.pumpAndSettle();

    expect(
      find.text('Could not refresh: Could not reach the server. Check your connection and try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('DioException'), findsNothing);
    expect(find.textContaining('Exception:'), findsNothing);
  });

  test('friendlyLeaveError: strips the prefix, keeps server messages, hides raw errors', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    expect(friendlyLeaveError('Exception: Employee not found', l10n), 'Employee not found');
    expect(friendlyLeaveError('Exception: DioException [bad response]: status 500', l10n), l10n.somethingWentWrong);
    expect(friendlyLeaveError("type 'String' is not a subtype of type 'num?' in type cast", l10n),
        l10n.somethingWentWrong);
  });

  testWidgets('opening with saved balances: a failed balance call on load keeps them, no error',
      (tester) async {
    final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 10)])
      ..saved = _savedScreen(stats: {'total_pending': 4}, entitlements: [_annual(entitled: 18, remaining: 12)])
      ..leaves = [_leave(1)]
      ..stats = {'total_pending': 7}
      ..failEntitlements = true
      ..failStats = true;
    await pumpScreen(tester, repo);
    await tester.pumpAndSettle();

    expect(find.text('Sick Leave'), findsOneWidget); // the list loaded
    expect(find.text('12'), findsOneWidget); // saved balance kept
    expect(find.text('4'), findsOneWidget); // saved stats kept, not 0
    expect(find.text('Retry'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('first open with only the stats failing: normal view, not "Something went wrong"',
      (tester) async {
    final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)])..failStats = true;
    await pumpScreen(tester, repo);
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsNothing);
    expect(find.byKey(const Key('leave-balance-section')), findsOneWidget);
    expect(find.text('No leave requests yet'), findsOneWidget);
  });

  testWidgets('no requests and no balances, stats fail on pull: empty view plus snackbar, not the error page',
      (tester) async {
    final repo = _FakeLeaveRepository([]);
    await pumpScreen(tester, repo);
    expect(find.text('No leave requests yet'), findsOneWidget);

    repo.failStats = true;
    await pullDown(tester);
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsNothing);
    expect(find.text('No leave requests yet'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('Could not refresh'), findsOneWidget);
  });

  testWidgets('pull-to-refresh works from the error state', (tester) async {
    final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)])..fail = true;
    await pumpScreen(tester, repo);

    expect(find.text('Retry'), findsOneWidget);
    expect(find.byKey(const Key('leave-balance-section')), findsNothing);
    final callsBefore = repo.myLeavesCalls;

    repo.fail = false;
    await pullDown(tester);
    await tester.pump(const Duration(seconds: 1));

    expect(repo.myLeavesCalls, callsBefore + 1);
    expect(find.text('Retry'), findsNothing);
    expect(find.byKey(const Key('leave-balance-section')), findsOneWidget);
  });

  testWidgets('list fails, balances load, nothing saved: inline error + Retry under the balances',
      (tester) async {
    final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)])..failLeaves = true;
    await pumpScreen(tester, repo);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('leave-balance-section')), findsOneWidget);
    expect(find.byKey(const Key('leave-list-error')), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('No connection'), findsOneWidget);
    expect(find.text('No leave requests yet'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);

    // Retry re-fetches; still failing keeps the inline error (plus the usual snackbar).
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(repo.myLeavesCalls, 2);
    expect(find.byKey(const Key('leave-list-error')), findsOneWidget);
    expect(find.textContaining('Could not refresh'), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.byType(MyLeavesScreen))).clearSnackBars();
    await tester.pumpAndSettle();

    // Retry once the server is back: the list shows, the error goes.
    repo.failLeaves = false;
    repo.leaves = [_leave(1)];
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(repo.myLeavesCalls, 3);
    expect(find.byKey(const Key('leave-list-error')), findsNothing);
    expect(find.text('Sick Leave'), findsOneWidget);
    expect(find.byKey(const Key('leave-balance-section')), findsOneWidget);
  });

  testWidgets('while Retry runs: the inline error keeps its message, shows progress, no second request',
      (tester) async {
    final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)])..failLeaves = true;
    await pumpScreen(tester, repo);
    await tester.pumpAndSettle();
    expect(find.text('No connection'), findsOneWidget);
    expect(repo.myLeavesCalls, 1);

    // A slow network: the retry is held until the test releases it.
    repo.hold = Completer<void>();
    await tester.tap(find.text('Retry'));
    await tester.pump(); // one frame, before the request finishes

    expect(repo.myLeavesCalls, 2);
    expect(find.byKey(const Key('leave-list-error')), findsOneWidget);
    expect(find.text('No connection'), findsOneWidget);
    expect(find.text('Something went wrong'), findsNothing);
    expect(find.byKey(const Key('leave-list-retrying')), findsOneWidget);
    expect(find.text('Retry'), findsNothing);

    // The app-bar refresh and a pull during the retry join it: no overlapping request.
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump();
    await tester.fling(find.byType(ListView).first, const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(repo.myLeavesCalls, 2);

    repo.failLeaves = false;
    repo.leaves = [_leave(1)];
    repo.hold!.complete();
    repo.hold = null;
    await tester.pumpAndSettle();

    expect(repo.myLeavesCalls, 2);
    expect(find.byKey(const Key('leave-list-error')), findsNothing);
    expect(find.byKey(const Key('leave-list-retrying')), findsNothing);
    expect(find.text('Sick Leave'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('taps and a pull during a failing refresh: one snackbar, not one per tap', (tester) async {
    final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)])..failLeaves = true;
    await pumpScreen(tester, repo);
    await tester.pumpAndSettle();

    repo.hold = Completer<void>();
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump();
    await tester.fling(find.byType(ListView).first, const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(repo.myLeavesCalls, 2);

    repo.failEntitlements = true; // balances fail too: still the one refresh, one report
    repo.hold!.complete();
    repo.hold = null;
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('leave-list-error')), findsOneWidget);
    expect(find.textContaining('Could not refresh'), findsOneWidget);
    // Snackbars queue one after another: nothing may be waiting behind this one.
    ScaffoldMessenger.of(tester.element(find.byType(MyLeavesScreen))).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('list fails with a saved empty list: inline error, not "No leave requests yet"', (tester) async {
    final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)])
      ..saved = _savedScreen(entitlements: [_annual(entitled: 18, remaining: 12)])
      ..failLeaves = true;
    await pumpScreen(tester, repo);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('leave-list-error')), findsOneWidget);
    expect(find.text('No leave requests yet'), findsNothing);
  });

  testWidgets('a non-hex leave type colour falls back instead of throwing', (tester) async {
    final repo = _FakeLeaveRepository([
      LeaveEntitlement(
        id: 1,
        employeeId: 7,
        leaveTypeId: 3,
        year: 2026,
        entitledDays: 18,
        usedDays: 0,
        remainingDays: 18,
        leaveTypeName: 'Annual Leave',
        leaveTypeColor: '#zzzzzz',
      ),
    ]);
    await pumpScreen(tester, repo);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Annual Leave'), findsOneWidget);
  });

  group('LeaveNotifier.refresh', () {
    ProviderContainer containerFor(_FakeLeaveRepository repo) {
      final container = ProviderContainer(overrides: [leaveRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(container.dispose);
      return container;
    }

    test('after cancel, stats failing: the leave shows its new status, old stats kept, no error', () async {
      final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)])
        ..leaves = [_leave(1)]
        ..stats = {'total_pending': 1};
      final container = containerFor(repo);
      final notifier = container.read(leaveProvider.notifier);
      await notifier.loadInitialData();

      repo.leaves = [_leave(1, status: 'Cancelled')];
      repo.failStats = true;
      await notifier.cancelLeaveRequest(1);

      final state = container.read(leaveProvider);
      expect(state.leaves.single.status, 'Cancelled');
      expect(state.stats, {'total_pending': 1});
      expect(state.entitlements.single.remainingDays, 12);
      expect(state.error, isNull);
      expect(state.isLoading, isFalse);
    });

    test('initial load with the balance call failing keeps the saved balances and stats', () async {
      final repo = _FakeLeaveRepository([])
        ..saved = _savedScreen(stats: {'total_pending': 2}, entitlements: [_annual(entitled: 18, remaining: 12)])
        ..leaves = [_leave(1)]
        ..failEntitlements = true
        ..failStats = true;
      final container = containerFor(repo);
      final notifier = container.read(leaveProvider.notifier);
      expect(container.read(leaveProvider).entitlements.single.remainingDays, 12);

      await notifier.loadInitialData();

      final state = container.read(leaveProvider);
      expect(state.leaves, hasLength(1));
      expect(state.entitlements.single.remainingDays, 12);
      expect(state.stats, {'total_pending': 2});
      expect(state.error, isNull);
      expect(state.listFailed, isFalse);
      expect(state.isLoading, isFalse);
    });

    test('initial load with the list failing keeps the saved list and reports the error', () async {
      final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 10)])
        ..saved = _savedScreen(leaves: [_leave(1)])
        ..failLeaves = true;
      final container = containerFor(repo);
      await container.read(leaveProvider.notifier).loadInitialData();

      final state = container.read(leaveProvider);
      expect(state.leaves, hasLength(1));
      expect(state.entitlements.single.remainingDays, 10);
      expect(state.error, contains('No connection'));
      expect(state.listFailed, isTrue);
    });

    test('a strict refresh while one is running joins it: one request, same result', () async {
      final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)]);
      final container = containerFor(repo);
      final notifier = container.read(leaveProvider.notifier);
      await notifier.loadInitialData();
      final callsBefore = repo.myLeavesCalls;

      repo.hold = Completer<void>();
      repo.leaves = [_leave(1)];
      final first = notifier.refresh(strict: true);
      final second = notifier.refresh(strict: true);
      repo.hold!.complete();
      await Future.wait([first, second]);

      expect(repo.myLeavesCalls, callsBefore + 1);
      final state = container.read(leaveProvider);
      expect(state.leaves, hasLength(1));
      expect(state.isLoading, isFalse);

      // Once it is done, the next refresh fetches again.
      repo.hold = null;
      await notifier.refresh(strict: true);
      expect(repo.myLeavesCalls, callsBefore + 2);
    });

    test('a strict refresh joining a non-strict one still reports a balance failure', () async {
      final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)]);
      final container = containerFor(repo);
      final notifier = container.read(leaveProvider.notifier);
      await notifier.loadInitialData();

      repo.hold = Completer<void>();
      repo.failEntitlements = true;
      final first = notifier.refresh();
      final second = notifier.refresh(strict: true);
      repo.hold!.complete();
      await Future.wait([first, second]);

      final state = container.read(leaveProvider);
      expect(state.entitlements.single.remainingDays, 12);
      expect(state.error, contains('No connection'));
    });

    test('cancel during a running refresh returns once saved, then one more fetch shows it', () async {
      final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)])..leaves = [_leave(1)];
      final container = containerFor(repo);
      final notifier = container.read(leaveProvider.notifier);
      await notifier.loadInitialData();
      final callsBefore = repo.myLeavesCalls;

      final hold = repo.hold = Completer<void>();
      final pull = notifier.refresh(strict: true); // started before the cancel
      var pullDone = false;
      unawaited(pull.then((_) => pullDone = true));
      await notifier.cancelLeaveRequest(1); // does not wait for the running refresh
      expect(pullDone, isFalse);

      repo.leaves = [_leave(1, status: 'Cancelled')];
      repo.hold = null;
      hold.complete();
      await pull;
      await pumpEventQueue(); // the follow-up refresh

      expect(repo.myLeavesCalls, callsBefore + 2);
      expect(container.read(leaveProvider).leaves.single.status, 'Cancelled');
      expect(container.read(leaveProvider).isLoading, isFalse);
    });

    test('create during a running refresh returns once saved, then one more fetch shows it', () async {
      final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)]);
      final container = containerFor(repo);
      final notifier = container.read(leaveProvider.notifier);
      await notifier.loadInitialData();
      final callsBefore = repo.myLeavesCalls;

      final hold = repo.hold = Completer<void>();
      repo.snapshotLeaves = true; // the running refresh answers with the list from before the create
      final pull = notifier.refresh(strict: true);
      await notifier.createLeaveRequest(
        leaveTypeId: 4,
        startDate: '2026-12-07',
        endDate: '2026-12-07',
        reason: 'Flu',
      );
      expect(repo.createCalls, 1);
      expect(container.read(leaveProvider).isSubmitting, isFalse);
      expect(repo.myLeavesCalls, callsBefore + 1); // no overlapping request

      repo.leaves = [_leave(1)];
      repo.hold = null;
      hold.complete();
      await pull;
      await pumpEventQueue();

      expect(repo.myLeavesCalls, callsBefore + 2);
      expect(container.read(leaveProvider).leaves, hasLength(1));
    });

    test('create and cancel during one running refresh share a single follow-up fetch', () async {
      final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)])..leaves = [_leave(1)];
      final container = containerFor(repo);
      final notifier = container.read(leaveProvider.notifier);
      await notifier.loadInitialData();
      final callsBefore = repo.myLeavesCalls;

      final hold = repo.hold = Completer<void>();
      final pull = notifier.refresh(strict: true);
      await notifier.createLeaveRequest(leaveTypeId: 4, startDate: '2026-12-08', endDate: '2026-12-08', reason: 'x');
      await notifier.cancelLeaveRequest(1);

      repo.leaves = [_leave(1, status: 'Cancelled'), _leave(2)];
      repo.hold = null;
      hold.complete();
      await pull;
      await pumpEventQueue();

      expect(repo.myLeavesCalls, callsBefore + 2);
      expect(container.read(leaveProvider).leaves, hasLength(2));
    });

    test('a refresh while the initial load is running joins it: one list request', () async {
      final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)]);
      final container = containerFor(repo);
      final notifier = container.read(leaveProvider.notifier);

      final hold = repo.hold = Completer<void>();
      final initial = notifier.loadInitialData();
      final pull = notifier.refresh(strict: true);
      expect(repo.myLeavesCalls, 1);
      expect(container.read(leaveProvider).isLoading, isTrue);

      repo.leaves = [_leave(1)];
      repo.hold = null;
      hold.complete();
      await initial;
      await pull;

      expect(repo.myLeavesCalls, 1);
      final state = container.read(leaveProvider);
      expect(state.leaves, hasLength(1));
      expect(state.isLoading, isFalse);
    });

    test('cancel while the initial load is running: the older initial response cannot win', () async {
      final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)])
        ..leaves = [_leave(1)]
        ..snapshotLeaves = true;
      final container = containerFor(repo);
      final notifier = container.read(leaveProvider.notifier);

      final hold = repo.hold = Completer<void>();
      final initial = notifier.loadInitialData(); // sent while the leave is still pending
      await notifier.cancelLeaveRequest(1);
      expect(repo.myLeavesCalls, 1); // queued after the initial load instead of overlapping it

      repo.leaves = [_leave(1, status: 'Cancelled')];
      repo.hold = null;
      hold.complete();
      await initial;
      await pumpEventQueue();

      expect(repo.myLeavesCalls, 2);
      expect(container.read(leaveProvider).leaves.single.status, 'Cancelled');
      expect(container.read(leaveProvider).isLoading, isFalse);
    });

    test('loadInitialData while a refresh is running joins it', () async {
      final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)]);
      final container = containerFor(repo);
      final notifier = container.read(leaveProvider.notifier);
      await notifier.loadInitialData();
      final callsBefore = repo.myLeavesCalls;

      final hold = repo.hold = Completer<void>();
      final pull = notifier.refresh(strict: true);
      final initial = notifier.loadInitialData();
      repo.hold = null;
      hold.complete();
      await Future.wait([pull, initial]);

      expect(repo.myLeavesCalls, callsBefore + 1);
      expect(container.read(leaveProvider).isLoading, isFalse);
    });

    test('the list error message survives the start of a refresh', () async {
      final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)])..failLeaves = true;
      final container = containerFor(repo);
      final notifier = container.read(leaveProvider.notifier);
      await notifier.loadInitialData();
      expect(container.read(leaveProvider).listError, contains('No connection'));

      repo.hold = Completer<void>();
      final retry = notifier.refresh(strict: true);
      final during = container.read(leaveProvider);
      expect(during.isLoading, isTrue);
      expect(during.error, isNull);
      expect(during.listError, contains('No connection'));

      repo.failLeaves = false;
      repo.hold!.complete();
      await retry;
      expect(container.read(leaveProvider).listError, isNull);
      expect(container.read(leaveProvider).listFailed, isFalse);
    });

    test('strict (pull-to-refresh) reports a balance failure but still applies the list', () async {
      final repo = _FakeLeaveRepository([_annual(entitled: 18, remaining: 12)]);
      final container = containerFor(repo);
      final notifier = container.read(leaveProvider.notifier);
      await notifier.loadInitialData();

      repo.leaves = [_leave(1)];
      repo.failEntitlements = true;
      await notifier.refresh(strict: true);

      final state = container.read(leaveProvider);
      expect(state.leaves, hasLength(1));
      expect(state.entitlements.single.remainingDays, 12);
      expect(state.error, contains('No connection'));
    });
  });

  group('LeaveEntitlement.fromJson', () {
    test('reads days sent as decimal strings (Laravel decimal:1 cast)', () {
      final e = LeaveEntitlement.fromJson({
        'id': 1,
        'employee_id': 7,
        'leave_type_id': 3,
        'year': 2026,
        'entitled_days': '18.0',
        'used_days': '5.5',
        'remaining_days': '12.5',
        'leave_type': {'name': 'Annual Leave', 'code': 'AL', 'color': '#3B82F6'},
      });
      expect(e.entitledDays, 18);
      expect(e.usedDays, 5.5);
      expect(e.remainingDays, 12.5);
      expect(e.leaveTypeName, 'Annual Leave');
    });

    test('still reads plain numbers; missing or junk values become 0', () {
      final e = LeaveEntitlement.fromJson({
        'id': 1,
        'employee_id': 7,
        'leave_type_id': 3,
        'entitled_days': 18,
        'used_days': null,
        'remaining_days': 'n/a',
      });
      expect(e.entitledDays, 18);
      expect(e.usedDays, 0);
      expect(e.remainingDays, 0);
    });
  });

  group('LeaveRepository.getLeaveEntitlements against a fake server', () {
    late Interceptor server;
    late List<RequestOptions> requests;
    late Object body;
    setUp(() {
      requests = [];
      // First in line, so nothing reaches the network or secure storage.
      server = InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          handler.resolve(Response(requestOptions: options, statusCode: 200, data: body));
        },
      );
      BaromApi().dio.interceptors.insert(0, server);
    });
    tearDown(() => BaromApi().dio.interceptors.remove(server));

    test('asks for the own balances of the current year and parses string days', () async {
      body = {
        'success': true,
        'data': [
          {
            'id': 1,
            'employee_id': 7,
            'leave_type_id': 3,
            'year': DateTime.now().year,
            'entitled_days': '18.0',
            'used_days': '5.5',
            'remaining_days': '12.5',
            'leave_type': {'name': 'Annual Leave', 'code': 'AL'},
          },
        ],
      };
      final result = await LeaveRepository().getLeaveEntitlements();

      expect(requests.single.path, '/leave-entitlements/my');
      expect(requests.single.queryParameters, {'year': DateTime.now().year});
      expect(result.single.remainingDays, 12.5);
      expect(result.single.leaveTypeName, 'Annual Leave');
    });

    test('stats with success != true: empty on first load, throws on refresh', () async {
      body = {'success': false, 'data': null};
      expect(await LeaveRepository().getLeaveStats(), isEmpty);
      await expectLater(LeaveRepository().getLeaveStats(throwOnError: true), throwsException);
    });

    test('an unparseable response: empty on first load, throws on refresh', () async {
      body = {'success': true, 'data': 'unexpected'};
      expect(await LeaveRepository().getLeaveEntitlements(), isEmpty);
      await expectLater(LeaveRepository().getLeaveEntitlements(throwOnError: true), throwsException);
    });
  });

  group('LeaveRepository on a failed request', () {
    late Interceptor offline;
    setUp(() {
      // First in line, so nothing reaches the network or secure storage.
      offline = InterceptorsWrapper(
        onRequest: (options, handler) => handler.reject(
          DioException(requestOptions: options, type: DioExceptionType.connectionError),
        ),
      );
      BaromApi().dio.interceptors.insert(0, offline);
    });
    tearDown(() => BaromApi().dio.interceptors.remove(offline));

    test('initial load: empty balances and stats, as before', () async {
      final repo = LeaveRepository();
      expect(await repo.getLeaveEntitlements(), isEmpty);
      expect(await repo.getLeaveStats(), isEmpty);
    });

    test('refresh: throws so the screen keeps what it shows', () async {
      final repo = LeaveRepository();
      await expectLater(repo.getLeaveEntitlements(throwOnError: true), throwsException);
      await expectLater(repo.getLeaveStats(throwOnError: true), throwsException);
    });
  });

  group('LeaveRepository.getLeaveEntitlements against a backend without /my', () {
    late Interceptor oldServer;
    late int status;
    setUp(() {
      // First in line, so nothing reaches the network or secure storage.
      oldServer = InterceptorsWrapper(
        onRequest: (options, handler) => handler.reject(
          DioException(
            requestOptions: options,
            type: DioExceptionType.badResponse,
            response: Response(
              requestOptions: options,
              statusCode: status,
              data: {'message': status == 404 ? 'No query results' : 'Server Error'},
            ),
          ),
        ),
      );
      BaromApi().dio.interceptors.insert(0, oldServer);
    });
    tearDown(() => BaromApi().dio.interceptors.remove(oldServer));

    test('a 404 is an empty list, even on refresh', () async {
      status = 404;
      final repo = LeaveRepository();
      expect(await repo.getLeaveEntitlements(), isEmpty);
      expect(await repo.getLeaveEntitlements(throwOnError: true), isEmpty);
    });

    test('a 403 (leaves module disabled) is an empty list, even on refresh', () async {
      status = 403;
      final repo = LeaveRepository();
      expect(await repo.getLeaveEntitlements(), isEmpty);
      expect(await repo.getLeaveEntitlements(throwOnError: true), isEmpty);
    });

    test('other server errors still throw on refresh', () async {
      status = 500;
      await expectLater(LeaveRepository().getLeaveEntitlements(throwOnError: true), throwsException);
    });
  });
}
