import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_constants.dart';

/// The last answer the server gave for a few screens (today's status, history,
/// leaves, outside work), kept on the phone so the app opens with them at once
/// and refreshes in the background.
///
/// Everything is loaded into memory by [init] before the first frame, so
/// screens read it synchronously. Entries belong to the signed-in user:
/// [clear] runs on every login and logout. Keys are per server (dev / stage /
/// production) so switching builds never mixes data.
class ResponseCache {
  ResponseCache._();

  static const _root = 'response_cache.';
  static final Map<String, _Entry> _memory = {};
  static SharedPreferences? _prefs;

  static String get _prefix => '$_root${ApiConstants.flavor.name}.';

  /// Load every saved entry into memory. Never throws: without it the app
  /// simply starts empty, as before.
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _prefs = prefs;
      _memory.clear();
      for (final key in prefs.getKeys()) {
        if (!key.startsWith(_prefix)) continue;
        final raw = prefs.getString(key);
        if (raw == null) continue;
        try {
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          _memory[key.substring(_prefix.length)] = _Entry(
            DateTime.fromMillisecondsSinceEpoch(decoded['t'] as int),
            decoded['d'],
          );
        } catch (_) {
          prefs.remove(key); // unreadable entry: drop it
        }
      }
    } catch (e) {
      debugPrint('ResponseCache.init failed: $e');
    }
  }

  /// The saved answer for [key], or null.
  static dynamic read(String key) => _memory[key]?.data;

  /// When [key] was saved, or null.
  static DateTime? savedAt(String key) => _memory[key]?.savedAt;

  /// Save [data] (a decoded JSON value) under [key].
  static void write(String key, dynamic data) {
    final entry = _Entry(DateTime.now(), data);
    _memory[key] = entry;
    try {
      _prefs?.setString(
        '$_prefix$key',
        jsonEncode({'t': entry.savedAt.millisecondsSinceEpoch, 'd': data}),
      );
    } catch (e) {
      debugPrint('ResponseCache.write($key) failed: $e');
    }
  }

  /// Forget everything (login, logout, session expired).
  static Future<void> clear() async {
    _memory.clear();
    final prefs = _prefs;
    if (prefs == null) return;
    for (final key in prefs.getKeys().where((k) => k.startsWith(_root)).toList()) {
      await prefs.remove(key);
    }
  }
}

class _Entry {
  final DateTime savedAt;
  final dynamic data;
  const _Entry(this.savedAt, this.data);
}

/// Keys of the saved answers.
abstract final class CacheKeys {
  static const attendanceStatus = 'attendance.status';
  static const attendanceHistory = 'attendance.history.p1';
  static const myLeaves = 'leaves.my.p1';
  static const leaveTypes = 'leaves.types';
  static const leaveStats = 'leaves.stats';
  // Own balances (/leave-entitlements/my). New key so a copy saved from the old
  // company-wide list is never shown.
  static const leaveEntitlements = 'leaves.entitlements.my';
  static const myOutsideWork = 'outside_work.my.p1';
  static const mySchedule = 'attendance.schedule';
}
