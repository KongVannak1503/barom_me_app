import 'package:barom_me_app/l10n/app_localizations.dart';
import 'package:barom_me_app/screens/update/app_update_overlay.dart';
import 'package:barom_me_app/services/app_update_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );

void main() {
  tearDown(() => AppUpdateService.status.value = null);

  test('reads the /app-version answer', () {
    final info = AppUpdateInfo.fromJson(const {
      'latest_version': '1.4.0',
      'latest_build': 8,
      'min_build': 5,
      'download_url': 'https://example.test/barom.apk',
      'message': '',
      'update_required': true,
      'update_available': true,
    });
    expect(info.required, isTrue);
    expect(info.latestBuild, 8);
    expect(info.downloadUrl, 'https://example.test/barom.apk');
  });

  test('a 426 from any API call turns on the update screen', () {
    AppUpdateService.onUpgradeRequired({
      'success': false,
      'error_code': 426,
      'message': 'APP_UPDATE_REQUIRED',
      'data': {'latest_version': '1.4.0', 'download_url': 'https://example.test/a.apk'},
    });
    expect(AppUpdateService.status.value?.required, isTrue);
    expect(AppUpdateService.status.value?.downloadUrl, 'https://example.test/a.apk');
  });

  test('a 426 without details still blocks the app', () {
    AppUpdateService.onUpgradeRequired('<html>');
    expect(AppUpdateService.status.value?.required, isTrue);
  });

  testWidgets('update screen offers the download', (tester) async {
    await tester.pumpWidget(_wrap(const UpdateRequiredScreen(
      info: AppUpdateInfo(required: true, available: true, latestVersion: '1.4.0', downloadUrl: 'https://example.test/a.apk'),
    )));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(find.byType(UpdateRequiredScreen)))!;
    expect(find.text(l10n.updateRequiredTitle), findsOneWidget);
    expect(find.text(l10n.updateNow), findsOneWidget);
  });

  testWidgets('without a link it tells the user to ask HR (Khmer)', (tester) async {
    await tester.pumpWidget(_wrap(
      const UpdateRequiredScreen(info: AppUpdateInfo(required: true, available: true)),
      locale: const Locale('km'),
    ));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(find.byType(UpdateRequiredScreen)))!;
    expect(find.text(l10n.updateAskHr), findsOneWidget);
    expect(find.text(l10n.updateNow), findsNothing);
  });
}
