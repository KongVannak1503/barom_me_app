import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'safe_secure_storage.dart';
import 'api_constants.dart';
import 'app_update_service.dart';

class AuthInterceptor extends Interceptor {
  final SafeSecureStorage _storage;

  /// Bumped whenever the server rejects our token, so the router can
  /// re-run its redirect and send the user back to the login screen.
  static final ValueNotifier<int> sessionExpired = ValueNotifier(0);

  AuthInterceptor({required SafeSecureStorage storage}) : _storage = storage;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    options.headers.addAll(AppUpdateService.headers);
    final token = await _storage.read(key: ApiConstants.tokenKey);
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // A 401 from /login just means wrong credentials, not an expired session.
    // 426: the server no longer supports this app version.
    if (err.response?.statusCode == 426) {
      AppUpdateService.onUpgradeRequired(err.response?.data);
    }

    final isLogin = err.requestOptions.path.endsWith('/login');
    if (err.response?.statusCode == 401 && !isLogin) {
      final hadToken = await _storage.read(key: ApiConstants.tokenKey) != null;
      await _storage.delete(key: ApiConstants.tokenKey);
      await _storage.delete(key: ApiConstants.refreshTokenKey);
      if (hadToken) sessionExpired.value++;
    }
    handler.next(err);
  }
}
