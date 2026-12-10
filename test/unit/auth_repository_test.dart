import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/core/errors/app_exception.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/modules/aran/authentication/models/registration_models.dart';
import 'package:aran/modules/aran/authentication/repositories/auth_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Handler = Future<ResponseBody> Function(RequestOptions options);

class _MockAdapter implements HttpClientAdapter {
  final _Handler handler;
  _MockAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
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

  group('AuthRepository', () {
    test('login calls anonymous POST /api/auth/login and decodes LoginResponse', () async {
      RequestOptions? captured;
      final client = ApiClient(
        config: config,
        accessTokenProvider: () => 'should-not-be-sent',
      );
      client.setHttpClientAdapter(
        _MockAdapter((options) async {
          captured = options;
          return _json({
            'userId': 'user-1',
            'accessToken': 'jwt-1',
            'tokenType': 'Bearer',
            'expiresAtUtc': '2026-12-02T12:15:00Z',
            'roles': ['normal_user'],
            'refreshToken': 'mobile.ref-1',
            'absoluteExpiresAtUtc': '2027-01-01T12:00:00Z',
          }, 200);
        }),
      );

      final repo = AuthRepository(apiClient: client);
      final res = await repo.login(
        email: 'user@example.com',
        password: 'Password123',
      );

      expect(captured?.uri.toString(), 'https://localhost:7193/api/auth/login');
      expect(captured?.headers.containsKey('Authorization'), isFalse);
      expect(res.userId, 'user-1');
      expect(res.roles, ['normal_user']);
    });

    test('refresh rejects response missing rotated refreshToken', () async {
      final client = ApiClient(config: config);
      client.setHttpClientAdapter(
        _MockAdapter((options) async {
          return _json({
            'userId': 'user-1',
            'accessToken': 'jwt-2',
            'tokenType': 'Bearer',
            'expiresAtUtc': '2026-12-02T12:15:00Z',
            'roles': ['normal_user'],
          }, 200);
        }),
      );

      final repo = AuthRepository(apiClient: client);
      await expectLater(
        repo.refresh(refreshToken: 'mobile.ref-1'),
        throwsA(isA<MalformedResponseException>()),
      );
    });

    test('logout sends Bearer token and handles 204 No Content', () async {
      RequestOptions? captured;
      final client = ApiClient(
        config: config,
        accessTokenProvider: () => 'jwt-active',
      );
      client.setHttpClientAdapter(
        _MockAdapter((options) async {
          captured = options;
          return ResponseBody.fromString('', 204);
        }),
      );

      final repo = AuthRepository(apiClient: client);
      await repo.logout();

      expect(captured?.uri.toString(), 'https://localhost:7193/api/auth/logout');
      expect(captured?.headers['Authorization'], 'Bearer jwt-active');
      expect(captured?.data, isNull);
    });

    test('getMyProfile calls authenticated GET /api/profiles/me', () async {
      RequestOptions? captured;
      final client = ApiClient(
        config: config,
        accessTokenProvider: () => 'jwt-active',
      );
      client.setHttpClientAdapter(
        _MockAdapter((options) async {
          captured = options;
          return _json({
            'displayName': 'Nimal Silva',
            'profileImageUrl': 'https://cdn.example.com/avatar.png',
            'createdAt': '2026-12-01T08:00:00Z',
            'updatedAt': '2026-12-02T08:00:00Z',
          }, 200);
        }),
      );

      final repo = AuthRepository(apiClient: client);
      final profile = await repo.getMyProfile();

      expect(captured?.uri.toString(), 'https://localhost:7193/api/profiles/me');
      expect(captured?.headers['Authorization'], 'Bearer jwt-active');
      expect(profile.displayName, 'Nimal Silva');
      expect(profile.profileImageUrl, 'https://cdn.example.com/avatar.png');
    });

    test('register posts normal_user to POST /api/auth/register (201) without refresh on 401', () async {
      RequestOptions? captured;
      var refreshCalls = 0;
      final client = ApiClient(
        config: config,
        onRefreshToken: () async {
          refreshCalls++;
          return 'jwt';
        },
      );
      client.setHttpClientAdapter(
        _MockAdapter((options) async {
          captured = options;
          return _json({
            'userId': 'user-reg-1',
            'role': 'normal_user',
            'accountStatus': 'pending',
            'verificationRequired': true,
          }, 201);
        }),
      );

      final repo = AuthRepository(apiClient: client);
      final res = await repo.register(
        request: const RegisterRequest(
          email: 'kamal@example.com',
          password: 'Password123',
          displayName: 'Kamal Perera',
          mobileNumber: '+94771234567',
          acceptTerms: true,
          acceptPrivacy: true,
        ),
      );

      expect(captured?.method, 'POST');
      expect(captured?.uri.toString(), 'https://localhost:7193/api/auth/register');
      expect(captured?.headers.containsKey('Authorization'), isFalse);
      expect(res.userId, 'user-reg-1');
      expect(res.role, 'normal_user');
      expect(res.verificationRequired, isTrue);
      expect(refreshCalls, 0);
    });

    test('verifyRegistrationOtp and resendRegistrationOtp handle 200, 202, 400, and 429', () async {
      var mode = 'verify_ok';
      final client = ApiClient(config: config);
      client.setHttpClientAdapter(
        _MockAdapter((options) async {
          if (options.path == '/auth/register/verify-otp') {
            if (mode == 'verify_ok') {
              return _json({
                'message': 'Email verified. You can now log in if your account is approved.',
              }, 200);
            }
            return _json({
              'message': 'The registration code is invalid or expired.',
            }, 400);
          }
          if (options.path == '/auth/register/resend-otp') {
            if (mode == 'resend_ok') {
              return _json({
                'message': 'If the address is eligible, a registration code will be sent.',
              }, 202);
            }
            return ResponseBody.fromString(
              jsonEncode({'message': 'Too many requests.'}),
              429,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
                'retry-after': ['60'],
              },
            );
          }
          return _json({}, 404);
        }),
      );

      final repo = AuthRepository(apiClient: client);
      final ok = await repo.verifyRegistrationOtp(
        request: const RegistrationOtpVerifyRequest(
          email: 'kamal@example.com',
          otp: '123456',
        ),
      );
      expect(ok.message, contains('Email verified'));

      mode = 'verify_bad';
      await expectLater(
        repo.verifyRegistrationOtp(
          request: const RegistrationOtpVerifyRequest(
            email: 'kamal@example.com',
            otp: '000000',
          ),
        ),
        throwsA(isA<ValidationException>()),
      );

      mode = 'resend_ok';
      final resend = await repo.resendRegistrationOtp(
        request: const RegistrationOtpResendRequest(email: 'kamal@example.com'),
      );
      expect(resend.message, contains('If the address is eligible'));

      mode = 'resend_429';
      await expectLater(
        repo.resendRegistrationOtp(
          request: const RegistrationOtpResendRequest(email: 'kamal@example.com'),
        ),
        throwsA(isA<RateLimitException>()),
      );
    });
  });
}
