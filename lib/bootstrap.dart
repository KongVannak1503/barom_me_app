import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'providers/reminder_provider.dart';
import 'providers/show_today_location_provider.dart';
import 'services/api_constants.dart';
import 'services/app_update_service.dart';
import 'services/response_cache.dart';

/// Shared start-up for every entry point (main.dart, main_dev/stage/production).
Future<void> bootstrap(ApiFlavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  ApiConstants.setFlavor(flavor);
  // Read the installed version so every request can tell the server which
  // build this is (never throws).
  // All read small local files only (no network), in parallel:
  // the installed version, the screens saved from the last visit, settings.
  await Future.wait([
    AppUpdateService.init(),
    ResponseCache.init(),
    ShowTodayLocationNotifier.init(),
    ReminderSettingsNotifier.init(),
  ]);
  runApp(const ProviderScope(child: BaromMeApp()));
}
