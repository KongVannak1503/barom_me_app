import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the server says about app versions (GET /app-version, or the body of
/// a 426 "Upgrade Required" answer).
@immutable
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.required,
    required this.available,
    this.latestVersion = '',
    this.latestBuild = 0,
    this.downloadUrl = '',
    this.message = '',
  });

  /// This build is below the minimum: the app must not be used.
  final bool required;

  /// A newer build exists: offer it, but let the user continue.
  final bool available;
  final String latestVersion;
  final int latestBuild;
  final String downloadUrl;
  final String message;

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json, {bool? required}) {
    int asInt(Object? v) => v is int ? v : int.tryParse('$v') ?? 0;
    return AppUpdateInfo(
      required: required ?? json['update_required'] == true,
      available: json['update_available'] == true,
      latestVersion: '${json['latest_version'] ?? ''}',
      latestBuild: asInt(json['latest_build']),
      downloadUrl: '${json['download_url'] ?? ''}',
      message: '${json['message'] ?? ''}',
    );
  }
}

/// Knows this app's version, sends it with every request, and tracks whether
/// the server wants the user to update.
class AppUpdateService {
  AppUpdateService._();

  static String version = '';
  static int build = 0;

  /// null = nothing to show. Set from the startup check and from any 426.
  static final ValueNotifier<AppUpdateInfo?> status = ValueNotifier(null);

  static const _dismissedKey = 'update_banner_dismissed_build';

  /// Reads the installed version. Called once in main(); never throws.
  static Future<void> init() async {
    try {
      final info = await PackageInfo.fromPlatform();
      version = info.version;
      build = int.tryParse(info.buildNumber) ?? 0;
    } catch (e) {
      debugPrint('Could not read app version: $e');
    }
  }

  static String get platform {
    if (kIsWeb) return 'web';
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    return Platform.operatingSystem;
  }

  /// Headers the server uses to tell old apps to update.
  static Map<String, String> get headers => {
        if (version.isNotEmpty) 'X-App-Version': version,
        if (build > 0) 'X-App-Build': '$build',
        'X-App-Platform': platform,
      };

  /// Startup check (and "Check again"). Failures (offline, old server) leave
  /// the current state alone: the app works as before, and a too-old app is
  /// still caught by the 426 on its next call.
  static Future<void> check(Dio dio) async {
    try {
      final res = await dio.get<Map<String, dynamic>>('/app-version');
      final data = res.data?['data'];
      if (data is! Map<String, dynamic>) return;
      final info = AppUpdateInfo.fromJson(data);

      if (info.required) {
        status.value = info;
      } else if (info.available && !await _dismissed(info.latestBuild)) {
        status.value = info;
      } else {
        status.value = null;
      }
    } catch (e) {
      debugPrint('Update check skipped: $e');
    }
  }

  /// Called when any API call answers 426.
  static void onUpgradeRequired(Object? body) {
    final data = body is Map ? body['data'] : null;
    status.value = data is Map<String, dynamic>
        ? AppUpdateInfo.fromJson(data, required: true)
        : const AppUpdateInfo(required: true, available: true);
  }

  /// "Later" on the optional banner: hide it until an even newer build exists.
  static Future<void> dismissBanner() async {
    final info = status.value;
    if (info == null || info.required) return;
    status.value = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_dismissedKey, info.latestBuild);
    } catch (_) {}
  }

  static Future<bool> _dismissed(int latestBuild) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getInt(_dismissedKey) ?? 0) >= latestBuild;
    } catch (_) {
      return false;
    }
  }
}
