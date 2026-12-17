import 'package:barom_me_app/l10n/app_localizations.dart';
import 'package:barom_me_app/models/festival_theme.dart';
import 'package:barom_me_app/providers/festival_provider.dart';
import 'package:barom_me_app/widgets/festival/festival_looks.dart';
import 'package:barom_me_app/widgets/festival/festival_overlay.dart';
import 'package:barom_me_app/widgets/festival/festival_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _theme = FestivalTheme.fromJson({
  'id': 7,
  'theme': 'water_festival',
  'label': 'Water Festival',
  'label_km': 'ពិធីបុណ្យអុំទូក',
  'title': null,
  'message': 'Enjoy the boat races!',
  'starts_on': '2026-11-03',
  'ends_on': '2026-11-07',
  'updated_at': '2026-10-01T00:00:00.000000Z',
});

/// Starts with the given state instead of calling the API.
class _FakeFestival extends FestivalNotifier {
  _FakeFestival(this.initial);
  final FestivalState initial;

  @override
  FestivalState build() => initial;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<ProviderContainer> pump(WidgetTester tester, FestivalState initial, {Locale locale = const Locale('en')}) async {
    final container = ProviderContainer(overrides: [
      festivalProvider.overrideWith(() => _FakeFestival(initial)),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('km')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        // Same place as in app.dart: above the Navigator, so there is no Overlay.
        builder: (context, child) => Stack(children: [if (child != null) child, const FestivalOverlay()]),
        home: const Scaffold(body: SizedBox.expand()),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    return container;
  }

  testWidgets('shows the greeting card and the small icon', (tester) async {
    await pump(tester, FestivalState(theme: _theme, dismissed: FestivalDismissed.none));

    expect(find.text('Happy Water Festival!'), findsOneWidget);
    expect(find.text('Enjoy the boat races!'), findsOneWidget);
    expect(find.byKey(const Key('festival-icon')), findsOneWidget);
    expect(find.byKey(const Key('festival-effect')), findsOneWidget);
  });

  testWidgets('custom title wins and Khmer uses the Khmer name', (tester) async {
    final km = FestivalTheme.fromJson({
      'id': 1, 'theme': 'christmas', 'label': 'Christmas', 'label_km': 'បុណ្យណូអែល',
      'starts_on': '2026-12-20', 'ends_on': '2026-12-26',
    });
    await pump(tester, FestivalState(theme: km, dismissed: FestivalDismissed.none), locale: const Locale('km'));
    expect(find.text('រីករាយបុណ្យណូអែល!'), findsOneWidget);
  });

  testWidgets("uses the festival's own greeting from the server", (tester) async {
    final t = FestivalTheme.fromJson({
      'id': 2, 'theme': 'christmas', 'label': 'Christmas', 'label_km': 'បុណ្យណូអែល',
      'greeting': 'Merry Christmas!', 'greeting_km': 'រីករាយបុណ្យណូអែល!',
      'default_message': 'Wishing you joy.', 'default_message_km': 'សូមជូនពរ។',
      'starts_on': '2026-12-20', 'ends_on': '2026-12-26',
    });
    await pump(tester, FestivalState(theme: t, dismissed: FestivalDismissed.none));
    expect(find.text('Merry Christmas!'), findsOneWidget);
    expect(find.text('Wishing you joy.'), findsOneWidget);
    expect(t.messageFor('km'), 'សូមជូនពរ។');
    // The admin's own title still wins.
    final custom = FestivalTheme.fromJson({
      'id': 3, 'theme': 'christmas', 'title': ' Hi team ', 'greeting': 'Merry Christmas!',
      'starts_on': '2026-12-20', 'ends_on': '2026-12-26',
    });
    expect(custom.greetingFor('en'), 'Hi team');
  });

  testWidgets('every festival look paints without errors', (tester) async {
    for (final key in festivalLooks.keys) {
      final t = FestivalTheme.fromJson({'id': 1, 'theme': key, 'starts_on': '2026-12-20', 'ends_on': '2026-12-26'});
      await pump(tester, FestivalState(theme: t, dismissed: FestivalDismissed.card));
      // full, settling and calm phases; fireworks rise and burst
      for (final step in const [1, 2, 7, 4, 3]) {
        await tester.pump(Duration(seconds: step));
        expect(tester.takeException(), isNull, reason: '$key at +${step}s');
      }
      expect(find.byKey(const Key('festival-effect')), findsOneWidget, reason: key);
    }
  });

  testWidgets('the greeting tucks into the icon after 10 s, and that is remembered', (tester) async {
    final container = await pump(tester, FestivalState(theme: _theme, dismissed: FestivalDismissed.none));
    expect(find.text('Enjoy the boat races!'), findsOneWidget);

    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Enjoy the boat races!'), findsNothing);
    expect(find.byKey(const Key('festival-icon')), findsOneWidget);
    expect(container.read(festivalProvider).dismissed, FestivalDismissed.card);
  });

  test('effect settles to a calmer level after the first seconds', () {
    expect(FestivalPainter.intensity(0), 1);
    expect(FestivalPainter.intensity(10), inInclusiveRange(0.45, 1));
    expect(FestivalPainter.intensity(60), 0.45);
  });

  testWidgets('festiveTheme colours only the top bar and navigation', (tester) async {
    final base = ThemeData.light();
    final themed = festiveTheme(base, lookFor('christmas'));
    expect(themed.appBarTheme.backgroundColor, const Color(0xFF14532D));
    expect(themed.colorScheme, base.colorScheme);
  });

  testWidgets('✕ closes the card to the icon, and it is remembered', (tester) async {
    final container = await pump(tester, FestivalState(theme: _theme, dismissed: FestivalDismissed.none));

    await tester.tap(find.byKey(const Key('festival-card-close')));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Enjoy the boat races!'), findsNothing);
    expect(find.byKey(const Key('festival-icon')), findsOneWidget);
    expect(container.read(festivalProvider).dismissed, FestivalDismissed.card);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('festival_dismissed:${_theme.version}'), 'card');
    expect(find.byKey(const Key('festival-effect')), findsOneWidget); // style stays
  });

  testWidgets('tapping the icon turns the festival style off, and on again', (tester) async {
    final container = await pump(tester, FestivalState(theme: _theme, dismissed: FestivalDismissed.none));
    final prefs = await SharedPreferences.getInstance();

    await tester.tap(find.byKey(const Key('festival-icon')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(container.read(festivalProvider).visible, isFalse); // app.dart drops the colours
    expect(find.byKey(const Key('festival-effect')), findsNothing);
    expect(find.text('Enjoy the boat races!'), findsNothing);
    expect(find.byKey(const Key('festival-icon')), findsOneWidget); // stays, to turn it back on
    expect(prefs.getString('festival_dismissed:${_theme.version}'), 'all');

    await tester.tap(find.byKey(const Key('festival-icon')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(container.read(festivalProvider).visible, isTrue);
    expect(find.byKey(const Key('festival-effect')), findsOneWidget);
    expect(prefs.getString('festival_dismissed:${_theme.version}'), 'card');
  });

  testWidgets('the icon can be dragged; it settles at the nearest side and is remembered', (tester) async {
    await pump(tester, FestivalState(theme: _theme, dismissed: FestivalDismissed.card));
    final icon = find.byKey(const Key('festival-icon'));
    final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    final start = tester.getCenter(icon);
    expect(start.dx, greaterThan(width / 2)); // starts on the right

    await tester.drag(icon, const Offset(-500, -200));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500)); // the glide (the effect never "settles")

    final end = tester.getCenter(icon);
    expect(end.dx, lessThan(width / 2)); // glided to the left side
    expect(end.dx, closeTo(12 + FestivalIconButton.size / 2, 1));
    expect(end.dy, lessThan(start.dy));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(FestivalIconButton.prefsKey), startsWith('l,'));
    expect(find.byKey(const Key('festival-effect')), findsOneWidget); // a drag is not a tap

    // Comes back in the same place.
    await tester.pumpWidget(const SizedBox());
    await pump(tester, FestivalState(theme: _theme, dismissed: FestivalDismissed.card));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getCenter(icon).dx, closeTo(end.dx, 1));
    expect(tester.getCenter(icon).dy, closeTo(end.dy, 1));
  });

  testWidgets('nothing is drawn without a festival', (tester) async {
    await pump(tester, const FestivalState());
    expect(find.byKey(const Key('festival-icon')), findsNothing);
  });

  test('an edited greeting gets a new version, so it shows again', () {
    final edited = FestivalTheme.fromJson({
      'id': 7, 'theme': 'water_festival', 'starts_on': '2026-11-03', 'ends_on': '2026-11-07',
      'updated_at': '2026-10-02T00:00:00.000000Z',
    });
    expect(edited.version, isNot(_theme.version));
  });
}
