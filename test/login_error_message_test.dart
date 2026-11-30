import 'package:barom_me_app/l10n/app_localizations_en.dart';
import 'package:barom_me_app/screens/auth/login_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l10n = AppLocalizationsEn();
  final req = RequestOptions(path: '/login');

  DioException withStatus(int code) => DioException(
        requestOptions: req,
        response: Response(requestOptions: req, statusCode: code, data: {'message': 'X'}),
      );

  test('server not reachable → check your connection', () {
    final e = DioException(requestOptions: req, type: DioExceptionType.connectionError);
    expect(loginErrorMessage(l10n, e), l10n.checkConnectionTryAgain);
  });

  test('wrong password → wrong email or password', () {
    expect(loginErrorMessage(l10n, withStatus(401)), l10n.wrongEmailOrPassword);
  });

  test('too many tries → wait', () {
    expect(loginErrorMessage(l10n, withStatus(429)), l10n.tooManyAttemptsTryLater);
  });

  test('server error → no raw Dio text', () {
    final msg = loginErrorMessage(l10n, withStatus(500));
    expect(msg, isNot(contains('DioException')));
    expect(msg, contains(l10n.somethingWentWrong));
  });
}
