import 'package:barom_me_app/models/employee.dart';
import 'package:barom_me_app/services/api_constants.dart';
import 'package:flutter_test/flutter_test.dart';

Employee _employee(Map<String, dynamic> extra) =>
    Employee.fromJson({'id': 1, 'name_en': 'Sok Dara', ...extra});

void main() {
  setUp(() => ApiConstants.setFlavor(ApiFlavor.stage));

  test('uses the full link the server sends', () {
    final e = _employee({
      'profile_image': 'images/user-profiles/u.jpg',
      'profile_image_url': 'https://files.example.com/images/user-profiles/u.jpg',
    });
    expect(e.photoUrl, 'https://files.example.com/images/user-profiles/u.jpg');
  });

  test('older servers: the path is joined to the storage base with a slash', () {
    final e = _employee({'profile_image': 'images/employee-profiles/a.jpg'});
    final base = ApiConstants.storageBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    expect(e.photoUrl, '$base/images/employee-profiles/a.jpg');
    expect(e.photoUrl, isNot(contains('storageimages')));
  });

  test('a stored full link is kept', () {
    final e = _employee({'profile_image': 'https://cdn.example.org/p.png'});
    expect(e.photoUrl, 'https://cdn.example.org/p.png');
  });

  test('no photo gives null, so initials are shown', () {
    expect(_employee({}).photoUrl, isNull);
    expect(_employee({'profile_image': '  ', 'profile_image_url': ''}).photoUrl, isNull);
  });
}
