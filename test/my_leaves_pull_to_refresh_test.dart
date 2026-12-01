import 'dart:async';

import 'package:barom_me_app/l10n/app_localizations.dart';
import 'package:barom_me_app/models/leave_entitlement.dart';
import 'package:barom_me_app/models/leave_request.dart';
import 'package:barom_me_app/models/leave_type.dart';
import 'package:barom_me_app/models/paginated_response.dart';
import 'package:barom_me_app/providers/leave_provider.dart';
import 'package:barom_me_app/repositories/leave_repository.dart';
import 'package:barom_me_app/screens/leaves/my_leaves_screen.dart';
import 'package:barom_me_app/services/barom_api.dart';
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

/// A repository that never touches the network: answers come from the test.
class _FakeLeaveRepository extends LeaveRepository {
  List<LeaveEntitlement> entitlements;
  bool fail = false;
  Completer<void>? hold;
  int entitlementCalls = 0;
  int myLeavesCalls = 0;

  _FakeLeaveRepository(this.entitlements);

  Future<void> _maybeFail() async {
    final h = hold;
    if (h != null) await h.future;
    if (fail) throw Exception('No connection');
  }

  @override
  Future<PaginatedResponse<LeaveRequest>> getMyLeaves({int page = 1, int perPage = 20}) async {
    myLeavesCalls++;
    await _maybeFail();
    return const PaginatedResponse(data: [], currentPage: 1, lastPage: 1, total: 0, perPage: 20);
  }

  @override
  Future<List<LeaveType>> getLeaveTypes() async => [];

  @override
  Future<Map<String, dynamic>> getLeaveStats({bool throwOnError = false}) async => {};

  @override
  Future<List<LeaveEntitlement>> getLeaveEntitlements({bool throwOnError = false}) async {
    entitlementCalls++;
    await _maybeFail();
    return entitlements;
  }

  @override
  peekScreen() => null;
}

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
}
