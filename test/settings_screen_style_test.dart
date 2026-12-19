import 'package:barom_me_app/l10n/app_localizations.dart';
import 'dart:convert';

import 'package:barom_me_app/models/reminder_settings.dart';
import 'package:barom_me_app/providers/app_lock_provider.dart';
import 'package:barom_me_app/providers/reminder_provider.dart';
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
  Future<void> pump(
    WidgetTester tester,
    TargetPlatform platform, {
    bool lockOn = false,
    Map<String, Object> prefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    await ShowTodayLocationNotifier.init();
    await ReminderSettingsNotifier.init();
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
    expect(find.text('REMINDERS'), findsOneWidget);
    // app lock, today's location, before check-in, before check-out
    expect(find.byType(CupertinoSwitch), findsNWidgets(4));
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
    expect(find.byType(SwitchListTile), findsNWidgets(4));
    expect(find.byType(CupertinoSwitch), findsNothing);
    expect(find.byIcon(Icons.arrow_forward_ios_rounded), findsNothing);
    expect(find.text('English'), findsOneWidget);
  });

  testWidgets('app lock on: PIN and biometric rows appear', (tester) async {
    await pump(tester, TargetPlatform.iOS, lockOn: true);
    expect(find.text('Change PIN'), findsOneWidget);
    expect(find.byType(CupertinoSwitch), findsNWidgets(5));
  });

  testWidgets('reminders off: only the two switches, no extra rows', (tester) async {
    await pump(tester, TargetPlatform.android);
    expect(find.text('Check-in reminder'), findsOneWidget);
    expect(find.text('Check-out reminder'), findsOneWidget);
    expect(find.text('When'), findsNothing);
    expect(find.text('Sound'), findsNothing);
  });

  testWidgets('reminders on: when and sound show the saved choices', (tester) async {
    const saved = ReminderSettings(
      checkIn: true,
      checkInMinutes: 15,
      checkOut: true,
      checkOutMinutes: 0,
      sound: ReminderSound.vibrateOnly,
    );
    await pump(tester, TargetPlatform.android, prefs: {
      ReminderSettingsNotifier.prefsKey: jsonEncode(saved.toJson()),
    });
    expect(find.text('When'), findsNWidgets(2));
    expect(find.textContaining('15 min before'), findsOneWidget);
    expect(find.textContaining('At the time'), findsOneWidget);
    expect(find.textContaining('Vibrate only'), findsOneWidget);
  });

  testWidgets('choosing when saves it', (tester) async {
    await pump(tester, TargetPlatform.android, prefs: {
      ReminderSettingsNotifier.prefsKey: jsonEncode(const ReminderSettings(checkIn: true).toJson()),
    });
    await tester.tap(find.text('When'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 min before').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('30 min before'), findsOneWidget);
    final stored = (await SharedPreferences.getInstance()).getString(ReminderSettingsNotifier.prefsKey)!;
    expect(ReminderSettings.fromJson(jsonDecode(stored) as Map<String, dynamic>).checkInMinutes, 30);
  });

  testWidgets('an "after" choice shows and saves as minutes after', (tester) async {
    await pump(tester, TargetPlatform.android, prefs: {
      ReminderSettingsNotifier.prefsKey: jsonEncode(const ReminderSettings(checkOut: true).toJson()),
    });
    await tester.tap(find.text('When'));
    await tester.pumpAndSettle();
    expect(find.text('5 min before'), findsWidgets);
    expect(find.text('At the time'), findsWidgets);
    await tester.tap(find.text('15 min after').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('15 min after'), findsOneWidget);
    final stored = (await SharedPreferences.getInstance()).getString(ReminderSettingsNotifier.prefsKey)!;
    expect(ReminderSettings.fromJson(jsonDecode(stored) as Map<String, dynamic>).checkOutMinutes, -15);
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
