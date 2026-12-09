import 'package:barom_me_app/l10n/app_localizations.dart';
import 'package:barom_me_app/models/employee.dart';
import 'package:barom_me_app/services/api_constants.dart';
import 'package:barom_me_app/widgets/attendance/profile_header_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Employee.photoUrl', () {
    setUp(() => ApiConstants.setFlavor(ApiFlavor.stage));

    test('uses the full URL the server sends', () {
      final e = Employee.fromJson({
        'id': 1,
        'profile_image': 'images/employee-profiles/a.jpg',
        'profile_image_url': 'https://cdn.example.com/images/employee-profiles/a.jpg',
      });
      expect(e.photoUrl, 'https://cdn.example.com/images/employee-profiles/a.jpg');
    });

    test('older server: joins storage base and path with one slash', () {
      final e = Employee.fromJson({'id': 1, 'profile_image': 'images/employee-profiles/a.jpg'});
      expect(e.photoUrl, '${ApiConstants.storageBaseUrl}/images/employee-profiles/a.jpg');

      final slashed = Employee.fromJson({'id': 1, 'profile_image': '/images/a.jpg'});
      expect(slashed.photoUrl, '${ApiConstants.storageBaseUrl}/images/a.jpg');
    });

    test('absolute path is used as is; no photo is null', () {
      expect(Employee.fromJson({'id': 1, 'profile_image': 'https://x.test/a.jpg'}).photoUrl, 'https://x.test/a.jpg');
      expect(Employee.fromJson({'id': 1, 'profile_image': null}).photoUrl, isNull);
      expect(Employee.fromJson({'id': 1, 'profile_image': '  '}).photoUrl, isNull);
    });

    test('withPhoto swaps only the photo', () {
      final e = Employee.fromJson({'id': 7, 'name_en': 'Sok Dara', 'profile_image': 'old.jpg'});
      final updated = e.withPhoto(path: 'new.jpg', url: 'https://cdn.example.com/new.jpg');
      expect(updated.id, 7);
      expect(updated.displayName, 'Sok Dara');
      expect(updated.profileImage, 'new.jpg');
      expect(updated.photoUrl, 'https://cdn.example.com/new.jpg');
    });
  });

  group('ProfileHeaderCard photo button', () {
    const employee = Employee(id: 1, nameEn: 'Sok Dara');

    Widget host(Widget child) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        );

    testWidgets('no callback: photo is not tappable, no camera badge', (tester) async {
      await tester.pumpWidget(host(const ProfileHeaderCard(employee: employee)));
      expect(find.byKey(const Key('profile-photo-button')), findsNothing);
      expect(find.byIcon(Icons.photo_camera_outlined), findsNothing);
      expect(find.text('SD'), findsOneWidget);
    });

    testWidgets('tap on the photo calls onChangePhoto', (tester) async {
      var taps = 0;
      await tester.pumpWidget(host(ProfileHeaderCard(employee: employee, onChangePhoto: () => taps++)));
      expect(find.byIcon(Icons.photo_camera_outlined), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile-photo-button')));
      expect(taps, 1);
    });

    testWidgets('while uploading: spinner shows and taps are ignored', (tester) async {
      var taps = 0;
      await tester.pumpWidget(host(ProfileHeaderCard(
        employee: employee,
        onChangePhoto: () => taps++,
        photoUploading: true,
      )));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile-photo-button')));
      expect(taps, 0);
    });
  });
}
