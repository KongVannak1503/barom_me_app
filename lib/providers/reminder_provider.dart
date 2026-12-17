import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/attendance_record.dart';
import '../models/reminder_settings.dart';
import '../models/shift.dart';
import '../services/reminder_planner.dart';
import '../services/reminder_service.dart';
import 'attendance_provider.dart';
import 'locale_provider.dart';

/// Settings → Reminders. A choice of this phone (like the theme), read before
/// the first frame by [init].
class ReminderSettingsNotifier extends Notifier<ReminderSettings> {
  static const prefsKey = 'reminder_settings';
  static ReminderSettings? _saved;

  /// Read the saved settings. Never throws: without them reminders stay off.
  static Future<void> init() async {
    _saved = null;
    try {
      final raw = (await SharedPreferences.getInstance()).getString(prefsKey);
      if (raw != null) {
        _saved = ReminderSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('ReminderSettings.init failed: $e');
    }
  }

  @override
  ReminderSettings build() => _saved ?? const ReminderSettings();

  Future<void> update(ReminderSettings settings) async {
    state = settings;
    _saved = settings;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, jsonEncode(settings.toJson()));
  }
}

final reminderSettingsProvider =
    NotifierProvider<ReminderSettingsNotifier, ReminderSettings>(ReminderSettingsNotifier.new);

/// Android "Alarms & reminders" allowed, as last checked (Settings checks it on
/// open and on return from the phone's settings). A change re-plans the
/// reminders, so they become on-time as soon as it is allowed.
final reminderOnTimeProvider = StateProvider<bool?>((ref) => null);

/// Keeps the phone's reminders in step with the settings, today's shift and
/// today's punches. Watched once at app level (app.dart); re-runs whenever one
/// of them changes, and replaces the whole set each time.
final reminderSchedulerProvider = Provider<void>((ref) {
  final settings = ref.watch(reminderSettingsProvider);
  ref.watch(reminderOnTimeProvider);
  final languageCode = ref.watch(localeProvider).languageCode;
  final status = ref.watch(attendanceStatusProvider.select((s) => (
        record: s.todayRecord,
        shift: s.effectiveShift,
        rosterShift: s.rosterShift,
        fromServer: s.loadedFromServer,
      )));

  final service = ReminderService.instance;
  if (!settings.anyOn) {
    service.cancelAll();
    return;
  }

  final repo = ref.read(attendanceRepositoryProvider);
  // A newer run (the status or settings changed again) replaces this one.
  var replaced = false;
  ref.onDispose(() => replaced = true);

  () async {
    // Best: the server's week (days off, leave, holidays, weekend times).
    // Asked again whenever the status came from the server; offline or an
    // older server, the week saved last time.
    List<ReminderDay>? week;
    if (status.fromServer) {
      try {
        week = await repo.getSchedule();
      } catch (_) {}
    }
    week ??= repo.peekSchedule();
    if (replaced) return;

    final now = DateTime.now();
    final List<ReminderDay> days;
    if (week != null) {
      days = withTodaysPunches(week, now: now, record: status.record);
    } else if (status.fromServer || status.shift != null) {
      // No schedule known: today's shift, and the roster's shift tomorrow.
      days = reminderDays(
        now: now,
        todayShift: status.shift,
        todayRecord: status.record,
        rosterShift: status.rosterShift,
      );
    } else {
      // Saved from an earlier day (no shift in it), server not asked yet:
      // keep the reminders already set rather than wipe them.
      return;
    }

    await service.schedule(
      ReminderPlanner.plan(days: days, settings: settings, now: now),
      sound: settings.sound,
      l10n: lookupAppLocalizations(Locale(languageCode == 'km' ? 'km' : 'en')),
    );
  }();
});

/// The server's week with today's punches added to today, so punches already
/// made are not reminded.
@visibleForTesting
List<ReminderDay> withTodaysPunches(List<ReminderDay> week, {required DateTime now, AttendanceRecord? record}) {
  return [
    for (final d in week)
      d.date.year == now.year && d.date.month == now.month && d.date.day == now.day ? d.withRecord(record) : d,
  ];
}

/// Without the server's schedule: today (its shift and punches) and tomorrow
/// (the roster's shift: a roster covers a date range, so it is the best guess
/// until the app opens again).
@visibleForTesting
List<ReminderDay> reminderDays({
  required DateTime now,
  required Shift? todayShift,
  required AttendanceRecord? todayRecord,
  required Shift? rosterShift,
}) {
  final today = DateTime(now.year, now.month, now.day);
  return [
    ReminderDay(date: today, shift: todayShift, record: todayRecord),
    ReminderDay(date: DateTime(today.year, today.month, today.day + 1), shift: rosterShift ?? todayShift),
  ];
}
