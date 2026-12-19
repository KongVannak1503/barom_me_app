import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../l10n/app_localizations.dart';
import '../models/reminder_settings.dart';
import '../utils/session_helper.dart';
import 'reminder_planner.dart';

/// Check-in / check-out reminders as local notifications: set on the phone,
/// no server needed, still shown when the app is closed or the phone restarted.
///
/// Reminders are always replaced as a whole ([schedule] cancels the old set
/// first), so they follow the latest shift, punches and settings.
class ReminderService {
  ReminderService._();
  static final instance = ReminderService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<bool>? _ready;

  /// Changes run one after another, so two quick updates never interleave
  /// their cancel-then-set steps.
  Future<void> _queue = Future.value();

  Future<void> _serial(Future<void> Function() job) =>
      _queue = _queue.then((_) => job()).catchError((Object e) {
        debugPrint('ReminderService: $e');
      });

  static bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Safe to call many times; never throws.
  Future<bool> _init() => _ready ??= () async {
        if (!_supported) return false;
        try {
          await _plugin.initialize(const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
            // Permission is asked when a reminder is turned on, not at start-up.
            iOS: DarwinInitializationSettings(
              requestAlertPermission: false,
              requestBadgePermission: false,
              requestSoundPermission: false,
            ),
          ));
          return true;
        } catch (e) {
          debugPrint('ReminderService.init failed: $e');
          return false;
        }
      }();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

  /// Ask to show notifications (Android 13+, iOS). True when allowed.
  Future<bool> requestPermission() async {
    if (!await _init()) return false;
    try {
      if (Platform.isAndroid) {
        return await _android?.requestNotificationsPermission() ?? true;
      }
      return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
    } catch (e) {
      debugPrint('ReminderService.requestPermission failed: $e');
      return false;
    }
  }

  /// Android: may reminders fire at the exact minute? Without the
  /// "Alarms & reminders" permission Android may deliver them a bit late.
  /// Always true elsewhere.
  Future<bool> canBeOnTime() async {
    if (!await _init() || !Platform.isAndroid) return true;
    try {
      return await _android?.canScheduleExactNotifications() ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Android: open the "Alarms & reminders" screen for this app.
  Future<void> requestOnTime() async {
    if (!await _init() || !Platform.isAndroid) return;
    try {
      await _android?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('ReminderService.requestOnTime failed: $e');
    }
  }

  /// Replace every reminder with [reminders].
  Future<void> schedule(
    List<PlannedReminder> reminders, {
    required ReminderSound sound,
    required AppLocalizations l10n,
  }) =>
      _serial(() => _schedule(reminders, sound: sound, l10n: l10n));

  Future<void> _schedule(
    List<PlannedReminder> reminders, {
    required ReminderSound sound,
    required AppLocalizations l10n,
  }) async {
    if (!await _init()) return;
    try {
      await _plugin.cancelAll();
      if (reminders.isEmpty) return;
      final exact = await canBeOnTime();
      final details = _details(sound, l10n);
      for (final r in reminders) {
        await _plugin.zonedSchedule(
          r.id,
          _title(r, l10n),
          _body(r, l10n),
          tz.TZDateTime.from(r.at, tz.UTC),
          details,
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (e) {
      debugPrint('ReminderService.schedule failed: $e');
    }
  }

  /// Remove every reminder (logout, all reminders turned off).
  Future<void> cancelAll() => _serial(() async {
        if (!await _init()) return;
        try {
          await _plugin.cancelAll();
        } catch (e) {
          debugPrint('ReminderService.cancelAll failed: $e');
        }
      });

  /// Before, at, or after (a "did you forget?") the shift time.
  @visibleForTesting
  static String title(PlannedReminder r, AppLocalizations l10n) => _title(r, l10n);

  @visibleForTesting
  static String body(PlannedReminder r, AppLocalizations l10n) => _body(r, l10n);

  static String _title(PlannedReminder r, AppLocalizations l10n) {
    final m = r.minutesBefore;
    if (r.isOut) return m < 0 ? l10n.reminderMissedCheckOutTitle : l10n.reminderCheckOutTitle;
    if (m < 0) return l10n.reminderMissedCheckInTitle;
    return m == 0 ? l10n.reminderCheckInNowTitle : l10n.reminderCheckInTitle;
  }

  static String _body(PlannedReminder r, AppLocalizations l10n) {
    final session = sessionName(r.session, l10n);
    final time = '${_two(r.punchAt.hour)}:${_two(r.punchAt.minute)}';
    final m = r.minutesBefore;
    if (r.isOut) {
      if (m < 0) return l10n.reminderMissedCheckOutBody(session, time, -m);
      if (m == 0) return l10n.reminderCheckOutNowBody(session, time);
      return l10n.reminderCheckOutBody(session, time, m);
    }
    if (m < 0) return l10n.reminderMissedCheckInBody(session, time, -m);
    if (m == 0) return l10n.reminderCheckInNowBody(session, time);
    return l10n.reminderCheckInBody(session, time, m);
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String sessionName(AttendanceSession s, AppLocalizations l10n) {
    switch (s) {
      case AttendanceSession.morning:
        return l10n.morning;
      case AttendanceSession.afternoon:
        return l10n.afternoon;
      case AttendanceSession.evening:
        return l10n.evening;
      case AttendanceSession.night:
        return l10n.night;
    }
  }

  /// A shown reminder removes itself after this long. Android groups a
  /// second notification from the same app with one still showing and posts
  /// it silently, so an old reminder left in the shade would mute the next
  /// one (seen: the check-out reminder made no sound while the check-in one
  /// was still there). By then its moment has passed anyway.
  static const shownFor = Duration(minutes: 15);

  @visibleForTesting
  static NotificationDetails details(ReminderSound sound, AppLocalizations l10n) => _details(sound, l10n);

  static NotificationDetails _details(ReminderSound sound, AppLocalizations l10n) {
    final (channelId, playSound, vibrate) = switch (sound) {
      ReminderSound.soundAndVibrate => ('reminders_sound', true, true),
      ReminderSound.vibrateOnly => ('reminders_vibrate', false, true),
      ReminderSound.silent => ('reminders_silent', false, false),
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        l10n.reminderChannelName,
        channelDescription: l10n.remindersFooter,
        importance: sound == ReminderSound.silent ? Importance.low : Importance.high,
        priority: sound == ReminderSound.silent ? Priority.low : Priority.high,
        playSound: playSound,
        enableVibration: vibrate,
        category: AndroidNotificationCategory.reminder,
        timeoutAfter: shownFor.inMilliseconds,
      ),
      iOS: DarwinNotificationDetails(presentSound: playSound),
    );
  }
}
