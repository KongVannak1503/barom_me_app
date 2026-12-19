import 'package:barom_me_app/models/attendance_record.dart';
import 'package:barom_me_app/models/reminder_settings.dart';
import 'package:barom_me_app/models/shift.dart';
import 'package:barom_me_app/providers/reminder_provider.dart';
import 'package:barom_me_app/repositories/attendance_repository.dart';
import 'package:barom_me_app/services/api_constants.dart';
import 'package:barom_me_app/services/response_cache.dart';
import 'package:barom_me_app/services/reminder_planner.dart';
import 'package:barom_me_app/utils/session_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Office shift: 08:00–12:00 and 13:00–17:00.
final office = Shift.fromJson({
  'id': 1,
  'morning_in': '08:00:00',
  'morning_out': '12:00:00',
  'afternoon_in': '13:00:00',
  'afternoon_out': '17:00:00',
});

/// Night shift that ends the next morning.
final nightShift = Shift.fromJson({'id': 2, 'night_in': '22:00', 'night_out': '06:00'});

AttendanceRecord record(Map<String, dynamic> extra) =>
    AttendanceRecord.fromJson({'id': 1, 'employee_id': 7, 'date': '2026-12-17', ...extra});

const both = ReminderSettings(checkIn: true, checkOut: true, checkInMinutes: 10, checkOutMinutes: 5);
final day = DateTime(2026, 12, 17);

List<PlannedReminder> plan({
  required DateTime now,
  Shift? shift,
  AttendanceRecord? today,
  ReminderSettings settings = both,
}) =>
    ReminderPlanner.plan(
      days: [ReminderDay(date: day, shift: shift ?? office, record: today)],
      settings: settings,
      now: now,
    );

String hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

void main() {
  test('early morning: every check-in and check-out of the day, minutes before', () {
    final r = plan(now: DateTime(2026, 12, 17, 6));
    expect(r.map((e) => hm(e.at)), ['07:50', '11:55', '12:50', '16:55']);
    expect(r.map((e) => e.isOut), [false, true, false, true]);
    expect(r.first.punchAt, DateTime(2026, 12, 17, 8));
    expect(r.first.minutesBefore, 10);
  });

  test('times already past are not set', () {
    final r = plan(now: DateTime(2026, 12, 17, 12, 30));
    expect(r.map((e) => hm(e.at)), ['12:50', '16:55']);
  });

  test('punches already made are not reminded again', () {
    final today = record({'check_in_time': '07:58:00', 'morning_out': '12:01:00'});
    final r = plan(now: DateTime(2026, 12, 17, 7, 59), today: today);
    expect(r.map((e) => '${e.session.name}-${e.isOut ? 'out' : 'in'}'), ['afternoon-in', 'afternoon-out']);
  });

  test('only the reminders that are switched on', () {
    final onlyIn = plan(now: DateTime(2026, 12, 17, 6), settings: const ReminderSettings(checkIn: true));
    expect(onlyIn.every((e) => !e.isOut), isTrue);
    expect(onlyIn, hasLength(2));

    final off = plan(now: DateTime(2026, 12, 17, 6), settings: const ReminderSettings());
    expect(off, isEmpty);
  });

  test('check-out "at the time" (0 minutes)', () {
    final r = plan(
      now: DateTime(2026, 12, 17, 6),
      settings: const ReminderSettings(checkOut: true, checkOutMinutes: 0),
    );
    expect(r.map((e) => hm(e.at)), ['12:00', '17:00']);
    expect(r.first.minutesBefore, 0);
  });

  group('after the shift time ("did you forget?")', () {
    const after = ReminderSettings(checkIn: true, checkInMinutes: -10, checkOut: true, checkOutMinutes: -15);

    test('set minutes after each check-in and check-out', () {
      final r = plan(now: DateTime(2026, 12, 17, 6), settings: after);
      expect(r.map((e) => hm(e.at)), ['08:10', '12:15', '13:10', '17:15']);
      expect(r.first.punchAt, DateTime(2026, 12, 17, 8));
      expect(r.first.minutesBefore, -10);
    });

    test('still set when the shift time has passed but the reminder has not', () {
      final r = plan(now: DateTime(2026, 12, 17, 8, 5), settings: after);
      expect(r.map((e) => hm(e.at)), ['08:10', '12:15', '13:10', '17:15']);
    });

    test('a punch already made cancels its "forgot" reminder', () {
      final today = record({'check_in_time': '08:03:00'});
      final r = plan(now: DateTime(2026, 12, 17, 8, 4), today: today, settings: after);
      expect(r.map((e) => '${e.session.name}-${e.isOut ? 'out' : 'in'}'), ['morning-out', 'afternoon-in', 'afternoon-out']);
    });

    test('a night shift: "forgot to check out" lands the next morning', () {
      final r = plan(now: DateTime(2026, 12, 17, 20), shift: nightShift, settings: after);
      expect(r.map((e) => e.at), [DateTime(2026, 12, 17, 22, 10), DateTime(2026, 12, 18, 6, 15)]);
    });
  });

  test('a night shift ends the next morning', () {
    final r = plan(now: DateTime(2026, 12, 17, 20), shift: nightShift);
    expect(r.map((e) => e.at), [DateTime(2026, 12, 17, 21, 50), DateTime(2026, 12, 18, 5, 55)]);
  });

  test('on leave that day: no reminders', () {
    final r = plan(now: DateTime(2026, 12, 17, 6), today: record({'is_al': true}));
    expect(r, isEmpty);
  });

  test('no shift known: no reminders, no crash on unreadable times', () {
    expect(
      ReminderPlanner.plan(days: [ReminderDay(date: day)], settings: both, now: DateTime(2026, 12, 17, 6)),
      isEmpty,
    );
    final broken = Shift.fromJson({'id': 3, 'morning_in': 'soon', 'morning_out': '25:00'});
    expect(plan(now: DateTime(2026, 12, 17, 6), shift: broken), isEmpty);
  });

  test('today and tomorrow: tomorrow repeats the roster shift, ids never clash', () {
    final now = DateTime(2026, 12, 17, 18); // today's shift is over
    final days = reminderDays(now: now, todayShift: office, todayRecord: null, rosterShift: office);
    final r = ReminderPlanner.plan(days: days, settings: both, now: now);
    expect(r.map((e) => e.at.day).toSet(), {18});
    expect(r.first.at, DateTime(2026, 12, 18, 7, 50));

    final all = ReminderPlanner.plan(days: days, settings: both, now: DateTime(2026, 12, 17, 6));
    expect(all, hasLength(8));
    expect(all.map((e) => e.id).toSet(), hasLength(8));
  });

  test('the last day of a month rolls over to the 1st', () {
    final days = reminderDays(now: DateTime(2026, 12, 31, 20), todayShift: office, todayRecord: null, rosterShift: office);
    expect(days.last.date, DateTime(2027, 1, 1));
  });

  group('settings', () {
    test('saved and read back', () {
      const s = ReminderSettings(
        checkIn: true,
        checkInMinutes: 15,
        checkOut: true,
        checkOutMinutes: 0,
        sound: ReminderSound.vibrateOnly,
      );
      expect(ReminderSettings.fromJson(s.toJson()), s);
    });

    test('"after" choices are saved and read back', () {
      const s = ReminderSettings(checkIn: true, checkInMinutes: -30, checkOut: true, checkOutMinutes: -5);
      expect(ReminderSettings.fromJson(s.toJson()), s);
      final zero = ReminderSettings.fromJson(const {'check_in': true, 'check_in_minutes': 0});
      expect(zero.checkInMinutes, 0);
    });

    test('a value that is not a choice falls back (e.g. -7)', () {
      final s = ReminderSettings.fromJson(const {'check_in_minutes': -7, 'check_out_minutes': 30});
      expect(s.checkInMinutes, const ReminderSettings().checkInMinutes);
      expect(s.checkOutMinutes, const ReminderSettings().checkOutMinutes);
    });

    test('unknown or broken values fall back to safe defaults', () {
      final s = ReminderSettings.fromJson(const {'check_in': 'yes', 'check_in_minutes': 7, 'sound': 'loud'});
      expect(s, const ReminderSettings());
      expect(s.anyOn, isFalse);
    });
  });

  group('weekend (same rule as the server)', () {
    final saturday = DateTime(2026, 12, 19);
    final sunday = DateTime(2026, 12, 20);
    final withSaturday = Shift.fromJson({
      'id': 4,
      'morning_in': '08:00',
      'morning_out': '12:00',
      'afternoon_in': '13:00',
      'afternoon_out': '17:00',
      'night_in': '22:00',
      'night_out': '23:00',
      'sat_morning_in': '09:00',
      'sat_morning_out': '11:30',
    });

    List<PlannedReminder> on(DateTime date, Shift shift) => ReminderPlanner.plan(
          days: [ReminderDay(date: date, shift: shift)],
          settings: both,
          now: DateTime(2026, 12, 17),
        );

    test('Saturday uses the Saturday times, nothing else', () {
      final r = on(saturday, withSaturday);
      expect(r.map((e) => hm(e.at)), ['08:50', '11:25']);
      expect(r.every((e) => e.session == AttendanceSession.morning), isTrue);
    });

    test('no Sunday times: Sunday is a day off', () {
      expect(on(sunday, withSaturday), isEmpty);
    });

    test('a weekday shift without weekend times reminds nothing on the weekend', () {
      expect(on(saturday, office), isEmpty);
    });
  });

  group('server schedule (my-attendance/schedule)', () {
    // The answer exactly as the backend sends it (MyScheduleTest).
    const answer = {
      'timezone': 'Asia/Phnom_Penh',
      'days': [
        {
          'date': '2026-12-17',
          'working': true,
          'reason': null,
          'shift_id': 1,
          'sessions': [
            {'session': 'morning', 'in': '08:00', 'out': '12:00'},
            {'session': 'afternoon', 'in': '13:00', 'out': '17:00'},
          ],
        },
        {'date': '2026-12-18', 'working': false, 'reason': 'leave', 'shift_id': 1, 'sessions': []},
        {
          'date': '2026-12-19',
          'working': true,
          'reason': null,
          'shift_id': 1,
          'sessions': [
            {'session': 'morning', 'in': '09:00', 'out': '11:30'},
            {'session': 'lunch', 'in': '11:30', 'out': '12:00'}, // unknown: skipped
          ],
        },
      ],
    };

    test('a week from the server: its times, nothing on days off', () {
      final week = AttendanceRepository.parseSchedule(answer);
      final r = ReminderPlanner.plan(days: week, settings: both, now: DateTime(2026, 12, 17, 6));
      expect(r.map((e) => '${e.at.day} ${hm(e.at)}'), [
        '17 07:50', '17 11:55', '17 12:50', '17 16:55', // Thursday
        '19 08:50', '19 11:25', // Saturday morning only; Friday is leave
      ]);
    });

    test('today\'s punches are applied to today only', () {
      final week = AttendanceRepository.parseSchedule(answer);
      final today = record({'check_in_time': '07:55:00'});
      final r = ReminderPlanner.plan(
        days: withTodaysPunches(week, now: DateTime(2026, 12, 17, 7, 56), record: today),
        settings: const ReminderSettings(checkIn: true),
        now: DateTime(2026, 12, 17, 7, 56),
      );
      expect(r.map((e) => '${e.at.day} ${hm(e.at)}'), ['17 12:50', '19 08:50']);
    });

    test('another shape is refused (the caller falls back), not misread', () {
      expect(() => AttendanceRepository.parseSchedule({'data': []}), throwsA(anything));
      expect(() => AttendanceRepository.parseSchedule(null), throwsA(anything));
    });

    test('saved for an offline start; days already past are dropped', () async {
      ApiConstants.setFlavor(ApiFlavor.dev);
      SharedPreferences.setMockInitialValues({});
      await ResponseCache.init();
      expect(AttendanceRepository().peekSchedule(now: DateTime(2026, 12, 17)), isNull);

      ResponseCache.write(CacheKeys.mySchedule, answer);
      final fromFriday = AttendanceRepository().peekSchedule(now: DateTime(2026, 12, 18, 9));
      expect(fromFriday!.map((d) => d.date.day), [18, 19]);
      expect(AttendanceRepository().peekSchedule(now: DateTime(2026, 12, 20)), isNull);
    });
  });

  test('the session order matches the punch list', () {
    expect(office.activeSessions, const [AttendanceSession.morning, AttendanceSession.afternoon]);
  });
}
