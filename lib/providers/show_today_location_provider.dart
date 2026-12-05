import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Settings → "Show today's location": the map on the attendance screen.
/// On by default. A choice of this phone, kept across logins (like the theme).
///
/// [init] reads the saved choice before the first frame, so a hidden map
/// never appears for a moment on start-up.
class ShowTodayLocationNotifier extends Notifier<bool> {
  static const prefsKey = 'show_today_location';
  static bool? _saved;

  /// Read the saved choice. Never throws: without it the map simply shows.
  static Future<void> init() async {
    try {
      _saved = (await SharedPreferences.getInstance()).getBool(prefsKey);
    } catch (e) {
      debugPrint('ShowTodayLocation.init failed: $e');
    }
  }

  @override
  bool build() => _saved ?? true;

  Future<void> set(bool show) async {
    state = show;
    _saved = show;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prefsKey, show);
  }
}

final showTodayLocationProvider =
    NotifierProvider<ShowTodayLocationNotifier, bool>(ShowTodayLocationNotifier.new);
