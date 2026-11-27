import 'package:barom_me_app/l10n/app_localizations.dart';
import 'package:barom_me_app/screens/settings/change_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The phone-side checks run before any network call.
void main() {
  Future<AppLocalizations> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChangePasswordScreen(),
    ));
    await tester.pumpAndSettle();
    return AppLocalizations.of(tester.element(find.byType(ChangePasswordScreen)))!;
  }

  Future<void> fill(WidgetTester tester, String current, String next, String confirm) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), current);
    await tester.enterText(fields.at(1), next);
    await tester.enterText(fields.at(2), confirm);
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
  }

  testWidgets('asks for all three fields', (tester) async {
    final l10n = await pumpScreen(tester);
    await fill(tester, 'old-pass-1', '', '');
    expect(find.text(l10n.fillAllPasswordFields), findsOneWidget);
  });

  testWidgets('rejects a short new password', (tester) async {
    final l10n = await pumpScreen(tester);
    await fill(tester, 'old-pass-1', 'short', 'short');
    expect(find.text(l10n.passwordTooShort), findsOneWidget);
  });

  testWidgets('rejects a confirmation that does not match', (tester) async {
    final l10n = await pumpScreen(tester);
    await fill(tester, 'old-pass-1', 'new-pass-22', 'new-pass-23');
    expect(find.text(l10n.passwordsDoNotMatch), findsOneWidget);
  });

  testWidgets('rejects reusing the current password', (tester) async {
    final l10n = await pumpScreen(tester);
    await fill(tester, 'same-pass-1', 'same-pass-1', 'same-pass-1');
    expect(find.text(l10n.passwordMustBeDifferent), findsOneWidget);
  });

  testWidgets('the Settings entry shows in Khmer too', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('km'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChangePasswordScreen(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('ប្ដូរពាក្យសម្ងាត់'), findsWidgets);
  });
}
