import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/errors/app_exception.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/modules/aran/authentication/repositories/auth_repository.dart';
import 'package:aran/modules/aran/authentication/services/social_credential_source.dart';
import 'package:aran/modules/aran/authentication/services/social_sign_in_flow.dart';
import 'package:aran/modules/aran/role_management/repositories/role_application_api_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _InMemoryStorage implements SecureStorageBackend {
  final Map<String, String> data = {};

  @override
  Future<void> delete({required String key}) async => data.remove(key);

  @override
  Future<String?> read({required String key}) async => data[key];

  @override
  Future<void> write({required String key, required String value}) async =>
      data[key] = value;
}

class _MockAdapter implements HttpClientAdapter {
  _MockAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }
}

ResponseBody _json(Object body, int statusCode) => ResponseBody.fromString(
  jsonEncode(body),
  statusCode,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Map<String, Object?> _loginBody() => {
  'userId': 'u-1',
  'accessToken': 'jwt-1',
  'tokenType': 'Bearer',
  'expiresAtUtc': '2030-12-02T12:15:00Z',
  'roles': ['normal_user'],
  'refreshToken': 'mobile.r1',
  'absoluteExpiresAtUtc': '2031-01-01T12:00:00Z',
};

class _FakeSource implements SocialCredentialSource {
  Object? error;
  final List<SocialSignInProvider> asked = [];

  @override
  Future<String> obtainToken(SocialSignInProvider provider) async {
    asked.add(provider);
    if (error != null) throw error!;
    return 'sdk-token-for-${provider.apiName}';
  }
}

class _Stack {
  _Stack(Future<ResponseBody> Function(RequestOptions) handler)
    : adapter = _MockAdapter(handler) {
    session = AuthSessionService(
      secureStorage: SecureStorageService(backend: storage),
    );
    client = ApiClient(
      config: AppConfig.resolve(
        environment: AppEnvironment.development,
        apiBaseUrlOverride: 'https://localhost:7193',
      ),
      accessTokenProvider: session.getValidAccessToken,
      onRefreshToken: session.refreshSession,
      onSessionInvalidated: session.handleSessionInvalidated,
    )..setHttpClientAdapter(adapter);
    auth = AuthRepository(apiClient: client);
    session.attachRepository(auth);
  }

  final _InMemoryStorage storage = _InMemoryStorage();
  final _MockAdapter adapter;
  late final AuthSessionService session;
  late final ApiClient client;
  late final AuthRepository auth;

  Iterable<RequestOptions> get externalCalls =>
      adapter.requests.where((r) => r.path == '/auth/external');
}

void main() {
  group('AuthSessionService.loginExternal', () {
    test(
      'sends provider and token to /auth/external and starts a session',
      () async {
        final stack = _Stack((options) async {
          if (options.path == '/auth/external') return _json(_loginBody(), 200);
          return _json({'displayName': 'Google User'}, 200);
        });

        final state = await stack.session.loginExternal(
          provider: 'google',
          token: 'id-token',
        );

        expect(state.isAuthenticated, isTrue);
        expect(state.userId, 'u-1');
        expect(state.roles, ['normal_user']);
        final call = stack.externalCalls.single;
        expect(call.method, 'POST');
        expect(call.data, {'provider': 'google', 'token': 'id-token'});
        // Same session storage as password login.
        expect(
          stack.storage.data.values.any((v) => v.contains('mobile.r1')),
          isTrue,
        );
      },
    );

    test(
      'a 409 keeps the user signed out and carries the server message',
      () async {
        final stack = _Stack(
          (options) async => _json({
            'message': 'An account with this email already exists. Please log in with your email and password.',
          }, 409),
        );

        await expectLater(
          stack.session.loginExternal(provider: 'facebook', token: 't'),
          throwsA(
            isA<ConflictException>().having(
              (e) => e.message,
              'message',
              contains('log in with your email and password'),
            ),
          ),
        );
        expect(stack.session.state.isAuthenticated, isFalse);
      },
    );

    test('a response without a refresh token is rejected', () async {
      final stack = _Stack(
        (options) async =>
            _json({..._loginBody()}..remove('refreshToken'), 200),
      );
      final state = await stack.session.loginExternal(
        provider: 'google',
        token: 't',
      );
      expect(state.isAuthenticated, isFalse);
    });

    test('password login still works after the refactor', () async {
      final stack = _Stack(
        (options) async => options.path == '/auth/login'
            ? _json(_loginBody(), 200)
            : _json({'displayName': 'A'}, 200),
      );
      final state = await stack.session.login(
        email: 'a@b.co',
        password: 'Password1!',
      );
      expect(state.isAuthenticated, isTrue);
      expect(stack.externalCalls, isEmpty);
    });
  });

  group('signInWithSocialProvider', () {
    Future<(_Stack, _FakeSource)> pump(
      WidgetTester tester, {
      required Future<ResponseBody> Function(RequestOptions) handler,
      Object? sourceError,
      SocialSignInProvider provider = SocialSignInProvider.google,
      List<bool>? result,
    }) async {
      final stack = _Stack(handler);
      final source = _FakeSource()..error = sourceError;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    final ok = await signInWithSocialProvider(
                      context,
                      provider,
                    );
                    result?.add(ok);
                  },
                  child: const Text('go'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.aranHome,
            builder: (_, _) => const Text('HOME SCREEN'),
          ),
          GoRoute(
            path: AppRoutes.verificationPending,
            builder: (_, _) => const Text('PENDING SCREEN'),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            socialCredentialSourceProvider.overrideWithValue(source),
            authSessionServiceProvider.overrideWithValue(stack.session),
            authRepositoryProvider.overrideWithValue(stack.auth),
            roleApplicationApiRepositoryProvider.overrideWithValue(
              RoleApplicationApiRepository(apiClient: stack.client),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      return (stack, source);
    }

    Future<ResponseBody> ok(RequestOptions o, {Object? status}) async {
      if (o.path == '/auth/external') return _json(_loginBody(), 200);
      if (o.path == '/role-applications/provider-status') {
        return _json(status ?? {'providerAccessEnabled': false}, 200);
      }
      return _json({'displayName': 'A'}, 200);
    }

    testWidgets('signs in with the SDK token and opens the home screen', (
      tester,
    ) async {
      final result = <bool>[];
      final (stack, source) = await pump(tester, handler: ok, result: result);

      expect(source.asked, [SocialSignInProvider.google]);
      expect(stack.externalCalls.single.data, {
        'provider': 'google',
        'token': 'sdk-token-for-google',
      });
      expect(find.text('HOME SCREEN'), findsOneWidget);
      expect(result, [true]);
    });

    testWidgets('Facebook uses the facebook provider name', (tester) async {
      final (stack, _) = await pump(
        tester,
        handler: ok,
        provider: SocialSignInProvider.facebook,
      );
      expect(stack.externalCalls.single.data['provider'], 'facebook');
    });

    testWidgets('a pending provider application goes to verification pending', (
      tester,
    ) async {
      await pump(
        tester,
        handler: (o) => ok(
          o,
          status: {
            'applicationId': 'a-1',
            'applicationStatus': 'Pending',
            'providerAccessEnabled': false,
          },
        ),
      );
      expect(find.text('PENDING SCREEN'), findsOneWidget);
      expect(find.text('HOME SCREEN'), findsNothing);
    });

    testWidgets('an approved provider with access goes to home', (
      tester,
    ) async {
      await pump(
        tester,
        handler: (o) => ok(
          o,
          status: {
            'applicationId': 'a-1',
            'applicationStatus': 'Approved',
            'providerAccessEnabled': true,
          },
        ),
      );
      expect(find.text('HOME SCREEN'), findsOneWidget);
    });

    testWidgets('a failing status lookup still lets a normal user in', (
      tester,
    ) async {
      await pump(
        tester,
        handler: (o) async => o.path == '/role-applications/provider-status'
            ? _json({'message': 'x'}, 500)
            : ok(o),
      );
      expect(find.text('HOME SCREEN'), findsOneWidget);
    });

    testWidgets(
      'cancelling the Google window does nothing and shows no error',
      (tester) async {
        final result = <bool>[];
        final (stack, _) = await pump(
          tester,
          handler: ok,
          sourceError: const SocialSignInCancelled(),
          result: result,
        );
        expect(stack.externalCalls, isEmpty);
        expect(find.byType(SnackBar), findsNothing);
        expect(find.text('HOME SCREEN'), findsNothing);
        expect(result, [false]);
      },
    );

    testWidgets('a provider that is not set up says so', (tester) async {
      await pump(
        tester,
        handler: ok,
        provider: SocialSignInProvider.facebook,
        sourceError: const SocialSignInNotConfigured(
          SocialSignInProvider.facebook,
        ),
      );
      expect(find.text('Facebook sign-in is not set up yet.'), findsOneWidget);
    });

    testWidgets('an SDK failure shows a retry message', (tester) async {
      await pump(
        tester,
        handler: ok,
        sourceError: const SocialSignInFailed(SocialSignInProvider.google),
      );
      expect(
        find.text('Google sign-in failed. Please try again.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'a server rejection shows the server message and stays on the screen',
      (tester) async {
        await pump(
          tester,
          handler: (o) async => _json({
            'message': 'An account with this email already exists. Please log in with your email and password.',
          }, 409),
        );
        expect(find.textContaining('already exists'), findsOneWidget);
        expect(find.text('HOME SCREEN'), findsNothing);
      },
    );

    testWidgets('without the app scope it explains instead of crashing', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => signInWithSocialProvider(
                  context,
                  SocialSignInProvider.google,
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.textContaining('not available here'), findsOneWidget);
    });
  });
}
