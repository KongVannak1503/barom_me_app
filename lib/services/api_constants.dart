import 'dart:io' show Platform;

enum ApiFlavor { dev, stage, production }

class ApiConstants {
  ApiConstants._();

  static ApiFlavor _flavor = ApiFlavor.dev;

  static void setFlavor(ApiFlavor flavor) => _flavor = flavor;

  static ApiFlavor get flavor => _flavor;

  // Overridable at build time: flutter run --dart-define=API_HOST=192.168.1.10
  // so a physical phone can reach the dev backend on your LAN.
  static const String _overrideHost = String.fromEnvironment('API_HOST');

  // The dev API port (docker compose serves the backend on 8000).
  // Override with --dart-define=API_PORT=8001 if yours differs.
  static const String _devPort = String.fromEnvironment('API_PORT', defaultValue: '8000');

  static String get _devHost {
    if (_overrideHost.isNotEmpty) return _overrideHost;
    return Platform.isAndroid ? '10.0.2.2' : '127.0.0.1';
  }

  static String get baseUrl {
    switch (_flavor) {
      case ApiFlavor.dev:
        return 'http://$_devHost:$_devPort/api/v1';
      case ApiFlavor.stage:
        return 'https://stage.barom.me/api/v1';
      case ApiFlavor.production:
        return 'https://stage.barom.me/api/v1';
    }
  }

  static String get storageBaseUrl {
    switch (_flavor) {
      case ApiFlavor.dev:
        return 'http://$_devHost:$_devPort/storage';
      case ApiFlavor.stage:
        return 'https://staging-api.barom.me/storage';
      case ApiFlavor.production:
        return 'https://stage.barom.me/storage';
    }
  }

  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const String tokenKey = 'auth_token';
  static const String refreshTokenKey = 'refresh_token';
}
