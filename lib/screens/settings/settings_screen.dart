import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dart:io' show Platform;
import '../../l10n/app_localizations.dart';
import '../../models/attendance_screen_template.dart';
import '../../models/reminder_settings.dart';
import '../../providers/app_lock_provider.dart';
import '../../providers/attendance_template_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/reminder_provider.dart';
import '../../providers/session_provider.dart';
import '../../providers/show_today_location_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/app_lock_service.dart';
import '../../services/barom_api.dart';
import '../../services/reminder_service.dart';
import '../../extensions/translations_extension.dart';
import '../../widgets/settings/settings_list.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(appLockProvider.notifier).refreshBiometricAvailability();
      _checkOnTime();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back from the phone's settings: the permission may have changed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkOnTime();
  }

  /// Android "Alarms & reminders": shown in the list when missing, and a
  /// change re-plans the reminders (see reminderOnTimeProvider).
  Future<bool> _checkOnTime() async {
    final onTime = await ReminderService.instance.canBeOnTime();
    if (mounted) ref.read(reminderOnTimeProvider.notifier).state = onTime;
    return onTime;
  }

  @override
  Widget build(BuildContext context) {
    final appLock = ref.watch(appLockProvider).valueOrNull;
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeProvider);
    final template = ref.watch(attendanceTemplateProvider);
    final showLocation = ref.watch(showTodayLocationProvider);
    final reminders = ref.watch(reminderSettingsProvider);
    final onTime = ref.watch(reminderOnTimeProvider) ?? true;
    final l10n = AppLocalizations.of(context)!;

    final appLockOn = appLock?.enabled == true;
    final ios = settingsUseIosStyle(context);

    return Scaffold(
      backgroundColor: settingsBackground(context),
      appBar: AppBar(
        title: Text(context.tr('settings', l10n.settings)),
        backgroundColor: settingsBackground(context),
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: ios ? 0 : null,
      ),
      body: ListView(
        padding: EdgeInsets.only(top: ios ? 16 : 0, bottom: 32),
        children: [
          SettingsSection(
            title: l10n.settingsAccount,
            children: [
              SettingsTile(
                icon: Icons.key_outlined,
                iconColor: const Color(0xFF8E8E93),
                title: l10n.changePassword,
                subtitle: ios ? null : l10n.changePasswordSubtitle,
                onTap: () => context.go('/settings/change-password'),
              ),
              SettingsTile(
                icon: Icons.telegram,
                iconColor: const Color(0xFF29A9EB),
                title: context.tr('telegram', l10n.telegram),
                subtitle: ios ? null : context.tr('connect_telegram_for_notifications', l10n.connectTelegramForNotifications),
                onTap: () => context.go('/settings/telegram'),
              ),
            ],
          ),
          SettingsSection(
            title: l10n.settingsSecurity,
            footer: appLockOn ? null : l10n.lockAppWithPinAndBiometrics,
            children: [
              SettingsTile(
                icon: Icons.lock_outline,
                iconColor: const Color(0xFF34C759),
                title: l10n.appLock,
                subtitle: ios || !appLockOn
                    ? null
                    : (appLock?.biometricEnabled == true ? l10n.pinAndBiometricsLabel : l10n.pinLabel),
                switchValue: appLockOn,
                onSwitchChanged: (value) {
                  if (value) {
                    context.go('/settings/app-lock');
                  } else {
                    _confirmDisableLock(context, ref);
                  }
                },
              ),
              if (appLockOn) ...[
                SettingsTile(
                  icon: Icons.password,
                  iconColor: const Color(0xFF8E8E93),
                  title: l10n.changePin,
                  onTap: () => context.go('/settings/app-lock'),
                ),
                SettingsTile(
                  icon: Icons.fingerprint,
                  iconColor: const Color(0xFFFF3B30),
                  title: l10n.useFaceFingerprint,
                  subtitle: appLock?.biometricAvailable == true ? null : l10n.noBiometricsAvailable,
                  switchValue: appLock?.biometricEnabled == true,
                  onSwitchChanged: appLock?.biometricAvailable == true
                      ? (value) => ref.read(appLockProvider.notifier).setBiometricEnabled(value)
                      : null,
                ),
                SettingsTile(
                  icon: Icons.settings_input_antenna,
                  iconColor: const Color(0xFF5856D6),
                  title: l10n.manageBiometrics,
                  subtitle: ios ? null : l10n.openPhoneSecurityToEnroll,
                  onTap: () => _manageBiometrics(context),
                ),
              ],
            ],
          ),
          SettingsSection(
            title: l10n.settingsPreferences,
            children: [
              SettingsTile(
                icon: Icons.language,
                iconColor: const Color(0xFF007AFF),
                title: context.tr('language', l10n.language),
                value: locale.languageCode == 'km' ? l10n.khmer : l10n.english,
                onTap: () => _showLanguagePicker(context),
              ),
              SettingsTile(
                icon: Icons.palette_outlined,
                iconColor: const Color(0xFFAF52DE),
                title: l10n.theme,
                value: _themeModeLabel(themeMode, l10n),
                onTap: () => _showThemePicker(context),
              ),
              SettingsTile(
                icon: Icons.view_agenda_outlined,
                iconColor: const Color(0xFFFF9500),
                title: l10n.attendanceTemplate,
                value: _templateLabel(template, l10n),
                onTap: () => _showTemplatePicker(context),
              ),
              SettingsTile(
                icon: Icons.map_outlined,
                iconColor: const Color(0xFF34C759),
                title: l10n.showTodaysLocation,
                subtitle: ios ? null : l10n.showTodaysLocationSubtitle,
                switchValue: showLocation,
                onSwitchChanged: (show) => ref.read(showTodayLocationProvider.notifier).set(show),
              ),
            ],
          ),
          SettingsSection(
            title: l10n.reminders,
            footer: l10n.remindersFooter,
            children: [
              SettingsTile(
                key: const Key('settings-reminder-check-in'),
                icon: Icons.alarm,
                iconColor: const Color(0xFFFF9500),
                title: l10n.reminderCheckInLabel,
                switchValue: reminders.checkIn,
                onSwitchChanged: (on) => _setReminders(reminders.copyWith(checkIn: on), turningOn: on),
              ),
              if (reminders.checkIn)
                SettingsTile(
                  icon: Icons.timer_outlined,
                  iconColor: const Color(0xFF8E8E93),
                  title: l10n.reminderWhen,
                  value: _minutesLabel(reminders.checkInMinutes, l10n),
                  onTap: () => _pickMinutes(checkIn: true),
                ),
              SettingsTile(
                key: const Key('settings-reminder-check-out'),
                icon: Icons.alarm_on,
                iconColor: const Color(0xFF5856D6),
                title: l10n.reminderCheckOutLabel,
                switchValue: reminders.checkOut,
                onSwitchChanged: (on) => _setReminders(reminders.copyWith(checkOut: on), turningOn: on),
              ),
              if (reminders.checkOut)
                SettingsTile(
                  icon: Icons.timer_outlined,
                  iconColor: const Color(0xFF8E8E93),
                  title: l10n.reminderWhen,
                  value: _minutesLabel(reminders.checkOutMinutes, l10n),
                  onTap: () => _pickMinutes(checkIn: false),
                ),
              if (reminders.anyOn)
                SettingsTile(
                  icon: Icons.volume_up_outlined,
                  iconColor: const Color(0xFFFF2D55),
                  title: l10n.reminderSound,
                  value: _soundLabel(reminders.sound, l10n),
                  onTap: _pickSound,
                ),
              if (reminders.anyOn && !onTime)
                SettingsTile(
                  icon: Icons.schedule,
                  iconColor: const Color(0xFFFF3B30),
                  title: l10n.reminderOnTime,
                  subtitle: l10n.reminderOnTimeSubtitle,
                  onTap: () => ReminderService.instance.requestOnTime(),
                ),
            ],
          ),
          SettingsSection(
            children: [
              SettingsTile(
                key: const Key('settings-sign-out'),
                title: l10n.signOut,
                destructive: true,
                onTap: () async {
                  final api = BaromApi();
                  await api.storage.deleteAll();
                  setSession(ref, false);
                  if (context.mounted) context.go('/login');
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Turning a reminder on first asks to show notifications; refused, the
  /// switch stays off and the reason is shown.
  Future<void> _setReminders(ReminderSettings next, {required bool turningOn}) async {
    if (turningOn && !await ReminderService.instance.requestPermission()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.reminderBlocked)),
      );
      return;
    }
    await ref.read(reminderSettingsProvider.notifier).update(next);
    // Android 14+ does not allow exact alarms by default: without them a
    // reminder can come up to an hour late, so explain and offer the switch.
    if (turningOn && !await _checkOnTime() && mounted) {
      final l10n = AppLocalizations.of(context)!;
      final allow = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.reminderOnTimeDialogTitle),
          content: Text(l10n.reminderOnTimeDialogBody),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.reminderNotNow)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.reminderAllow)),
          ],
        ),
      );
      if (allow == true) await ReminderService.instance.requestOnTime();
    }
  }

  /// Positive = before the shift time, 0 = at it, negative = after it.
  String _minutesLabel(int minutes, AppLocalizations l10n) {
    if (minutes == 0) return l10n.reminderAtTime;
    return minutes > 0 ? l10n.reminderMinutesBefore(minutes) : l10n.reminderMinutesAfter(-minutes);
  }

  Future<void> _pickMinutes({required bool checkIn}) async {
    final l10n = AppLocalizations.of(context)!;
    final current = ref.read(reminderSettingsProvider);
    final selected = await showSettingsPicker<int>(
      context: context,
      title: checkIn ? l10n.reminderCheckInLabel : l10n.reminderCheckOutLabel,
      current: checkIn ? current.checkInMinutes : current.checkOutMinutes,
      cancelLabel: l10n.cancel,
      options: [
        for (final m in checkIn ? ReminderSettings.checkInChoices : ReminderSettings.checkOutChoices)
          SettingsOption(m, _minutesLabel(m, l10n)),
      ],
    );
    if (selected == null) return;
    await ref.read(reminderSettingsProvider.notifier).update(checkIn
        ? ref.read(reminderSettingsProvider).copyWith(checkInMinutes: selected)
        : ref.read(reminderSettingsProvider).copyWith(checkOutMinutes: selected));
  }

  String _soundLabel(ReminderSound sound, AppLocalizations l10n) {
    switch (sound) {
      case ReminderSound.soundAndVibrate:
        return l10n.reminderSoundAndVibrate;
      case ReminderSound.vibrateOnly:
        return l10n.reminderVibrateOnly;
      case ReminderSound.silent:
        return l10n.reminderSilent;
    }
  }

  Future<void> _pickSound() async {
    final l10n = AppLocalizations.of(context)!;
    final selected = await showSettingsPicker<ReminderSound>(
      context: context,
      title: l10n.reminderSound,
      current: ref.read(reminderSettingsProvider).sound,
      cancelLabel: l10n.cancel,
      options: [
        for (final s in ReminderSound.values) SettingsOption(s, _soundLabel(s, l10n)),
      ],
    );
    if (selected == null) return;
    await ref.read(reminderSettingsProvider.notifier)
        .update(ref.read(reminderSettingsProvider).copyWith(sound: selected));
  }

  Future<void> _showLanguagePicker(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final selected = await showSettingsPicker<String>(
      context: context,
      title: l10n.language,
      current: ref.read(localeProvider).languageCode,
      cancelLabel: l10n.cancel,
      options: [
        SettingsOption('en', l10n.english),
        SettingsOption('km', l10n.khmer),
      ],
    );
    if (selected != null) {
      await ref.read(localeProvider.notifier).setLocale(selected);
    }
  }

  Future<void> _showThemePicker(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final selected = await showSettingsPicker<ThemeMode>(
      context: context,
      title: l10n.theme,
      current: ref.read(themeProvider),
      cancelLabel: l10n.cancel,
      options: [
        SettingsOption(ThemeMode.system, l10n.systemTheme),
        SettingsOption(ThemeMode.light, l10n.lightMode),
        SettingsOption(ThemeMode.dark, l10n.darkMode),
      ],
    );
    if (selected != null) {
      await ref.read(themeProvider.notifier).setThemeMode(selected);
    }
  }

  String _themeModeLabel(ThemeMode mode, AppLocalizations l10n) {
    switch (mode) {
      case ThemeMode.light:
        return l10n.lightMode;
      case ThemeMode.dark:
        return l10n.darkMode;
      case ThemeMode.system:
        return l10n.systemTheme;
    }
  }

  Future<void> _showTemplatePicker(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final selected = await showSettingsPicker<AttendanceScreenTemplate>(
      context: context,
      title: l10n.attendanceTemplate,
      current: ref.read(attendanceTemplateProvider),
      cancelLabel: l10n.cancel,
      options: [
        SettingsOption(AttendanceScreenTemplate.classic, l10n.classicTemplate),
        SettingsOption(AttendanceScreenTemplate.punchFirst, l10n.punchFirstTemplate),
        SettingsOption(AttendanceScreenTemplate.compact, l10n.compactTemplate),
        SettingsOption(AttendanceScreenTemplate.sessions, l10n.sessionsTemplate),
      ],
    );
    if (selected != null) {
      await ref.read(attendanceTemplateProvider.notifier).setTemplate(selected);
    }
  }

  String _templateLabel(AttendanceScreenTemplate template, AppLocalizations l10n) {
    switch (template) {
      case AttendanceScreenTemplate.classic:
        return l10n.classicTemplate;
      case AttendanceScreenTemplate.punchFirst:
        return l10n.punchFirstTemplate;
      case AttendanceScreenTemplate.compact:
        return l10n.compactTemplate;
      case AttendanceScreenTemplate.sessions:
        return l10n.sessionsTemplate;
    }
  }

  Future<void> _manageBiometrics(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    if (Platform.isAndroid) {
      final opened = await AppLockService.instance.openBiometricEnrollment();
      if (opened) return;
    }
    if (!context.mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.addFingerprintOrFace),
        content: Text(
          Platform.isIOS || Platform.isMacOS
              ? l10n.iosEnrollInstructions
              : l10n.androidEnrollInstructions,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.ok),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDisableLock(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.disableAppLock),
        content: Text(l10n.disableAppLockMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.disable),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(appLockProvider.notifier).disable();
    }
  }
}
