import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:barom_me_app/l10n/app_localizations.dart';
import 'package:barom_me_app/models/payslip.dart';
import 'package:barom_me_app/providers/payslip_provider.dart';
import 'package:barom_me_app/providers/session_provider.dart';
import 'package:barom_me_app/repositories/payslip_repository.dart';
import 'package:barom_me_app/screens/payslips/my_payslips_screen.dart';
import 'package:barom_me_app/screens/payslips/payslip_detail_screen.dart';
import 'package:barom_me_app/services/barom_api.dart';
import 'package:barom_me_app/services/response_cache.dart';
import 'package:barom_me_app/utils/money_formatter.dart';
import 'package:barom_me_app/widgets/common/skeleton.dart';
import 'package:dio/dio.dart';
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

/// Answers every request with one status and JSON body.
class _StatusAdapter implements HttpClientAdapter {
  final int status;
  final Map<String, dynamic> body;
  _StatusAdapter(this.status, this.body);

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

/// Answers like the payslip API; requests for [heldPath] wait for [hold].
class _HeldAdapter implements HttpClientAdapter {
  final String heldPath;
  final Completer<void> hold = Completer<void>();
  final started = Completer<void>();
  _HeldAdapter(this.heldPath);

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (options.path.endsWith(heldPath)) {
      if (!started.isCompleted) started.complete();
      await hold.future;
    }
    if (options.path.endsWith('/pdf')) {
      return ResponseBody.fromBytes(utf8.encode('%PDF-1.4 salary'), 200, headers: {
        Headers.contentTypeHeader: ['application/pdf'],
      });
    }
    final body = options.path.endsWith('/my-payslips')
        ? {'data': [_json(1, net: '1121.08')]}
        : {'data': _json(5, lines: true)};
    return ResponseBody.fromString(jsonEncode(body), 200, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

/// Never touches the network: answers come from the test.
class _FakePayslipRepository extends PayslipRepository {
  List<Payslip> payslips = [];
  List<Payslip>? saved;
  bool fail = false;
  bool failDownload = false;

  /// Answer like a 404 (e.g. the payroll run was reopened).
  bool gone = false;
  Completer<void>? hold;

  /// Holds downloadPdf until completed.
  Completer<void>? holdDownload;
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
    if (gone) throw const PayslipNotFoundException();
    if (fail) throw Exception('Not found');
    return Payslip.fromJson(_json(id, lines: true));
  }

  @override
  Future<String> downloadPdf(Payslip payslip) async {
    final h = holdDownload;
    if (h != null) await h.future;
    if (gone) throw const PayslipNotFoundException();
    if (failDownload) throw Exception('Server error');
    downloaded.add(payslip.id);
    return '/tmp/${payslip.pdfFileName}';
  }
}

final _realTempDirectory = PayslipRepository.tempDirectory;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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
  group('404: payslip no longer available', () {
    testWidgets('detail shows a friendly message, not the server text', (tester) async {
      final repo = _FakePayslipRepository()..gone = true;
      await pumpDetail(tester, repo, summary: Payslip.fromJson(_json(5)));

      expect(find.byKey(const Key('payslip-detail-error')), findsOneWidget);
      expect(find.text('This payslip is no longer available.'), findsOneWidget);
      expect(find.textContaining('Payslip not found'), findsNothing);
    });

    testWidgets('a PDF download that 404s shows the error view and reloads the list', (tester) async {
      final repo = _FakePayslipRepository();
      await pumpDetail(tester, repo);
      expect(repo.listCalls, 0);
      repo.gone = true;

      await tester.tap(find.byKey(const Key('payslip-download-pdf')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(opened, isEmpty);
      expect(find.byKey(const Key('payslip-detail-error')), findsOneWidget);
      expect(find.text('This payslip is no longer available.'), findsOneWidget);
      // The stale payslip and its button are gone.
      expect(find.text('Basic salary (22)'), findsNothing);
      expect(find.byKey(const Key('payslip-download-pdf')), findsNothing);
      // The list is loaded again so it drops the payslip too.
      expect(repo.listCalls, 1);
    });

    group('repository', () {
      late HttpClientAdapter original;
      setUp(() => original = BaromApi().dio.httpClientAdapter);
      tearDown(() => BaromApi().dio.httpClientAdapter = original);

      const laravel404 = {'message': r'No query results for model [App\Modules\Payroll\Models\Payslip] 2'};

      test('getPayslip maps 404 to PayslipNotFoundException', () async {
        BaromApi().dio.httpClientAdapter = _StatusAdapter(404, laravel404);
        await expectLater(PayslipRepository().getPayslip(2), throwsA(isA<PayslipNotFoundException>()));
      });

      test('downloadPdf maps 404 to PayslipNotFoundException', () async {
        BaromApi().dio.httpClientAdapter = _StatusAdapter(404, laravel404);
        await expectLater(
          PayslipRepository().downloadPdf(Payslip.fromJson(_json(2))),
          throwsA(isA<PayslipNotFoundException>()),
        );
      });

      test('other errors keep the server message', () async {
        BaromApi().dio.httpClientAdapter = _StatusAdapter(500, {'message': 'Server exploded'});
        await expectLater(
          PayslipRepository().getPayslip(2),
          throwsA(predicate((e) => e is! PayslipNotFoundException && e.toString().contains('Server exploded'))),
        );
      });
    });
  });

  group('logout', () {
    testWidgets("drops the previous user's payslips", (tester) async {
      final repo = _FakePayslipRepository()..payslips = [Payslip.fromJson(_json(1, net: '1121.08'))];
      late WidgetRef widgetRef;
      final container = ProviderContainer(overrides: [
        payslipRepositoryProvider.overrideWithValue(repo),
        fileOpenerProvider.overrideWithValue((path) async {}),
      ]);
      addTearDown(container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: Consumer(builder: (context, ref, _) {
          widgetRef = ref;
          return const SizedBox();
        }),
      ));

      await container.read(payslipListProvider.notifier).refresh();
      expect(container.read(payslipListProvider).payslips.map((p) => p.netPay), [1121.08]);

      // Logout, then employee B's first refresh fails (offline / 403).
      setSession(widgetRef, false);
      expect(container.read(payslipListProvider).payslips, isEmpty);

      repo.fail = true;
      await container.read(payslipListProvider.notifier).refresh();
      final state = container.read(payslipListProvider);
      expect(state.payslips, isEmpty);
      expect(state.error, isNotNull);
    });
  });

  group('session change while a request runs', () {
    late HttpClientAdapter original;
    late Directory base;
    setUp(() async {
      original = BaromApi().dio.httpClientAdapter;
      base = await Directory.systemTemp.createTemp('payslip_session_');
      PayslipRepository.tempDirectory = () async => base;
      await ResponseCache.clear();
    });
    tearDown(() async {
      BaromApi().dio.httpClientAdapter = original;
      PayslipRepository.tempDirectory = _realTempDirectory;
      if (await base.exists()) await base.delete(recursive: true);
    });

    Future<WidgetRef> pumpRef(WidgetTester tester, ProviderContainer container) async {
      late WidgetRef widgetRef;
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: Consumer(builder: (context, ref, _) {
          widgetRef = ref;
          return const SizedBox();
        }),
      ));
      return widgetRef;
    }

    testWidgets('a download that finishes after logout opens nothing and leaves no file', (tester) async {
      final openedHere = <String>[];
      final container = ProviderContainer(overrides: [
        fileOpenerProvider.overrideWithValue((path) async => openedHere.add(path)),
      ]);
      addTearDown(container.dispose);
      final ref = await pumpRef(tester, container);
      container.listen(payslipDetailProvider(5), (_, _) {});

      // Real I/O: everything, the adapter's completers included, runs outside fake time.
      await tester.runAsync(() async {
        final adapter = _HeldAdapter('/pdf');
        BaromApi().dio.httpClientAdapter = adapter;
        final notifier = container.read(payslipDetailProvider(5).notifier);
        await notifier.load();
        expect(container.read(payslipDetailProvider(5)).payslip, isNotNull);

        final download = notifier.downloadPdf().catchError((_) {});
        await adapter.started.future;

        setSession(ref, false);
        await Future<void>.delayed(const Duration(milliseconds: 50)); // clearDownloads runs
        adapter.hold.complete();
        await download;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });

      expect(openedHere, isEmpty);
      final folder = Directory('${base.path}${Platform.pathSeparator}${PayslipRepository.downloadFolder}');
      final left = await tester.runAsync(() async => await folder.exists() ? folder.listSync() : <FileSystemEntity>[]);
      expect(left, isEmpty);
    });

    testWidgets('a list that arrives after logout is not saved for the next user', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final ref = await pumpRef(tester, container);

      await tester.runAsync(() async {
        final adapter = _HeldAdapter('/my-payslips');
        BaromApi().dio.httpClientAdapter = adapter;
        final load = PayslipRepository().getMyPayslips();
        await adapter.started.future;
        setSession(ref, false);
        adapter.hold.complete();
        await expectLater(load, throwsA(isA<PayslipSessionChangedException>()));
      });

      expect(ResponseCache.read(CacheKeys.myPayslips), isNull);
    });

    testWidgets('a list in the same session is saved', (tester) async {
      BaromApi().dio.httpClientAdapter = _HeldAdapter('/none');
      final payslips = await tester.runAsync(() => PayslipRepository().getMyPayslips());

      expect(payslips!.single.netPay, 1121.08);
      expect(ResponseCache.read(CacheKeys.myPayslips), isNotNull);
    });

    for (final loggedIn in [true, false]) {
      testWidgets('setSession($loggedIn) removes downloaded PDFs', (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final ref = await pumpRef(tester, container);
        final folder = Directory('${base.path}${Platform.pathSeparator}${PayslipRepository.downloadFolder}');

        await tester.runAsync(() async {
          await folder.create();
          await File('${folder.path}${Platform.pathSeparator}payslip-2026-11.pdf').writeAsBytes([1, 2, 3]);
          setSession(ref, loggedIn);
          for (var i = 0; i < 50 && await folder.exists(); i++) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });

        expect(await tester.runAsync(folder.exists), isFalse);
      });
    }

    testWidgets('the detail never opens a download that finishes after logout', (tester) async {
      final repo = _FakePayslipRepository()..holdDownload = Completer<void>();
      final openedHere = <String>[];
      final container = ProviderContainer(overrides: [
        payslipRepositoryProvider.overrideWithValue(repo),
        fileOpenerProvider.overrideWithValue((path) async => openedHere.add(path)),
      ]);
      addTearDown(container.dispose);
      final ref = await pumpRef(tester, container);
      container.listen(payslipDetailProvider(5), (_, _) {});

      final notifier = container.read(payslipDetailProvider(5).notifier);
      await notifier.load();
      final download = notifier.downloadPdf();

      setSession(ref, false);
      repo.holdDownload!.complete();
      await download;

      expect(repo.downloaded, [5]);
      expect(openedHere, isEmpty);
    });

    testWidgets('a live payslip detail holds no payslip after logout', (tester) async {
      final repo = _FakePayslipRepository();
      final container = ProviderContainer(overrides: [
        payslipRepositoryProvider.overrideWithValue(repo),
        fileOpenerProvider.overrideWithValue((path) async {}),
      ]);
      addTearDown(container.dispose);
      final ref = await pumpRef(tester, container);
      container.listen(payslipDetailProvider(5), (_, _) {});

      await container.read(payslipDetailProvider(5).notifier).load();
      expect(container.read(payslipDetailProvider(5)).payslip, isNotNull);

      setSession(ref, false);

      expect(container.read(payslipDetailProvider(5)).payslip, isNull);
    });
  });

  group('downloaded PDFs', () {
    test('clearDownloads deletes the payslips folder', () async {
      final base = await Directory.systemTemp.createTemp('payslip_test_');
      addTearDown(() async {
        if (await base.exists()) await base.delete(recursive: true);
      });
      final folder = Directory('${base.path}${Platform.pathSeparator}${PayslipRepository.downloadFolder}');
      await folder.create();
      await File('${folder.path}${Platform.pathSeparator}payslip-2026-11.pdf').writeAsBytes([1, 2, 3]);
      final other = await File('${base.path}${Platform.pathSeparator}keep.txt').writeAsString('x');

      await PayslipRepository.clearDownloads(tempDir: () async => base);

      expect(await folder.exists(), isFalse);
      expect(await other.exists(), isTrue);
    });

    test('clearDownloads never throws', () async {
      await PayslipRepository.clearDownloads(tempDir: () async => throw Exception('no path_provider'));
      await PayslipRepository.clearDownloads(); // real plugin missing in tests
    });
  });
}
