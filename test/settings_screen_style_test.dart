import 'package:barom_me_app/l10n/app_localizations.dart';
import 'package:barom_me_app/providers/app_lock_provider.dart';
import 'package:barom_me_app/providers/show_today_location_provider.dart';
import 'package:barom_me_app/screens/settings/settings_screen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAppLock extends AppLockNotifier {
  _FakeAppLock(this.initial);
  final AppLockState initial;

  @override
  Future<AppLockState> build() async => initial;

  @override
  Future<void> refreshBiometricAvailability() async {}
}

void main() {
  Future<void> pump(WidgetTester tester, TargetPlatform platform, {bool lockOn = false}) async {
    SharedPreferences.setMockInitialValues({});
    await ShowTodayLocationNotifier.init();
    tester.view.physicalSize = const Size(1170, 3200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appLockProvider.overrideWith(() => _FakeAppLock(AppLockState(
              enabled: lockOn,
              locked: false,
              biometricEnabled: false,
              biometricAvailable: true,
            ))),
      ],
      child: MaterialApp(
        theme: ThemeData(platform: platform),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SettingsScreen(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('iOS: grouped sections, uppercase headers, Cupertino switches, value on the right', (tester) async {
    await pump(tester, TargetPlatform.iOS);
    expect(find.text('ACCOUNT'), findsOneWidget);
    expect(find.text('SECURITY'), findsOneWidget);
    expect(find.text('PREFERENCES'), findsOneWidget);
    expect(find.byType(CupertinoSwitch), findsNWidgets(2)); // app lock, today's location
    expect(find.byType(Switch), findsNothing);
    expect(find.byIcon(Icons.arrow_forward_ios_rounded), findsWidgets);
    expect(find.text('English'), findsOneWidget); // language value
    expect(find.text('Sign Out'), findsOneWidget);
  });

  testWidgets('Android: Material section titles and switches, no chevrons', (tester) async {
    await pump(tester, TargetPlatform.android);
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Security'), findsOneWidget);
    expect(find.text('Preferences'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNWidgets(2));
    expect(find.byType(CupertinoSwitch), findsNothing);
    expect(find.byIcon(Icons.arrow_forward_ios_rounded), findsNothing);
    expect(find.text('English'), findsOneWidget);
  });

  testWidgets('app lock on: PIN and biometric rows appear', (tester) async {
    await pump(tester, TargetPlatform.iOS, lockOn: true);
    expect(find.text('Change PIN'), findsOneWidget);
    expect(find.byType(CupertinoSwitch), findsNWidgets(3));
  });

  testWidgets('iOS language picker is an action sheet with the current one checked', (tester) async {
    await pump(tester, TargetPlatform.iOS);
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActionSheet), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActionSheet), findsNothing);
  });

  testWidgets('Android theme picker is a radio dialog', (tester) async {
    await pump(tester, TargetPlatform.android);
    await tester.tap(find.text('Theme'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(RadioListTile<ThemeMode>), findsNWidgets(3));
  });
}
