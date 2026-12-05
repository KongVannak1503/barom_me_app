import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The app's encrypted key/value store (login token, app-lock PIN).
///
/// After an APK is installed over an older one, or Android restores the app's
/// data from a backup, some phones can no longer decrypt what was saved. The
/// plain plugin then throws on every read, and the app used to hang on a blank
/// screen at startup until the user cleared the app's data by hand.
///
/// Here an unreadable store is wiped instead: reads return null, so the user
/// lands on the login screen and simply signs in again.
class SafeSecureStorage {
  SafeSecureStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(resetOnError: true),
            );

  /// The one store the whole app shares.
  static final SafeSecureStorage instance = SafeSecureStorage();

  final FlutterSecureStorage _storage;

  Future<String?> read({required String key}) async {
    try {
      return await _storage.read(key: key);
    } catch (e) {
      debugPrint('Secure storage unreadable ($e); clearing it.');
      await deleteAll();
      return null;
    }
  }

  Future<void> write({required String key, required String? value}) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (e) {
      debugPrint('Secure storage write failed ($e); clearing and retrying.');
      await deleteAll();
      await _storage.write(key: key, value: value);
    }
  }

  Future<void> delete({required String key}) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {
      await deleteAll();
    }
  }

  Future<void> deleteAll() async {
    try {
      await _storage.deleteAll();
    } catch (e) {
      debugPrint('Secure storage could not be cleared: $e');
    }
  }
}
