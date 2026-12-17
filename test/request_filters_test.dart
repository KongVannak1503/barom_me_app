import 'dart:async';

import 'package:barom_me_app/l10n/app_localizations.dart';
import 'package:barom_me_app/models/leave_entitlement.dart';
import 'package:barom_me_app/models/leave_request.dart';
import 'package:barom_me_app/models/leave_type.dart';
import 'package:barom_me_app/models/outside_work_request.dart';
import 'package:barom_me_app/models/paginated_response.dart';
import 'package:barom_me_app/models/request_filter.dart';
import 'package:barom_me_app/providers/leave_provider.dart';
import 'package:barom_me_app/providers/outside_work_provider.dart';
import 'package:barom_me_app/repositories/leave_repository.dart';
import 'package:barom_me_app/repositories/outside_work_repository.dart';
import 'package:barom_me_app/screens/leaves/my_leaves_screen.dart';
import 'package:barom_me_app/screens/outside_work/my_outside_work_screen.dart';
import 'package:barom_me_app/widgets/common/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Server-side filtering, as the API does it: status, leave type, and dates
/// overlapping from..to.
bool _matches(RequestFilter f, {required String status, int? leaveTypeId, required String start, required String end}) {
  if (f.status != null && f.status != status) return false;
  if (f.leaveTypeId != null && f.leaveTypeId != leaveTypeId) return false;
  final q = f.toQuery();
  if (q['from'] != null && end.compareTo(q['from'] as String) < 0) return false;
  if (q['to'] != null && start.compareTo(q['to'] as String) > 0) return false;
  return true;
}

LeaveRequest _leave(int id, String status, int typeId, String typeName, String start, String end) =>
    LeaveRequest.fromJson({
      'id': id,
      'employee_id': 7,
      'leave_type_id': typeId,
      'start_date': start,
      'end_date': end,
      'reason': 'Reason $id',
      'status': status,
      'leave_type': {'id': typeId, 'name': typeName, 'code': typeName.substring(0, 2)},
    });

class _FakeLeaveRepository extends LeaveRepository {
  final List<LeaveRequest> all;
  final List<RequestFilter> filtersSent = [];
  Completer<void>? hold;

  _FakeLeaveRepository(this.all);

  @override
  Future<PaginatedResponse<LeaveRequest>> getMyLeaves({
    int page = 1,
    int perPage = 20,
    RequestFilter filter = const RequestFilter(),
  }) async {
    filtersSent.add(filter);
    final h = hold;
    if (h != null) await h.future;
    final data = all
        .where((l) => _matches(filter,
            status: l.status, leaveTypeId: l.leaveTypeId, start: l.startDate, end: l.endDate))
        .toList();
    return PaginatedResponse(data: data, currentPage: 1, lastPage: 1, total: data.length, perPage: 20);
  }

  @override
  Future<List<LeaveType>> getLeaveTypes() async => const [
        LeaveType(id: 3, code: 'AL', name: 'Annual Leave'),
        LeaveType(id: 4, code: 'SL', name: 'Sick Leave'),
      ];

  @override
  Future<Map<String, dynamic>> getLeaveStats({bool throwOnError = false}) async => {'total_pending': 1};

  @override
  Future<List<LeaveEntitlement>> getLeaveEntitlements({bool throwOnError = false}) async => const [
        LeaveEntitlement(
          id: 1,
          employeeId: 7,
          leaveTypeId: 3,
          year: 2026,
          entitledDays: 18,
          usedDays: 2,
          remainingDays: 16,
          leaveTypeName: 'Annual Leave',
        ),
      ];

  @override
  peekScreen() => null;
}

OutsideWorkRequest _ow(int id, String status, String start, String end) => OutsideWorkRequest(
      id: id,
      startDate: start,
      endDate: end,
      reason: 'Site visit $id',
      status: status,
      createdAt: '${start}T08:00:00Z',
    );

class _FakeOutsideWorkRepository extends OutsideWorkRepository {
  final List<OutsideWorkRequest> all;
  final List<RequestFilter> filtersSent = [];

  _FakeOutsideWorkRepository(this.all);

  /// The list saved from the last visit (null = first visit).
  PaginatedResponse<OutsideWorkRequest>? saved;

  /// While set, answers wait for it.
  Completer<void>? hold;

  @override
  Future<PaginatedResponse<OutsideWorkRequest>> getMyRequests({
    int page = 1,
    int perPage = 20,
    RequestFilter filter = const RequestFilter(),
  }) async {
    filtersSent.add(filter);
    final h = hold;
    if (h != null) await h.future;
    final data =
        all.where((r) => _matches(filter, status: r.status, start: r.startDate, end: r.endDate)).toList();
    return PaginatedResponse(data: data, currentPage: 1, lastPage: 1, total: data.length, perPage: 20);
  }

  @override
  PaginatedResponse<OutsideWorkRequest>? peekMyRequests() => saved;
}

Widget _app(List<Override> overrides, Widget home) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

/// Open a filter chip and pick an option from its bottom sheet.
Future<void> _pick(WidgetTester tester, String chipKey, String option) async {
  await tester.tap(find.byKey(Key(chipKey)));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, option));
  await tester.pumpAndSettle();
}

String _ymd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

void main() {
  group('RequestFilter', () {
    test('only set filters become query parameters', () {
      expect(const RequestFilter().toQuery(), isEmpty);
      expect(const RequestFilter().isActive, isFalse);
      final f = RequestFilter(status: 'Approved', leaveTypeId: 3, from: DateTime(2026, 12, 1), to: DateTime(2026, 12, 31));
      expect(f.isActive, isTrue);
      expect(f.toQuery(), {'status': 'Approved', 'leave_type_id': 3, 'from': '2026-12-01', 'to': '2026-12-31'});
    });

    test('monthOf gives the first and last day, also across a year end', () {
      expect(RequestFilter.monthOf(DateTime(2026, 2, 14)), (DateTime(2026, 2, 1), DateTime(2026, 2, 28)));
      expect(RequestFilter.monthOf(DateTime(2026, 12, 5)), (DateTime(2026, 12, 1), DateTime(2026, 12, 31)));
    });

    test('copyWith clears one filter and keeps the others', () {
      final f = RequestFilter(status: 'Pending', leaveTypeId: 4, from: DateTime(2026, 1, 1), to: DateTime(2026, 1, 31));
      final cleared = f.copyWith(clearDates: true);
      expect(cleared.status, 'Pending');
      expect(cleared.leaveTypeId, 4);
      expect(cleared.hasDate, isFalse);
    });
  });

  group('My Leaves filters', () {
    final now = DateTime.now();
    final (monthStart, _) = RequestFilter.monthOf(now);
    final thisMonth = _ymd(monthStart);
    final lastYear = '${now.year - 1}-03-10';

    List<LeaveRequest> sample() => [
          _leave(1, 'Pending', 3, 'Annual Leave', thisMonth, thisMonth),
          _leave(2, 'Approved', 4, 'Sick Leave', thisMonth, thisMonth),
          _leave(3, 'Rejected', 3, 'Annual Leave', lastYear, lastYear),
        ];

    Future<_FakeLeaveRepository> open(WidgetTester tester, [List<LeaveRequest>? leaves]) async {
      final repo = _FakeLeaveRepository(leaves ?? sample());
      // Tall enough for stats, balances, the filter bar and every card.
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app([leaveRepositoryProvider.overrideWithValue(repo)], const MyLeavesScreen()));
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('status filter is sent to the server and only matching requests show', (tester) async {
      final repo = await open(tester);
      expect(find.text('Reason 1'), findsOneWidget);
      expect(find.text('Reason 3'), findsOneWidget);

      await _pick(tester, 'filter-status', 'Rejected');

      expect(repo.filtersSent.last.status, 'Rejected');
      expect(find.text('Reason 3'), findsOneWidget);
      expect(find.text('Reason 1'), findsNothing);
      expect(find.text('Reason 2'), findsNothing);
      // The chip shows the active filter, and the balances are not filtered.
      expect(find.descendant(of: find.byKey(const Key('filter-status')), matching: find.text('Rejected')),
          findsOneWidget);
      expect(find.byKey(const Key('leave-balance-section')), findsOneWidget);
    });

    testWidgets('leave type and this-month filters combine', (tester) async {
      final repo = await open(tester);

      await _pick(tester, 'filter-leave-type', 'Annual Leave');
      expect(find.text('Reason 1'), findsOneWidget);
      expect(find.text('Reason 3'), findsOneWidget);
      expect(find.text('Reason 2'), findsNothing);

      await _pick(tester, 'filter-date', 'This month');
      final sent = repo.filtersSent.last;
      expect(sent.leaveTypeId, 3);
      expect(sent.from, monthStart);
      expect(find.text('Reason 1'), findsOneWidget);
      expect(find.text('Reason 3'), findsNothing);
    });

    testWidgets('no match: a filter-empty state with Clear filters, not "No leave requests yet"', (tester) async {
      final repo = await open(tester);

      await _pick(tester, 'filter-status', 'Cancelled');
      expect(find.byKey(const Key('filter-empty')), findsOneWidget);
      expect(find.text('No requests match these filters'), findsOneWidget);
      expect(find.text('No leave requests yet'), findsNothing);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Clear filters'));
      await tester.pumpAndSettle();
      expect(repo.filtersSent.last.isActive, isFalse);
      expect(find.text('Reason 1'), findsOneWidget);
      expect(find.text('Reason 3'), findsOneWidget);
      expect(find.byKey(const Key('filter-clear')), findsNothing);
    });

    testWidgets('the filter is kept when refreshing', (tester) async {
      final repo = await open(tester);
      await _pick(tester, 'filter-status', 'Approved');

      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();

      expect(repo.filtersSent.last.status, 'Approved');
      expect(find.text('Reason 2'), findsOneWidget);
      expect(find.text('Reason 1'), findsNothing);
    });

    testWidgets('Clear filters in the bar resets every filter', (tester) async {
      final repo = await open(tester);
      await _pick(tester, 'filter-status', 'Pending');
      await _pick(tester, 'filter-leave-type', 'Annual Leave');

      await tester.tap(find.byKey(const Key('filter-clear')));
      await tester.pumpAndSettle();

      expect(repo.filtersSent.last, const RequestFilter());
      expect(find.text('All statuses'), findsOneWidget);
      expect(find.text('All types'), findsOneWidget);
    });

    test('a list for an old filter that arrives late is not shown', () async {
      final repo = _FakeLeaveRepository(sample());
      final container = ProviderContainer(overrides: [leaveRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(container.dispose);
      final notifier = container.read(leaveProvider.notifier);
      await notifier.loadInitialData();

      // A refresh with no filter is slow; meanwhile the user picks "Rejected".
      repo.hold = Completer<void>();
      final slow = notifier.refresh(strict: true);
      final filtered = notifier.setFilter(const RequestFilter(status: 'Rejected'));
      expect(container.read(leaveProvider).leaves, isEmpty, reason: 'old list cleared on filter change');

      repo.hold!.complete();
      repo.hold = null;
      await slow;
      await filtered;

      final state = container.read(leaveProvider);
      expect(state.leaves.map((l) => l.id), [3]);
      expect(state.isLoading, isFalse);
      expect(repo.filtersSent.last.status, 'Rejected');
    });
  });

  group('Outside Work filters', () {
    final now = DateTime.now();
    final (monthStart, _) = RequestFilter.monthOf(now);
    final thisMonth = _ymd(monthStart);
    final lastYear = '${now.year - 1}-06-01';

    Future<_FakeOutsideWorkRepository> open(WidgetTester tester) async {
      final repo = _FakeOutsideWorkRepository([
        _ow(1, 'Approved', thisMonth, thisMonth),
        _ow(2, 'Cancelled', lastYear, lastYear),
      ]);
      await tester.pumpWidget(
          _app([outsideWorkRepositoryProvider.overrideWithValue(repo)], const MyOutsideWorkScreen()));
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('skeleton on the first visit only; later an empty list shows at once', (tester) async {
      // First visit: nothing saved, the answer is slow.
      final repo = _FakeOutsideWorkRepository([])..hold = Completer<void>();
      await tester.pumpWidget(
          _app([outsideWorkRepositoryProvider.overrideWithValue(repo)], const MyOutsideWorkScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SkeletonList), findsOneWidget);
      repo.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text('No outside work requests yet'), findsOneWidget);

      // Next app start: the empty list was saved; still slow to answer.
      final again = _FakeOutsideWorkRepository([])
        ..saved = PaginatedResponse(data: const [], currentPage: 1, lastPage: 1, total: 0, perPage: 20)
        ..hold = Completer<void>();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
          _app([outsideWorkRepositoryProvider.overrideWithValue(again)], const MyOutsideWorkScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SkeletonList), findsNothing);
      expect(find.byKey(const Key('outside-work-list-loading')), findsNothing);
      expect(find.text('No outside work requests yet'), findsOneWidget);
      again.hold!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('has status and date filters but no leave type filter', (tester) async {
      await open(tester);
      expect(find.byKey(const Key('filter-status')), findsOneWidget);
      expect(find.byKey(const Key('filter-date')), findsOneWidget);
      expect(find.byKey(const Key('filter-leave-type')), findsNothing);
    });

    testWidgets('status and date filters narrow the list; no match shows Clear filters', (tester) async {
      final repo = await open(tester);
      expect(find.text('Site visit 1'), findsOneWidget);
      expect(find.text('Site visit 2'), findsOneWidget);

      await _pick(tester, 'filter-status', 'Cancelled');
      expect(repo.filtersSent.last.status, 'Cancelled');
      expect(find.text('Site visit 2'), findsOneWidget);
      expect(find.text('Site visit 1'), findsNothing);

      await _pick(tester, 'filter-date', 'This month');
      expect(find.byKey(const Key('filter-empty')), findsOneWidget);
      expect(find.text('No outside work requests yet'), findsNothing);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('Site visit 1'), findsOneWidget);
      expect(find.text('Site visit 2'), findsOneWidget);
    });
  });
}
