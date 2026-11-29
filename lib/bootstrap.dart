import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'services/api_constants.dart';
import 'services/app_update_service.dart';

/// Shared start-up for every entry point (main.dart, main_dev/stage/production).
Future<void> bootstrap(ApiFlavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  ApiConstants.setFlavor(flavor);
  // Read the installed version so every request can tell the server which
  // build this is (never throws).
  await AppUpdateService.init();
  runApp(const ProviderScope(child: BaromMeApp()));
}
