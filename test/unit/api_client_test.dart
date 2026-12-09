import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/core/errors/app_exception.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _AdapterHandler = Future<ResponseBody> Function(
  RequestOptions options,
  Stream<Uint8List>? requestStream,
  Future<void>? cancelFuture,
);

class _MockHttpClientAdapter implements HttpClientAdapter {
  final _AdapterHandler handler;

  _MockHttpClientAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options, requestStream, cancelFuture);
  }
}

ResponseBody _jsonBody(Object body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

ResponseBody _emptyBody(int statusCode) {
  return ResponseBody.fromString('', statusCode);
}

void main() {
  late AppConfig devConfig;

  setUp(() {
    devConfig = AppConfig.resolve(
      environment: AppEnvironment.development,
      apiBaseUrlOverride: 'https://localhost:7193',
      enableSanitizedHttpLogging: true,
    );
  });

  group('ApiClient', () {
    test('sends authenticated multipart data with a matching boundary', () async {
      final client = ApiClient(
        config: devConfig,
        accessTokenProvider: () => 'test-token',
      );
      String? contentType;
      String? authorization;
      String? cacheControl;
      List<int>? body;
      client.setHttpClientAdapter(
        _MockHttpClientAdapter((options, stream, _) async {
          contentType = options.headers[Headers.contentTypeHeader] as String?;
          authorization = options.headers['Authorization'] as String?;
          cacheControl = options.headers['Cache-Control'] as String?;
          body = await stream!.expand((chunk) => chunk).toList();
          return _jsonBody({'status': 'Draft'}, 200);
        }),
      );
      final data = FormData.fromMap({
        'file': MultipartFile.fromBytes([1, 2, 3], filename: 'synthetic.png'),
      });

      await client.put<Map<String, dynamic>>(
        '/role-applications/example/identity/front',
        data: data,
      );

      expect(contentType, 'multipart/form-data; boundary=${data.boundary}');
      expect(authorization, 'Bearer test-token');
      expect(cacheControl, 'no-store');
      expect(latin1.decode(body!), contains('--${data.boundary}'));
    });

    test('constructs JSON requests, normalizes /api prefix, and omits Authorization on anonymous routes', () async {
      RequestOptions? captured;
      final client = ApiClient(
        config: devConfig,
        accessTokenProvider: () => 'secret-access-token',
      );
      client.setHttpClientAdapter(
        _MockHttpClientAdapter((options, _, _) async {
          captured = options;
          return _jsonBody({'userId': 'u-1', 'role': 'normal_user'}, 201);
        }),
      );

      final response = await client.post<Map<String, dynamic>>(
        '/api/auth/register',
        data: {'email': 'user@example.com', 'password': 'MyLongPassword12'},
        requiresAuth: false,
      );

      expect(response.statusCode, 201);
      expect(response.data?['userId'], 'u-1');
      expect(
        captured?.uri.toString(),
        'https://localhost:7193/api/auth/register',
      );
      expect(captured?.headers.containsKey('Authorization'), isFalse);
      expect(captured?.headers['Cache-Control'], 'no-store');
    });

    test('attaches Bearer token on authenticated GET/PUT/PATCH/DELETE and handles 204', () async {
      final seenMethods = <String>[];
      final seenAuth = <String?>[];

      final client = ApiClient(
        config: devConfig,
        accessTokenProvider: () => 'jwt-abc',
      );
      client.setHttpClientAdapter(
        _MockHttpClientAdapter((options, _, _) async {
          seenMethods.add(options.method);
          seenAuth.add(options.headers['Authorization'] as String?);
          if (options.method == 'DELETE') {
            return _emptyBody(204);
          }
          return _jsonBody({'displayName': 'Amal'}, 200);
        }),
      );

      final getRes = await client.get<Map<String, dynamic>>(
        '/profiles/me',
        requiresAuth: true,
      );
      await client.put<Map<String, dynamic>>(
        '/profiles/me',
        data: {'displayName': 'Amal'},
      );
      await client.patch<Map<String, dynamic>>(
        '/profiles/me/image',
        data: {'profileImageUrl': null},
      );
      final delRes = await client.delete<void>('/role-applications/1');

      expect(getRes.data?['displayName'], 'Amal');
      expect(delRes.isEmpty, isTrue);
      expect(delRes.statusCode, 204);
      expect(seenMethods, ['GET', 'PUT', 'PATCH', 'DELETE']);
      expect(seenAuth, everyElement('Bearer jwt-abc'));
    });

    test('preserves explicit Guest authorization headers on anonymous guest routes', () async {
      String? authorization;
      final client = ApiClient(
        config: devConfig,
        accessTokenProvider: () => 'must-not-replace-guest-token',
      );
      client.setHttpClientAdapter(
        _MockHttpClientAdapter((options, _, _) async {
          authorization = options.headers['Authorization'] as String?;
          return _jsonBody({'guestId': 'g-1'}, 200);
        }),
      );

      await client.get<Map<String, dynamic>>(
        '/guests/me',
        headers: const {'Authorization': 'Guest guest.test-token'},
        requiresAuth: false,
      );

      expect(authorization, 'Guest guest.test-token');
    });

    test('coordinates concurrent 401 responses with a single-flight refresh and retries once', () async {
      var activeToken = 'expired-token';
      var refreshCalls = 0;

      final client = ApiClient(
        config: devConfig,
        accessTokenProvider: () => activeToken,
        onRefreshToken: () async {
          refreshCalls++;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          activeToken = 'fresh-token';
          return activeToken;
        },
      );

      client.setHttpClientAdapter(
        _MockHttpClientAdapter((options, _, _) async {
          if (options.headers['Authorization'] == 'Bearer fresh-token') {
            return _jsonBody({'ok': true, 'path': options.path}, 200);
          }
          return _jsonBody({'message': 'Expired'}, 401);
        }),
      );

      final results = await Future.wait([
        client.get<Map<String, dynamic>>('/profiles/me', requiresAuth: true),
        client.get<Map<String, dynamic>>('/notifications/unread-count', requiresAuth: true),
      ]);

      expect(refreshCalls, 1);
      expect(results[0].data?['ok'], isTrue);
      expect(results[1].data?['ok'], isTrue);
    });

    test('prevents infinite retry loops when retried request still returns 401', () async {
      var refreshCalls = 0;
      var invalidatedCalls = 0;

      final client = ApiClient(
        config: devConfig,
        accessTokenProvider: () => 'bad-token',
        onRefreshToken: () async {
          refreshCalls++;
          return 'still-bad-token';
        },
        onSessionInvalidated: () {
          invalidatedCalls++;
        },
      );

      client.setHttpClientAdapter(
        _MockHttpClientAdapter((options, _, _) async {
          return _emptyBody(401);
        }),
      );

      await expectLater(
        client.get<Map<String, dynamic>>('/profiles/me', requiresAuth: true),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(refreshCalls, 1);
      expect(invalidatedCalls, 0);
    });

    test('invokes onSessionInvalidated when refresh returns null and skips refresh on login/register/refresh routes', () async {
      var refreshCalls = 0;
      var invalidatedCalls = 0;

      final client = ApiClient(
        config: devConfig,
        accessTokenProvider: () => 'expired',
        onRefreshToken: () async {
          refreshCalls++;
          return null;
        },
        onSessionInvalidated: () {
          invalidatedCalls++;
        },
      );

      client.setHttpClientAdapter(
        _MockHttpClientAdapter((options, _, _) async {
          return _jsonBody({'message': 'Invalid email or password.'}, 401);
        }),
      );

      // Login 401 must NOT trigger token refresh.
      await expectLater(
        client.post<Map<String, dynamic>>(
          '/auth/login',
          data: {'email': 'a@b.com', 'password': 'wrongpassword'},
        ),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(refreshCalls, 0);

      // Refresh 401 must NOT trigger recursive refresh.
      await expectLater(
        client.post<Map<String, dynamic>>(
          '/auth/refresh',
          data: {'refreshToken': 'mobile.old'},
        ),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(refreshCalls, 0);

      // Authenticated endpoint 401 triggers refresh once, then invalidates session.
      await expectLater(
        client.get<Map<String, dynamic>>('/profiles/me', requiresAuth: true),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(refreshCalls, 1);
      expect(invalidatedCalls, 1);
    });

    test('maps 403, 409, 429, 500, 503 and timeouts to typed exceptions', () async {
      final client = ApiClient(config: devConfig);
      var nextStatus = 403;
      var throwTimeout = false;

      client.setHttpClientAdapter(
        _MockHttpClientAdapter((options, _, _) async {
          if (throwTimeout) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.receiveTimeout,
            );
          }
          return _jsonBody({'message': 'Status $nextStatus'}, nextStatus);
        }),
      );

      for (final (status, matcher) in [
        (403, isA<ForbiddenException>()),
        (409, isA<ConflictException>()),
        (429, isA<RateLimitException>()),
        (500, isA<ServerException>()),
        (503, isA<ServiceUnavailableException>()),
      ]) {
        nextStatus = status;
        await expectLater(
          client.get<Map<String, dynamic>>('/test'),
          throwsA(matcher),
        );
      }

      throwTimeout = true;
      await expectLater(
        client.get<Map<String, dynamic>>('/test'),
        throwsA(isA<TimeoutException>()),
      );
    });

    test('sanitized logging never exposes passwords, OTPs, tokens, or Authorization headers', () async {
      final logs = <String>[];
      final client = ApiClient(
        config: devConfig,
        accessTokenProvider: () => 'super-secret-jwt-token',
        logSink: logs.add,
      );
      client.setHttpClientAdapter(
        _MockHttpClientAdapter((options, _, _) async {
          return _jsonBody({'accessToken': 'new-secret-jwt'}, 200);
        }),
      );

      await client.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'email': 'user@example.com',
          'password': 'SuperSecretPassword123',
        },
        requiresAuth: true,
      );

      final joined = logs.join('\n');
      expect(logs, isNotEmpty);
      expect(joined, isNot(contains('SuperSecretPassword123')));
      expect(joined, isNot(contains('super-secret-jwt-token')));
      expect(joined, isNot(contains('new-secret-jwt')));
      expect(joined, isNot(contains('Authorization')));
      expect(joined, isNot(contains('Bearer')));
    });

    test('logout endpoint sends Bearer token and never triggers refresh on 401', () async {
      var refreshCalls = 0;
      var invalidatedCalls = 0;
      RequestOptions? captured;

      final client = ApiClient(
        config: devConfig,
        accessTokenProvider: () => 'expired-jwt-token',
        onRefreshToken: () async {
          refreshCalls++;
          return 'new-jwt';
        },
        onSessionInvalidated: () {
          invalidatedCalls++;
        },
      );
      client.setHttpClientAdapter(
        _MockHttpClientAdapter((options, _, _) async {
          captured = options;
          return _emptyBody(401);
        }),
      );

      await expectLater(
        client.post<void>('/auth/logout', requiresAuth: true),
        throwsA(isA<UnauthorizedException>()),
      );

      expect(captured?.headers['Authorization'], 'Bearer expired-jwt-token');
      expect(refreshCalls, 0);
      expect(invalidatedCalls, 0);
    });
  });
}
