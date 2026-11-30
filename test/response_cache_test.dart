import 'package:barom_me_app/repositories/attendance_repository.dart';
import 'package:barom_me_app/services/api_constants.dart';
import 'package:barom_me_app/services/response_cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _status = {
  'employee': {'id': 7, 'name_en': 'Dara Sok'},
  'attendance': {'id': 1, 'employee_id': 7, 'date': '2026-11-30', 'check_in_time': '08:01:00'},
  'available_shifts': [],
};

void main() {
  setUp(() async {
    ApiConstants.setFlavor(ApiFlavor.dev);
    SharedPreferences.setMockInitialValues({});
    await ResponseCache.init();
  });

  test('a saved answer is there after the app restarts', () async {
    ResponseCache.write(CacheKeys.attendanceStatus, _status);
    await Future<void>.delayed(Duration.zero); // let the file write finish

    await ResponseCache.init(); // a new app start reads it back from the file
    expect(ResponseCache.read(CacheKeys.attendanceStatus), _status);
    expect(ResponseCache.savedAt(CacheKeys.attendanceStatus), isNotNull);
  });

  test('clear forgets everything (login / logout)', () async {
    ResponseCache.write(CacheKeys.attendanceStatus, _status);
    ResponseCache.write(CacheKeys.myLeaves, {'data': []});
    await ResponseCache.clear();
    expect(ResponseCache.read(CacheKeys.attendanceStatus), isNull);

    await ResponseCache.init();
    expect(ResponseCache.read(CacheKeys.myLeaves), isNull);
  });

  test('dev, stage and production never see each other\'s data', () async {
    ResponseCache.write(CacheKeys.attendanceStatus, _status);
    await Future<void>.delayed(Duration.zero);

    ApiConstants.setFlavor(ApiFlavor.production);
    await ResponseCache.init();
    expect(ResponseCache.read(CacheKeys.attendanceStatus), isNull);
  });

  test('an unreadable saved entry is dropped, not a crash', () async {
    SharedPreferences.setMockInitialValues({'response_cache.dev.attendance.status': 'not json'});
    await ResponseCache.init();
    expect(ResponseCache.read(CacheKeys.attendanceStatus), isNull);
  });

  group('saved status', () {
    test('same day: profile and today\'s punches show at once', () {
      ResponseCache.write(CacheKeys.attendanceStatus, _status);
      final saved = AttendanceRepository().peekStatus();
      expect(saved?.employee.id, 7);
      expect(saved?.todayAttendance?.id, 1);
    });

    test('saved yesterday: only the profile; yesterday\'s punches are not today\'s', () {
      ResponseCache.write(CacheKeys.attendanceStatus, _status);
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final saved = AttendanceRepository().peekStatus(now: tomorrow);
      expect(saved?.employee.id, 7);
      expect(saved?.todayAttendance, isNull);
    });

    test('nothing saved, or an old shape: no saved status', () {
      expect(AttendanceRepository().peekStatus(), isNull);
      ResponseCache.write(CacheKeys.attendanceStatus, {'employee': {'id': 'not a number'}});
      expect(AttendanceRepository().peekStatus(), isNull);
    });
  });

  test('saved history first page reads back', () {
    ResponseCache.write(CacheKeys.attendanceHistory, {
      'data': [_status['attendance']],
      'current_page': 1,
      'last_page': 3,
      'total': 25,
    });
    final saved = AttendanceRepository().peekHistory();
    expect(saved?.data.single.id, 1);
    expect(saved?.hasMore, isTrue);
  });
}
