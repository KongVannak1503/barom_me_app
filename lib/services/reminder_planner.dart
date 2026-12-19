import 'package:flutter/foundation.dart';

import '../models/attendance_record.dart';
import '../models/reminder_settings.dart';
import '../models/shift.dart';
import '../utils/session_helper.dart';

/// One day the phone should set reminders for.
@immutable
class ReminderDay {
  /// The calendar day (time part ignored).
  final DateTime date;

  /// The shift worked that day; null = no shift known (nothing to remind).
  final Shift? shift;

  /// The server's schedule for that day (my-attendance/schedule): session →
  /// (in, out). When given it wins over [shift]; empty = a day off.
  final Map<AttendanceSession, (String?, String?)>? sessions;

  /// That day's attendance so far (today only): punches already made are
  /// not reminded again.
  final AttendanceRecord? record;

  const ReminderDay({required this.date, this.shift, this.sessions, this.record});

  ReminderDay withRecord(AttendanceRecord? record) =>
      ReminderDay(date: date, shift: shift, sessions: sessions, record: record);
}

/// One reminder to set on the phone.
@immutable
class PlannedReminder {
  /// Stable per day / session / in-or-out, so re-planning replaces it.
  final int id;

  /// When the notification shows.
  final DateTime at;

  /// The shift time it is about (check-in or check-out).
  final DateTime punchAt;
  final AttendanceSession session;
  final bool isOut;

  /// Minutes from [at] to [punchAt]: positive = before the shift time,
  /// 0 = at it, negative = after it ("did you forget?").
  final int minutesBefore;

  const PlannedReminder({
    required this.id,
    required this.at,
    required this.punchAt,
    required this.session,
    required this.isOut,
    required this.minutesBefore,
  });

  @override
  String toString() =>
      'PlannedReminder(#$id ${session.name} ${isOut ? 'out' : 'in'} at $at for $punchAt)';
}

/// Works out which reminders to set. Pure: no plugin, no clock of its own.
class ReminderPlanner {
  ReminderPlanner._();

  static List<PlannedReminder> plan({
    required List<ReminderDay> days,
    required ReminderSettings settings,
    required DateTime now,
  }) {
    if (!settings.anyOn) return const [];
    final out = <PlannedReminder>[];
    for (var i = 0; i < days.length; i++) {
      final day = days[i];
      final shift = day.shift;
      final record = day.record;
      final sessions = day.sessions;
      if ((shift == null && sessions == null) || _onLeave(record)) continue;
      final date = DateTime(day.date.year, day.date.month, day.date.day);

      for (final session in AttendanceSession.values) {
        final (inText, outText) =
            sessions != null ? (sessions[session] ?? (null, null)) : shift!.timesOn(date, session);
        final inAt = _at(date, inText);
        var outAt = _at(date, outText);
        // A shift that ends after midnight (night 22:00 → 06:00) ends tomorrow.
        if (inAt != null && outAt != null && !outAt.isAfter(inAt)) {
          outAt = outAt.add(const Duration(days: 1));
        }

        void add(DateTime? punchAt, {required bool isOut}) {
          if (punchAt == null) return;
          final minutes = isOut ? settings.checkOutMinutes : settings.checkInMinutes;
          final at = punchAt.subtract(Duration(minutes: minutes));
          if (!at.isAfter(now)) return;
          out.add(PlannedReminder(
            id: i * 10 + session.index * 2 + (isOut ? 1 : 0),
            at: at,
            punchAt: punchAt,
            session: session,
            isOut: isOut,
            minutesBefore: minutes,
          ));
        }

        if (settings.checkIn && record?.isSessionCheckedIn(session) != true) {
          add(inAt, isOut: false);
        }
        if (settings.checkOut && record?.isSessionCheckedOut(session) != true) {
          add(outAt, isOut: true);
        }
      }
    }
    out.sort((a, b) => a.at.compareTo(b.at));
    return out;
  }

  /// Annual, sick, maternity or unpaid leave that day: no reminders.
  static bool _onLeave(AttendanceRecord? r) =>
      r != null && (r.isAl || r.isSl || r.isMl || r.isUl);

  /// "08:00" or "08:00:00" on [date]; null when missing or unreadable.
  static DateTime? _at(DateTime date, String? time) {
    if (time == null) return null;
    final parts = time.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
    return DateTime(date.year, date.month, date.day, h, m);
  }
}
