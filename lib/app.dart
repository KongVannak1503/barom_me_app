import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'providers/app_lock_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/reminder_provider.dart';
import 'providers/router_provider.dart';
import 'providers/session_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/translations_provider.dart';
import 'screens/lock/app_lock_screen.dart';
import 'screens/update/app_update_overlay.dart';
import 'services/app_update_service.dart';
import 'services/auth_interceptor.dart';
import 'services/barom_api.dart';
import 'themes/app_theme.dart';
import 'widgets/common/environment_banner.dart';
import 'providers/festival_provider.dart';
import 'widgets/festival/festival_looks.dart';
import 'widgets/festival/festival_overlay.dart';

class BaromMeApp extends ConsumerStatefulWidget {
  const BaromMeApp({super.key});

  @override
  ConsumerState<BaromMeApp> createState() => _BaromMeAppState();
}

class _BaromMeAppState extends ConsumerState<BaromMeApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      refreshSession(ref);
      AppUpdateService.check(BaromApi().dio);
    });
    AuthInterceptor.sessionExpired.addListener(_onSessionExpired);
  }

  @override
  void dispose() {
    AuthInterceptor.sessionExpired.removeListener(_onSessionExpired);
    super.dispose();
  }

  void _onSessionExpired() => setSession(ref, false);

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final appLock = ref.watch(appLockProvider);
    final session = ref.watch(sessionProvider);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeProvider);
    // Keep dynamic translations in sync with the active locale at app level.
    ref.watch(translationsProvider);
    // Check-in / check-out reminders follow the shift, punches and settings.
    ref.watch(reminderSchedulerProvider);
    // Festival style (Christmas, Water Festival…): top bar and navigation colours.
    final festival = ref.watch(festivalProvider);
    final look = session && festival.visible ? lookFor(festival.theme!.theme) : null;

    return MaterialApp.router(
      title: 'BAROM.ME',
      debugShowCheckedModeBanner: false,
      theme: look == null ? AppTheme.light : festiveTheme(AppTheme.light, look),
      darkTheme: look == null ? AppTheme.dark : festiveTheme(AppTheme.dark, look),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('km')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) =>
          EnvironmentBanner(child: _content(child, appLock, session)),
    );
  }

  Widget _content(
    Widget? child,
    AsyncValue<AppLockState> appLock,
    bool session,
  ) {
    if (appLock.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final showLock = appLock.valueOrNull?.locked == true && session;
    return Stack(
      children: [
        if (child != null) child,
        // Company festival greeting (Water Festival, Christmas…), signed-in only.
        if (session && !showLock) const FestivalOverlay(),
        if (showLock) const AppLockScreen(),
        ValueListenableBuilder<AppUpdateInfo?>(
          valueListenable: AppUpdateService.status,
          builder: (_, info, __) {
            if (info == null) return const SizedBox.shrink();
            if (info.required) return UpdateRequiredScreen(info: info);
            if (showLock) return const SizedBox.shrink();
            return Align(
              alignment: Alignment.topCenter,
              child: UpdateAvailableBanner(info: info),
            );
          },
        ),
      ],
    );
  }
}
