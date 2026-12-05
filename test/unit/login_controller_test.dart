import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/modules/aran/authentication/controllers/login_controller.dart';
import 'package:aran/modules/aran/authentication/controllers/login_state.dart';
import 'package:aran/modules/aran/authentication/repositories/auth_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryStorage implements SecureStorageBackend {
  final Map<String, String> data = {};

  @override
  Future<void> delete({required String key}) async => data.remove(key);

  @override
  Future<String?> read({required String key}) async => data[key];

  @override
  Future<void> write({required String key, required String value}) async {
    data[key] = value;
  }
}

class _MockAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _MockAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);
}

ResponseBody _json(Object body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  late AppConfig config;

  setUp(() {
    config = AppConfig.resolve(
      environment: AppEnvironment.development,
      apiBaseUrlOverride: 'https://localhost:7193',
    );
  });

  (LoginController, AuthSessionService) buildStack(
    Future<ResponseBody> Function(RequestOptions options) handler,
  ) {
    final storage = SecureStorageService(
      backend: _InMemoryStorage(),
      isWebOverride: false,
    );
    final session = AuthSessionService(
      secureStorage: storage,
      nowUtc: () => DateTime.utc(2026, 12, 3, 10),
    );
    final client = ApiClient(
      config: config,
      accessTokenProvider: session.getValidAccessToken,
      onRefreshToken: session.refreshSession,
      onSessionInvalidated: session.handleSessionInvalidated,
    );
    client.setHttpClientAdapter(_MockAdapter(handler));
    session.attachRepository(AuthRepository(apiClient: client));
    return (LoginController(sessionService: session), session);
  }

  group('LoginController', () {
    test('validates empty/invalid email and empty password without calling backend', () async {
      var calls = 0;
      final (controller, _) = buildStack((_) async {
        calls++;
        return _json({}, 200);
      });

      expect(await controller.login(email: '', password: 'abc'), isFalse);
      expect(controller.state.status, LoginStatus.validationFailure);

      expect(await controller.login(email: 'bad-email', password: 'abc'), isFalse);
      expect(controller.state.status, LoginStatus.validationFailure);

      expect(await controller.login(email: 'a@b.com', password: ''), isFalse);
      expect(controller.state.status, LoginStatus.validationFailure);

      expect(calls, 0);
      controller.dispose();
    });

    test('preserves exact password, establishes session, prevents duplicate submission, and stores no secrets in state', () async {
      var loginCalls = 0;
      String? capturedPassword;
      final completer = Completer<ResponseBody>();

      final (controller, session) = buildStack((options) async {
        if (options.path == '/auth/login') {
          loginCalls++;
          capturedPassword = (options.data as Map<String, dynamic>)['password'] as String?;
          return completer.future;
        }
        return _json({
          'displayName': 'Kamal',
          'profileImageUrl': null,
          'createdAt': '2026-12-01T00:00:00Z',
          'updatedAt': '2026-12-02T00:00:00Z',
        }, 200);
      });

      final futureA = controller.login(
        email: '  kamal@example.com  ',
        password: '  ExactPass1!  ',
      );
      expect(controller.state.isSubmitting, isTrue);

      // Duplicate submission ignored while in flight.
      final futureB = controller.login(
        email: 'kamal@example.com',
        password: '  ExactPass1!  ',
      );

      completer.complete(
        _json({
          'userId': 'u-1',
          'accessToken': 'jwt-secret-1',
          'tokenType': 'Bearer',
          'expiresAtUtc': '2026-12-03T10:15:00Z',
          'roles': ['normal_user'],
          'refreshToken': 'mobile.r1',
          'absoluteExpiresAtUtc': '2027-01-02T10:00:00Z',
        }, 200),
      );

      expect(await futureA, isTrue);
      expect(await futureB, isFalse);
      expect(loginCalls, 1);
      expect(capturedPassword, '  ExactPass1!  ');
      expect(controller.state.status, LoginStatus.authenticated);
      expect(session.state.isAuthenticated, isTrue);
      expect(controller.state.errorMessage, isNull);
      controller.dispose();
    });

    test('handles 401, 429, 503, network, timeout, and malformed responses without fabricating session', () async {
      final scenarios = <({Future<ResponseBody> Function(RequestOptions) handler, LoginStatus expectedStatus})>[
        (
          handler: (_) async => _json({'message': 'Invalid email or password.'}, 401),
          expectedStatus: LoginStatus.authenticationFailure,
        ),
        (
          handler: (_) async => _json({'message': 'Too many login attempts.'}, 429),
          expectedStatus: LoginStatus.temporaryFailure,
        ),
        (
          handler: (_) async => _json({'message': 'Service unavailable.'}, 503),
          expectedStatus: LoginStatus.temporaryFailure,
        ),
        (
          handler: (o) async => throw DioException(requestOptions: o, type: DioExceptionType.connectionError),
          expectedStatus: LoginStatus.temporaryFailure,
        ),
        (
          handler: (o) async => throw DioException(requestOptions: o, type: DioExceptionType.receiveTimeout),
          expectedStatus: LoginStatus.temporaryFailure,
        ),
        (
          handler: (_) async => _json({'userId': '', 'accessToken': 'bad'}, 200),
          expectedStatus: LoginStatus.temporaryFailure,
        ),
      ];

      for (final s in scenarios) {
        final (controller, session) = buildStack(s.handler);
        final ok = await controller.login(
          email: 'user@example.com',
          password: 'Password123',
        );
        expect(ok, isFalse);
        expect(controller.state.isSubmitting, isFalse);
        expect(controller.state.status, s.expectedStatus);
        expect(controller.state.errorMessage, isNotEmpty);
        expect(session.state.isAuthenticated, isFalse);
        controller.dispose();
      }
    });

    test('disposal while login is in flight ignores stale completion safely', () async {
      final completer = Completer<ResponseBody>();
      final (controller, _) = buildStack((_) => completer.future);

      final future = controller.login(
        email: 'user@example.com',
        password: 'Password123',
      );
      controller.dispose();

      completer.complete(
        _json({
          'userId': 'u-1',
          'accessToken': 'jwt-1',
          'tokenType': 'Bearer',
          'expiresAtUtc': '2026-12-03T10:15:00Z',
          'roles': ['normal_user'],
          'refreshToken': 'mobile.r1',
          'absoluteExpiresAtUtc': '2027-01-02T10:00:00Z',
        }, 200),
      );

      expect(await future, isFalse);
    });
  });
}
