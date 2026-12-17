import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/aran/authentication/repositories/auth_repository.dart';

class _MemoryBackend implements SecureStorageBackend {
  final Map<String, String> store = {};

  @override
  Future<void> delete({required String key}) async => store.remove(key);

  @override
  Future<String?> read({required String key}) async => store[key];

  @override
  Future<void> write({required String key, required String value}) async =>
      store[key] = value;
}

class _SlowRefreshRepository extends AuthRepository {
  _SlowRefreshRepository(ApiClient client) : super(apiClient: client);

  final Completer<LoginResponse> refreshed = Completer<LoginResponse>();

  @override
  Future<LoginResponse> refresh({
    required String refreshToken,
    CancelToken? cancelToken,
  }) => refreshed.future;

  @override
  Future<UserProfile> getMyProfile({CancelToken? cancelToken}) async =>
      throw StateError('profile not needed');
}

void main() {
  testWidgets(
    'a refresh while signed in returns to the same page after the session is restored',
    (tester) async {
      final backend = _MemoryBackend();
      final storage = SecureStorageService(backend: backend);
      await storage.saveSessionCredentials(
        refreshToken: 'saved-refresh-token',
        metadata: const StoredSessionMetadata(userId: 'user-1'),
      );

      final session = AuthSessionService(secureStorage: storage);
      final repository = _SlowRefreshRepository(
        ApiClient(config: AppConfig.resolve()),
      );
      session.attachRepository(repository);
      addTearDown(session.dispose);

      final router = createRouter(
        initialLocation: AppRoutes.aranHome,
        authSessionService: session,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(child: MaterialApp.router(routerConfig: router)),
      );
      unawaited(session.restoreSession());
      await tester.pump();

      // While restoring, the protected page is not shown.
      expect(router.routerDelegate.currentConfiguration.uri.path,
          AppRoutes.login);

      repository.refreshed.complete(
        LoginResponse(
          userId: 'user-1',
          accessToken: 'access',
          tokenType: 'Bearer',
          expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
          roles: const ['Customer'],
          refreshToken: 'rotated-refresh-token',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(session.state.isAuthenticated, isTrue);
      expect(router.routerDelegate.currentConfiguration.uri.path,
          AppRoutes.aranHome);
    },
  );
}
