import 'package:barom_me_app/services/safe_secure_storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

/// Behaves like a phone whose saved data can't be decrypted after an update:
/// every read throws until the store is wiped.
class BrokenStorage extends FlutterSecureStorage {
  BrokenStorage();

  bool broken = true;
  int wipes = 0;
  final Map<String, String> data = {};

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (broken) {
      throw PlatformException(code: 'Exception', message: 'BAD_DECRYPT');
    }
    return data[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (broken) {
      throw PlatformException(code: 'Exception', message: 'BAD_DECRYPT');
    }
    if (value == null) {
      data.remove(key);
    } else {
      data[key] = value;
    }
  }

  @override
  Future<void> deleteAll({
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    wipes++;
    broken = false;
    data.clear();
  }
}

void main() {
  test('an unreadable store reads as "not logged in" instead of throwing', () async {
    final raw = BrokenStorage();
    final storage = SafeSecureStorage(storage: raw);

    expect(await storage.read(key: 'auth_token'), isNull);
    expect(raw.wipes, 1);
  });

  test('after the wipe the user can log in again and the token is kept', () async {
    final raw = BrokenStorage();
    final storage = SafeSecureStorage(storage: raw);

    await storage.read(key: 'auth_token');
    await storage.write(key: 'auth_token', value: 'new-token');

    expect(await storage.read(key: 'auth_token'), 'new-token');
    expect(raw.wipes, 1);
  });

  test('a write to an unreadable store wipes it and still saves', () async {
    final raw = BrokenStorage();
    final storage = SafeSecureStorage(storage: raw);

    await storage.write(key: 'auth_token', value: 'new-token');

    expect(raw.data['auth_token'], 'new-token');
  });

  test('a healthy store is never wiped', () async {
    final raw = BrokenStorage()..broken = false;
    raw.data['auth_token'] = 'kept';
    final storage = SafeSecureStorage(storage: raw);

    expect(await storage.read(key: 'auth_token'), 'kept');
    expect(raw.wipes, 0);
  });
}
