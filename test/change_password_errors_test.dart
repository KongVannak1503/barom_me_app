import 'dart:convert';
import 'dart:typed_data';

import 'package:barom_me_app/l10n/app_localizations.dart';
import 'package:barom_me_app/screens/settings/change_password_screen.dart';
import 'package:barom_me_app/services/barom_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers every request with a fixed status and JSON body, and remembers the request.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.status, this.body);

  final int status;
  final Map<String, dynamic> body;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    lastRequest = options;
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

DioException _error(int status, Map<String, dynamic> body) {
  final options = RequestOptions(path: '/change-password');
  return DioException.badResponse(
    statusCode: status,
    requestOptions: options,
    response: Response(requestOptions: options, statusCode: status, data: body),
  );
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('changePasswordErrorMessage', () {
    test('a server without the endpoint (404) is not "Something went wrong"', () {
      final message = changePasswordErrorMessage(
        _error(404, {'message': 'The route api/v1/change-password could not be found.'}),
        l10n,
      );
      expect(message, l10n.changePasswordUnavailable);
      expect(message, isNot(l10n.somethingWentWrong));
    });

    test('wrong current password', () {
      expect(
        changePasswordErrorMessage(
          _error(422, {
            'message': 'CURRENT_PASSWORD_INCORRECT',
            'errors': {'current_password': ['CURRENT_PASSWORD_INCORRECT']},
          }),
          l10n,
        ),
        l10n.currentPasswordIncorrect,
      );
    });

    test('known password rules are translated', () {
      String forPassword(String text) => changePasswordErrorMessage(
            _error(422, {
              'message': text,
              'errors': {'password': [text]},
            }),
            l10n,
          );
      expect(forPassword('The password field confirmation does not match.'), l10n.passwordsDoNotMatch);
      expect(forPassword('The password field and current password must be different.'), l10n.passwordMustBeDifferent);
      expect(forPassword('The password field must be at least 8 characters.'), l10n.passwordTooShort);
    });

    test('any other validation error shows the server message', () {
      expect(
        changePasswordErrorMessage(
          _error(422, {
            'message': 'The password field must contain at least one symbol.',
            'errors': {'password': ['The password field must contain at least one symbol.']},
          }),
          l10n,
        ),
        'The password field must contain at least one symbol.',
      );
      expect(
        changePasswordErrorMessage(_error(422, {'message': 'Account is locked.'}), l10n),
        'Account is locked.',
      );
    });

    test('too many attempts and no connection', () {
      expect(changePasswordErrorMessage(_error(429, {'message': 'Too Many Attempts.'}), l10n), l10n.tooManyAttemptsTryLater);
      expect(
        changePasswordErrorMessage(
          DioException.connectionError(requestOptions: RequestOptions(path: '/change-password'), reason: 'offline'),
          l10n,
        ),
        l10n.checkConnectionTryAgain,
      );
    });
  });

  group('ChangePasswordScreen with the server', () {
    late Dio dio;
    late HttpClientAdapter originalAdapter;
    late List<Interceptor> originalInterceptors;

    setUp(() {
      dio = BaromApi().dio;
      originalAdapter = dio.httpClientAdapter;
      originalInterceptors = List.of(dio.interceptors);
      dio.interceptors.clear(); // the auth interceptor needs secure storage (a platform plugin)
    });

    tearDown(() {
      dio.httpClientAdapter = originalAdapter;
      dio.interceptors
        ..clear()
        ..addAll(originalInterceptors);
    });

    Future<void> submit(WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChangePasswordScreen(),
      ));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'old-pass-123');
      await tester.enterText(fields.at(1), 'new-pass-456');
      await tester.enterText(fields.at(2), 'new-pass-456');
      await tester.tap(find.byType(ElevatedButton));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
    }

    testWidgets('sends the fields the backend validates', (tester) async {
      final adapter = _FakeAdapter(422, {
        'message': 'CURRENT_PASSWORD_INCORRECT',
        'errors': {'current_password': ['CURRENT_PASSWORD_INCORRECT']},
      });
      dio.httpClientAdapter = adapter;

      await submit(tester);

      expect(adapter.lastRequest?.method, 'POST');
      expect(adapter.lastRequest?.path, '/change-password');
      expect(adapter.lastRequest?.data, {
        'current_password': 'old-pass-123',
        'password': 'new-pass-456',
        'password_confirmation': 'new-pass-456',
      });
      expect(find.text(l10n.currentPasswordIncorrect), findsOneWidget);
    });

    testWidgets('a backend without the endpoint does not say "Something went wrong"', (tester) async {
      dio.httpClientAdapter = _FakeAdapter(404, {'message': 'The route api/v1/change-password could not be found.'});

      await submit(tester);

      expect(find.text(l10n.changePasswordUnavailable), findsOneWidget);
      expect(find.text(l10n.somethingWentWrong), findsNothing);
    });
  });
}
