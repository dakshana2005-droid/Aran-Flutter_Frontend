import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/aran/authentication/repositories/auth_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryStorage implements SecureStorageBackend {
  final Map<String, String> data = {};
  bool failWrites = false;

  @override
  Future<void> delete({required String key}) async => data.remove(key);

  @override
  Future<String?> read({required String key}) async => data[key];

  @override
  Future<void> write({required String key, required String value}) async {
    if (failWrites) throw StateError('Keystore error');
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
  late _InMemoryStorage backend;
  late DateTime fakeNow;

  setUp(() {
    config = AppConfig.resolve(
      environment: AppEnvironment.development,
      apiBaseUrlOverride: 'https://localhost:7193',
    );
    backend = _InMemoryStorage();
    fakeNow = DateTime.utc(2026, 12, 2, 12, 0, 0);
  });

  (AuthSessionService, ApiClient) buildStack({
    required Future<ResponseBody> Function(RequestOptions options) handler,
    bool isWeb = false,
  }) {
    final storage = SecureStorageService(
      backend: backend,
      isWebOverride: isWeb,
    );
    final session = AuthSessionService(
      secureStorage: storage,
      nowUtc: () => fakeNow,
    );
    final client = ApiClient(
      config: config,
      accessTokenProvider: session.getValidAccessToken,
      onRefreshToken: session.refreshSession,
      onSessionInvalidated: session.handleSessionInvalidated,
    );
    client.setHttpClientAdapter(_MockAdapter(handler));
    session.attachRepository(AuthRepository(apiClient: client));
    return (session, client);
  }

  group('AuthSessionService', () {
    test('login establishes authenticated session, persists refresh token, and fetches profile', () async {
      final (session, _) = buildStack(
        handler: (options) async {
          if (options.path == '/auth/login') {
            return _json({
              'userId': 'u-1',
              'accessToken': 'jwt-1',
              'tokenType': 'Bearer',
              'expiresAtUtc': '2026-12-02T12:15:00Z',
              'roles': ['normal_user', 'service_provider'],
              'refreshToken': 'mobile.r1',
              'absoluteExpiresAtUtc': '2027-01-01T12:00:00Z',
            }, 200);
          }
          if (options.path == '/profiles/me') {
            return _json({
              'displayName': 'Amal Perera',
              'profileImageUrl': null,
              'createdAt': '2026-12-01T00:00:00Z',
              'updatedAt': '2026-12-02T00:00:00Z',
            }, 200);
          }
          return _json({}, 404);
        },
      );

      final state = await session.login(
        email: 'amal@example.com',
        password: 'Password123',
      );

      expect(state.isAuthenticated, isTrue);
      expect(state.userId, 'u-1');
      expect(state.roles, ['normal_user', 'service_provider']);
      expect(state.profile?.displayName, 'Amal Perera');
      expect(session.currentAccessToken, 'jwt-1');
      expect(backend.data[SecureStorageService.refreshTokenKey], 'mobile.r1');
    });

    test('profile retrieval failure (503) does not invalidate authenticated login', () async {
      final (session, _) = buildStack(
        handler: (options) async {
          if (options.path == '/auth/login') {
            return _json({
              'userId': 'u-1',
              'accessToken': 'jwt-1',
              'tokenType': 'Bearer',
              'expiresAtUtc': '2026-12-02T12:15:00Z',
              'roles': ['normal_user'],
              'refreshToken': 'mobile.r1',
              'absoluteExpiresAtUtc': '2027-01-01T12:00:00Z',
            }, 200);
          }
          return _json({'title': 'Profiles unavailable'}, 503);
        },
      );

      final state = await session.login(
        email: 'amal@example.com',
        password: 'Password123',
      );

      expect(state.isAuthenticated, isTrue);
      expect(state.profile, isNull);
    });

    test('login fails closed if secure storage persistence fails on native', () async {
      backend.failWrites = true;
      final (session, _) = buildStack(
        handler: (options) async => _json({
          'userId': 'u-1',
          'accessToken': 'jwt-1',
          'tokenType': 'Bearer',
          'expiresAtUtc': '2026-12-02T12:15:00Z',
          'roles': ['normal_user'],
          'refreshToken': 'mobile.r1',
          'absoluteExpiresAtUtc': '2027-01-01T12:00:00Z',
        }, 200),
      );

      final state = await session.login(
        email: 'amal@example.com',
        password: 'Password123',
      );

      expect(state.status, AuthStatus.unauthenticated);
      expect(session.currentAccessToken, isNull);
    });

    test('Web login keeps tokens in memory only and restoreSession fails closed on reload', () async {
      final (session, _) = buildStack(
        isWeb: true,
        handler: (options) async {
          if (options.path == '/auth/login') {
            return _json({
              'userId': 'u-web',
              'accessToken': 'jwt-web',
              'tokenType': 'Bearer',
              'expiresAtUtc': '2026-12-02T12:15:00Z',
              'roles': ['normal_user'],
              'refreshToken': 'mobile.web-r1',
              'absoluteExpiresAtUtc': '2027-01-01T12:00:00Z',
            }, 200);
          }
          return _json({
            'displayName': 'Web User',
            'profileImageUrl': null,
            'createdAt': '2026-12-01T00:00:00Z',
            'updatedAt': '2026-12-02T00:00:00Z',
          }, 200);
        },
      );

      final state = await session.login(
        email: 'web@example.com',
        password: 'Password123',
      );
      expect(state.isAuthenticated, isTrue);
      expect(backend.data, isEmpty);

      // Simulate browser reload with new AuthSessionService instance.
      final (reloadedSession, _) = buildStack(
        isWeb: true,
        handler: (_) async => _json({}, 500),
      );
      final restored = await reloadedSession.restoreSession();
      expect(restored.status, AuthStatus.unauthenticated);
    });

    test('startup restoreSession rotates refresh token, handles expired/invalid/network failure', () async {
      // 1. Valid stored session -> rotates token and restores
      final storage = SecureStorageService(
        backend: backend,
        isWebOverride: false,
      );
      await storage.saveSessionCredentials(
        refreshToken: 'mobile.r1',
        metadata: StoredSessionMetadata(
          userId: 'u-1',
          absoluteExpiresAtUtc: DateTime.utc(2027, 1, 1),
        ),
      );

      final (session1, _) = buildStack(
        handler: (options) async {
          if (options.path == '/auth/refresh') {
            return _json({
              'userId': 'u-1',
              'accessToken': 'jwt-2',
              'tokenType': 'Bearer',
              'expiresAtUtc': '2026-12-02T12:15:00Z',
              'roles': ['normal_user'],
              'refreshToken': 'mobile.r2',
              'absoluteExpiresAtUtc': '2027-01-01T12:00:00Z',
            }, 200);
          }
          return _json({
            'displayName': 'Restored User',
            'profileImageUrl': null,
            'createdAt': '2026-12-01T00:00:00Z',
            'updatedAt': '2026-12-02T00:00:00Z',
          }, 200);
        },
      );

      final restored = await session1.restoreSession();
      expect(restored.isAuthenticated, isTrue);
      expect(backend.data[SecureStorageService.refreshTokenKey], 'mobile.r2');

      // 2. Expired absolute session -> clears storage without calling backend
      var calledRefresh = false;
      await storage.saveSessionCredentials(
        refreshToken: 'mobile.expired',
        metadata: StoredSessionMetadata(
          userId: 'u-1',
          absoluteExpiresAtUtc: fakeNow.subtract(const Duration(seconds: 1)),
        ),
      );
      final (session2, _) = buildStack(
        handler: (options) async {
          calledRefresh = true;
          return _json({}, 500);
        },
      );
      final expiredState = await session2.restoreSession();
      expect(expiredState.status, AuthStatus.unauthenticated);
      expect(calledRefresh, isFalse);
      expect(backend.data, isEmpty);

      // 3. Invalid refresh token (401) -> clears storage
      await storage.saveSessionCredentials(refreshToken: 'mobile.revoked');
      final (session3, _) = buildStack(
        handler: (_) async => _json({'message': 'Invalid session'}, 401),
      );
      final invalidState = await session3.restoreSession();
      expect(invalidState.status, AuthStatus.unauthenticated);
      expect(backend.data, isEmpty);

      // 4. Temporary network error (503) -> sessionTemporarilyUnavailable, never authenticated
      await storage.saveSessionCredentials(refreshToken: 'mobile.r3');
      final (session4, _) = buildStack(
        handler: (_) async => _json({'message': 'Unavailable'}, 503),
      );
      final unavailableState = await session4.restoreSession();
      expect(unavailableState.status, AuthStatus.sessionTemporarilyUnavailable);
      expect(unavailableState.isAuthenticated, isFalse);
    });

    test('concurrent requests share single-flight refresh and logout prevents stale restoration', () async {
      var refreshCalls = 0;
      final refreshCompleter = Completer<ResponseBody>();

      final (session, client) = buildStack(
        handler: (options) async {
          if (options.path == '/auth/login') {
            return _json({
              'userId': 'u-1',
              'accessToken': 'jwt-1',
              'tokenType': 'Bearer',
              'expiresAtUtc': '2026-12-02T12:15:00Z',
              'roles': ['normal_user'],
              'refreshToken': 'mobile.r1',
              'absoluteExpiresAtUtc': '2027-01-01T12:00:00Z',
            }, 200);
          }
          if (options.path == '/auth/refresh') {
            refreshCalls++;
            return refreshCompleter.future;
          }
          if (options.path == '/auth/logout') {
            return ResponseBody.fromString('', 204);
          }
          return _json({
            'displayName': 'Amal',
            'profileImageUrl': null,
            'createdAt': '2026-12-01T00:00:00Z',
            'updatedAt': '2026-12-02T00:00:00Z',
          }, 200);
        },
      );

      await session.login(email: 'a@b.com', password: 'Password123');

      // Advance clock within 30s proactive refresh skew.
      fakeNow = DateTime.utc(2026, 12, 2, 12, 14, 40);

      final futureA = session.getValidAccessToken();
      final futureB = session.getValidAccessToken();

      // Trigger logout while refresh is still in flight.
      final logoutFuture = session.logout();

      refreshCompleter.complete(
        _json({
          'userId': 'u-1',
          'accessToken': 'jwt-stale',
          'tokenType': 'Bearer',
          'expiresAtUtc': '2026-12-02T12:30:00Z',
          'roles': ['normal_user'],
          'refreshToken': 'mobile.r-stale',
          'absoluteExpiresAtUtc': '2027-01-01T12:00:00Z',
        }, 200),
      );

      final results = await Future.wait([futureA, futureB]);
      final remoteConfirmed = await logoutFuture;

      expect(refreshCalls, 1);
      expect(results, [null, null]);
      expect(remoteConfirmed, isTrue);
      expect(session.state.status, AuthStatus.unauthenticated);
      expect(session.currentAccessToken, isNull);
      expect(backend.data, isEmpty);
      expect(client, isNotNull);
    });

    test('logout clears local state even when server is unreachable', () async {
      final (session, _) = buildStack(
        handler: (options) async {
          if (options.path == '/auth/login') {
            return _json({
              'userId': 'u-1',
              'accessToken': 'jwt-1',
              'tokenType': 'Bearer',
              'expiresAtUtc': '2026-12-02T12:15:00Z',
              'roles': ['normal_user'],
              'refreshToken': 'mobile.r1',
              'absoluteExpiresAtUtc': '2027-01-01T12:00:00Z',
            }, 200);
          }
          if (options.path == '/auth/logout') {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
            );
          }
          return _json({
            'displayName': 'Amal',
            'profileImageUrl': null,
            'createdAt': '2026-12-01T00:00:00Z',
            'updatedAt': '2026-12-02T00:00:00Z',
          }, 200);
        },
      );

      await session.login(email: 'a@b.com', password: 'Password123');
      final remoteConfirmed = await session.logout();

      expect(remoteConfirmed, isFalse);
      expect(session.state.status, AuthStatus.unauthenticated);
      expect(session.state.remoteLogoutConfirmed, isFalse);
      expect(session.currentAccessToken, isNull);
      expect(backend.data, isEmpty);
    });

    test('getValidAccessToken enforces absoluteExpiresAtUtc (including equality) without refreshing', () async {
      var refreshCalls = 0;
      var notifications = 0;
      final (session, _) = buildStack(
        handler: (options) async {
          if (options.path == '/auth/login') {
            return _json({
              'userId': 'u-1',
              'accessToken': 'jwt-1',
              'tokenType': 'Bearer',
              'expiresAtUtc': '2026-12-02T12:15:00Z',
              'roles': ['normal_user', 'service_provider'],
              'refreshToken': 'mobile.r1',
              'absoluteExpiresAtUtc': '2026-12-02T12:10:00Z',
            }, 200);
          }
          if (options.path == '/auth/refresh') {
            refreshCalls++;
          }
          return _json({
            'displayName': 'Amal',
            'profileImageUrl': null,
            'createdAt': '2026-12-01T00:00:00Z',
            'updatedAt': '2026-12-02T00:00:00Z',
          }, 200);
        },
      );
      session.addListener(() => notifications++);

      await session.login(email: 'a@b.com', password: 'Password123');
      expect(await session.getValidAccessToken(), 'jwt-1');

      // Advance clock to exact absoluteExpiresAtUtc while access token would otherwise still be valid.
      fakeNow = DateTime.utc(2026, 12, 2, 12, 10, 0);
      final beforeNotifications = notifications;
      final tokenAtBoundary = await session.getValidAccessToken();

      expect(tokenAtBoundary, isNull);
      expect(refreshCalls, 0);
      expect(session.state.status, AuthStatus.unauthenticated);
      expect(session.state.roles, isEmpty);
      expect(session.currentAccessToken, isNull);
      expect(backend.data, isEmpty);
      expect(notifications, greaterThan(beforeNotifications));
    });

    test('logout with expired access token does not refresh and preserves unrelated storage keys', () async {
      backend.data['unrelated_app_setting'] = 'keep-me';
      var refreshCalls = 0;
      String? capturedAuthHeader;

      final (session, _) = buildStack(
        handler: (options) async {
          if (options.path == '/auth/login') {
            return _json({
              'userId': 'u-1',
              'accessToken': 'jwt-expired',
              'tokenType': 'Bearer',
              'expiresAtUtc': '2026-12-02T12:15:00Z',
              'roles': ['normal_user'],
              'refreshToken': 'mobile.r1',
              'absoluteExpiresAtUtc': '2027-01-01T12:00:00Z',
            }, 200);
          }
          if (options.path == '/auth/refresh') {
            refreshCalls++;
            return _json({}, 500);
          }
          if (options.path == '/auth/logout') {
            capturedAuthHeader = options.headers['Authorization'] as String?;
            return ResponseBody.fromString('', 401);
          }
          return _json({
            'displayName': 'Amal',
            'profileImageUrl': null,
            'createdAt': '2026-12-01T00:00:00Z',
            'updatedAt': '2026-12-02T00:00:00Z',
          }, 200);
        },
      );

      await session.login(email: 'a@b.com', password: 'Password123');
      // Advance clock past accessToken expiry before calling logout.
      fakeNow = DateTime.utc(2026, 12, 2, 12, 20, 0);

      final remoteConfirmed = await session.logout();

      expect(capturedAuthHeader, 'Bearer jwt-expired');
      expect(refreshCalls, 0);
      expect(remoteConfirmed, isFalse);
      expect(session.state.remoteLogoutConfirmed, isFalse);
      expect(session.state.status, AuthStatus.unauthenticated);
      expect(backend.data.containsKey(SecureStorageService.refreshTokenKey), isFalse);
      expect(backend.data['unrelated_app_setting'], 'keep-me');
    });
  });
}
