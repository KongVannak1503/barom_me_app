import 'dart:async';

import 'package:barom_me_app/l10n/app_localizations.dart';
import 'package:barom_me_app/models/payslip.dart';
import 'package:barom_me_app/providers/payslip_provider.dart';
import 'package:barom_me_app/repositories/payslip_repository.dart';
import 'package:barom_me_app/screens/payslips/my_payslips_screen.dart';
import 'package:barom_me_app/screens/payslips/payslip_detail_screen.dart';
import 'package:barom_me_app/utils/money_formatter.dart';
import 'package:barom_me_app/widgets/common/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shaped like the API answer: decimals as strings, the run nested.
Map<String, dynamic> _json(int id, {int month = 11, String status = 'paid', String net = '488.05', bool lines = false}) => {
      'id': id,
      'payroll_run_id': 3,
      'employee_id': 7,
      'currency': 'USD',
      'pay_type': 'monthly',
      'base_amount': '500.00',
      'inputs': {'days_worked': 22, 'unpaid_days': 0, 'exchange_rate': 4100},
      'gross': '500.00',
      'taxable_salary': '488.05',
      'salary_tax': '0.00',
      'nssf_employee': '11.95',
      'nssf_employer': '13.00',
      'other_deductions': '0.00',
      'net_pay': net,
      'run': {
        'id': 3,
        'year': 2026,
        'month': month,
        'status': status,
        'period_start': '2026-${month.toString().padLeft(2, '0')}-01',
        'period_end': '2026-${month.toString().padLeft(2, '0')}-30',
      },
      if (lines)
        'lines': [
          {'section': 'earning', 'code': 'BASE', 'label': 'Basic salary', 'quantity': '22.00', 'rate': null, 'amount': '500.00', 'sort': 1},
          {'section': 'nssf_employee', 'code': 'NSSF_EE', 'label': 'NSSF pension', 'quantity': null, 'rate': '0.0200', 'amount': '11.95', 'sort': 2},
          {'section': 'nssf_employer', 'code': 'NSSF_ER', 'label': 'Employer NSSF', 'quantity': null, 'rate': null, 'amount': '13.00', 'sort': 3},
        ],
    };

/// Never touches the network: answers come from the test.
class _FakePayslipRepository extends PayslipRepository {
  List<Payslip> payslips = [];
  List<Payslip>? saved;
  bool fail = false;
  bool failDownload = false;
  Completer<void>? hold;
  int listCalls = 0;
  int detailCalls = 0;
  final downloaded = <int>[];

  Future<void> _wait() async {
    final h = hold;
    if (h != null) await h.future;
  }

  @override
  Future<List<Payslip>> getMyPayslips() async {
    listCalls++;
    final sent = payslips;
    await _wait();
    if (fail) throw Exception('No connection');
    return sent;
  }

  @override
  List<Payslip>? peekMyPayslips() => saved;

  @override
  Future<Payslip> getPayslip(int id) async {
    detailCalls++;
    await _wait();
    if (fail) throw Exception('Not found');
    return Payslip.fromJson(_json(id, lines: true));
  }

  @override
  Future<String> downloadPdf(Payslip payslip) async {
    if (failDownload) throw Exception('Server error');
    downloaded.add(payslip.id);
    return '/tmp/${payslip.pdfFileName}';
  }
}

void main() {
  final opened = <String>[];

  Widget app(_FakePayslipRepository repo, Widget home) => ProviderScope(
        overrides: [
          payslipRepositoryProvider.overrideWithValue(repo),
          fileOpenerProvider.overrideWithValue((path) async => opened.add(path)),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      );

  Future<void> pumpList(WidgetTester tester, _FakePayslipRepository repo) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(repo, const MyPayslipsScreen()));
    await tester.pump(); // post-frame: refresh()
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> pumpDetail(WidgetTester tester, _FakePayslipRepository repo, {Payslip? summary}) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(repo, PayslipDetailScreen(payslipId: 5, summary: summary)));
    await tester.pump(); // post-frame: load()
    await tester.pump(const Duration(milliseconds: 100));
  }

  setUp(opened.clear);

  group('Payslip model', () {
    test('parses decimal strings, the run and the lines', () {
      final p = Payslip.fromJson(_json(5, lines: true));
      expect(p.netPay, 488.05);
      expect(p.gross, 500);
      expect(p.year, 2026);
      expect(p.month, 11);
      expect(p.isPaid, isTrue);
      expect(p.earnings.map((l) => l.label), ['Basic salary']);
      expect(p.earnings.single.quantity, 22);
      // The employer's NSSF share is not taken from the pay.
      expect(p.deductions.map((l) => l.label), ['NSSF pension']);
      expect(p.totalDeductions, closeTo(11.95, 0.001));
      expect(p.pdfFileName, 'payslip-2026-11.pdf');
    });

    test('formatMoney uses the currency code and thousands separators', () {
      expect(formatMoney(1234.5, 'USD'), 'USD 1,234.50');
      expect(formatMoney(2000000, 'khr'), 'KHR 2,000,000.00');
    });
  });

  group('My Payslips list', () {
    testWidgets('shows a skeleton while the first load runs', (tester) async {
      final repo = _FakePayslipRepository()
        ..payslips = [Payslip.fromJson(_json(1))]
        ..hold = Completer<void>();
      await pumpList(tester, repo);

      expect(find.byType(SkeletonList), findsOneWidget);
      expect(find.byKey(const Key('payslips-loading')), findsOneWidget);
      expect(find.text('November 2026'), findsNothing);

      repo.hold!.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(SkeletonList), findsNothing);
      expect(find.text('November 2026'), findsOneWidget);
    });

    testWidgets('one card per pay period with net pay and status', (tester) async {
      final repo = _FakePayslipRepository()
        ..payslips = [
          Payslip.fromJson(_json(2, month: 11, status: 'approved', net: '1234.50')),
          Payslip.fromJson(_json(1, month: 10, status: 'paid')),
        ];
      await pumpList(tester, repo);

      expect(find.byKey(const Key('payslip-card-2')), findsOneWidget);
      expect(find.byKey(const Key('payslip-card-1')), findsOneWidget);
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.text('USD 1,234.50'), findsOneWidget);
      expect(find.text('USD 488.05'), findsOneWidget);
      expect(find.text('Approved'), findsOneWidget);
      expect(find.text('Paid'), findsOneWidget);
      expect(find.text('Net pay'), findsNWidgets(2));
    });

    testWidgets('empty state when there are no payslips', (tester) async {
      await pumpList(tester, _FakePayslipRepository());

      expect(find.byKey(const Key('payslips-empty')), findsOneWidget);
      expect(find.text('No payslips yet'), findsOneWidget);
    });

    testWidgets('inline error with Retry; Retry loads the list', (tester) async {
      final repo = _FakePayslipRepository()..fail = true;
      await pumpList(tester, repo);

      expect(find.byKey(const Key('payslips-error')), findsOneWidget);
      expect(find.text('No connection'), findsOneWidget);
      expect(repo.listCalls, 1);

      repo
        ..fail = false
        ..payslips = [Payslip.fromJson(_json(1))];
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(repo.listCalls, 2);
      expect(find.byKey(const Key('payslips-error')), findsNothing);
      expect(find.text('USD 488.05'), findsOneWidget);
    });

    testWidgets('pull-to-refresh loads the list again', (tester) async {
      final repo = _FakePayslipRepository()..payslips = [Payslip.fromJson(_json(1))];
      await pumpList(tester, repo);
      expect(repo.listCalls, 1);

      repo.payslips = [Payslip.fromJson(_json(2, month: 12)), Payslip.fromJson(_json(1))];
      await tester.fling(find.byType(ListView).first, const Offset(0, 900), 1000);
      await tester.pumpAndSettle();

      expect(repo.listCalls, 2);
      expect(find.text('December 2026'), findsOneWidget);
    });

    testWidgets('opens with the saved list before the live one arrives', (tester) async {
      final repo = _FakePayslipRepository()
        ..saved = [Payslip.fromJson(_json(1))]
        ..hold = Completer<void>();
      await pumpList(tester, repo);

      expect(find.byType(SkeletonList), findsNothing);
      expect(find.text('USD 488.05'), findsOneWidget);

      repo.hold!.complete();
      await tester.pump();
    });
  });

  test('a slow older answer never replaces a newer list', () async {
    final repo = _FakePayslipRepository();
    final container = ProviderContainer(overrides: [payslipRepositoryProvider.overrideWithValue(repo)]);
    addTearDown(container.dispose);
    final notifier = container.read(payslipListProvider.notifier);

    final slow = Completer<void>();
    repo
      ..payslips = [Payslip.fromJson(_json(1, month: 1))]
      ..hold = slow;
    final first = notifier.refresh();

    repo
      ..payslips = [Payslip.fromJson(_json(2, month: 2))]
      ..hold = null;
    await notifier.refresh();
    expect(container.read(payslipListProvider).payslips.single.id, 2);

    slow.complete();
    await first;
    expect(container.read(payslipListProvider).payslips.single.id, 2);
    expect(container.read(payslipListProvider).isLoading, isFalse);
  });

  group('Payslip detail', () {
    testWidgets('shows earnings, deductions and net pay', (tester) async {
      await pumpDetail(tester, _FakePayslipRepository());

      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Earnings'), findsOneWidget);
      expect(find.text('Basic salary (22)'), findsOneWidget);
      expect(find.text('Gross pay'), findsOneWidget);
      expect(find.text('USD 500.00'), findsNWidgets(2)); // line + gross
      expect(find.text('Deductions'), findsOneWidget);
      expect(find.text('NSSF pension'), findsOneWidget);
      expect(find.text('Employer NSSF'), findsNothing);
      expect(find.text('Total deductions'), findsOneWidget);
      expect(find.text('USD 11.95'), findsNWidgets(2)); // line + total
      expect(find.text('Net pay'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('payslip-net-pay'))).data,
        'USD 488.05',
      );
      expect(find.text('Days worked: 22 · Unpaid days: 0'), findsOneWidget);
    });

    testWidgets('Download PDF downloads with the repository and opens the file', (tester) async {
      final repo = _FakePayslipRepository();
      await pumpDetail(tester, repo);

      await tester.tap(find.byKey(const Key('payslip-download-pdf')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(repo.downloaded, [5]);
      expect(opened, ['/tmp/payslip-2026-11.pdf']);
    });

    testWidgets('a failed download shows a snackbar', (tester) async {
      final repo = _FakePayslipRepository()..failDownload = true;
      await pumpDetail(tester, repo);

      await tester.tap(find.byKey(const Key('payslip-download-pdf')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(opened, isEmpty);
      expect(find.text('Could not open the PDF: Server error'), findsOneWidget);
    });

    testWidgets('error with Retry; header from the list stays visible', (tester) async {
      final repo = _FakePayslipRepository()..fail = true;
      await pumpDetail(tester, repo, summary: Payslip.fromJson(_json(5)));

      expect(find.byKey(const Key('payslip-detail-error')), findsOneWidget);
      expect(find.text('Not found'), findsOneWidget);
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.byKey(const Key('payslip-download-pdf')), findsNothing);

      repo.fail = false;
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(repo.detailCalls, 2);
      expect(find.text('Basic salary (22)'), findsOneWidget);
      expect(find.byKey(const Key('payslip-download-pdf')), findsOneWidget);
    });
  });
}
