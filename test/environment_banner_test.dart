import 'package:barom_me_app/services/api_constants.dart';
import 'package:barom_me_app/widgets/common/environment_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, ApiFlavor flavor) => tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: EnvironmentBanner(flavor: flavor, child: const Text('app')),
        ),
      );

  testWidgets('dev builds show a DEV ribbon', (tester) async {
    await pump(tester, ApiFlavor.dev);
    expect(find.byWidgetPredicate((w) => w is Banner && w.message == 'DEV'), findsOneWidget);
  });

  testWidgets('stage builds show a STAGE ribbon', (tester) async {
    await pump(tester, ApiFlavor.stage);
    expect(find.byWidgetPredicate((w) => w is Banner && w.message == 'STAGE'), findsOneWidget);
  });

  testWidgets('production builds show no ribbon', (tester) async {
    await pump(tester, ApiFlavor.production);
    expect(find.byType(Banner), findsNothing);
    expect(find.text('app'), findsOneWidget);
  });
}
