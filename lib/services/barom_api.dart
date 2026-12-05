import 'package:dio/dio.dart';
import 'safe_secure_storage.dart';
import 'api_constants.dart';
import 'auth_interceptor.dart';

class BaromApi {
  static BaromApi? _instance;
  late final Dio dio;
  late final SafeSecureStorage storage;

  BaromApi._() {
    storage = SafeSecureStorage.instance;
    dio = _createDio();
  }

  factory BaromApi() {
    _instance ??= BaromApi._();
    return _instance!;
  }

  Dio _createDio() {
    final d = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        headers: {'Accept': 'application/json'},
      ),
    );
    d.interceptors.add(AuthInterceptor(storage: storage));
    return d;
  }
}
