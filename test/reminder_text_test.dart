import 'package:barom_me_app/l10n/app_localizations_en.dart';
import 'package:barom_me_app/l10n/app_localizations_km.dart';
import 'package:barom_me_app/models/reminder_settings.dart';
import 'package:barom_me_app/services/reminder_planner.dart';
import 'package:barom_me_app/services/reminder_service.dart';
import 'package:barom_me_app/utils/session_helper.dart';
import 'package:flutter_test/flutter_test.dart';

PlannedReminder reminder({required bool isOut, required int minutes}) {
  final punchAt = DateTime(2026, 12, 17, 8);
  return PlannedReminder(
    id: 0,
    at: punchAt.subtract(Duration(minutes: minutes)),
    punchAt: punchAt,
    session: AttendanceSession.morning,
    isOut: isOut,
    minutesBefore: minutes,
  );
}

void main() {
  final en = AppLocalizationsEn();

  String text(bool isOut, int minutes) {
    final r = reminder(isOut: isOut, minutes: minutes);
    return '${ReminderService.title(r, en)} | ${ReminderService.body(r, en)}';
  }

  test('check-in: before, at the time, after', () {
    expect(text(false, 10), 'Time to check in soon | Morning check-in at 08:00 — in 10 min');
    expect(text(false, 0), 'Time to check in | Morning check-in time: 08:00');
    expect(text(false, -15), 'Did you forget to check in? | Morning check-in was at 08:00 — 15 min ago');
  });

  test('check-out: before, at the time, after', () {
    expect(text(true, 5), 'Time to check out | Morning check-out at 08:00 — in 5 min');
    expect(text(true, 0), 'Time to check out | Morning check-out time: 08:00');
    expect(text(true, -30), 'Did you forget to check out? | Morning check-out was at 08:00 — 30 min ago');
  });

  test('Khmer "after" texts show positive minutes', () {
    final km = AppLocalizationsKm();
    final r = reminder(isOut: true, minutes: -10);
    expect(ReminderService.title(r, km), km.reminderMissedCheckOutTitle);
    expect(ReminderService.body(r, km), contains('10'));
    expect(ReminderService.body(r, km), isNot(contains('-10')));
  });

  test('a shown reminder removes itself after 15 min, so it cannot mute the next one', () {
    for (final sound in ReminderSound.values) {
      final android = ReminderService.details(sound, en).android!;
      expect(android.timeoutAfter, const Duration(minutes: 15).inMilliseconds);
    }
  });
}
