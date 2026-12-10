import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemorySecureStorageBackend implements SecureStorageBackend {
  final Map<String, String> store = {};

  @override
  Future<void> delete({required String key}) async {
    store.remove(key);
  }

  @override
  Future<String?> read({required String key}) async {
    return store[key];
  }

  @override
  Future<void> write({required String key, required String value}) async {
    store[key] = value;
  }
}

void main() {
  group('SecureStorageService', () {
    test('saves, reads, replaces, and clears refresh token and metadata on native platforms', () async {
      final backend = _InMemorySecureStorageBackend();
      final service = SecureStorageService(
        backend: backend,
        isWebOverride: false,
      );

      expect(service.isPersistentStorageSupported, isTrue);
      expect(await service.readRefreshToken(), isNull);
      expect(await service.readSessionMetadata(), isNull);

      final expiry = DateTime.utc(2026, 12, 31, 12, 0, 0);
      final saved = await service.saveSessionCredentials(
        refreshToken: 'mobile.token-1',
        metadata: StoredSessionMetadata(
          userId: 'user-123',
          absoluteExpiresAtUtc: expiry,
        ),
      );

      expect(saved, isTrue);
      expect(await service.readRefreshToken(), 'mobile.token-1');
      final readMeta = await service.readSessionMetadata();
      expect(readMeta?.userId, 'user-123');
      expect(readMeta?.absoluteExpiresAtUtc, expiry);

      await service.replaceRefreshToken(newRefreshToken: 'mobile.token-2');
      expect(await service.readRefreshToken(), 'mobile.token-2');

      await service.deleteRefreshToken();
      expect(await service.readRefreshToken(), isNull);
      expect(await service.readSessionMetadata(), isNotNull);

      await service.clearSession();
      expect(await service.readRefreshToken(), isNull);
      expect(await service.readSessionMetadata(), isNull);
      expect(backend.store, isEmpty);
    });

    test('fails closed on Web and never persists refresh tokens to browser storage', () async {
      final backend = _InMemorySecureStorageBackend();
      final webService = SecureStorageService(
        backend: backend,
        isWebOverride: true,
      );

      expect(webService.isPersistentStorageSupported, isFalse);

      final saved = await webService.saveSessionCredentials(
        refreshToken: 'mobile.web-secret',
        metadata: const StoredSessionMetadata(userId: 'user-web'),
      );

      expect(saved, isFalse);
      expect(backend.store, isEmpty);
      expect(await webService.readRefreshToken(), isNull);
      expect(await webService.readSessionMetadata(), isNull);
    });

    test('rejects empty refresh tokens and tolerates corrupt metadata', () async {
      final backend = _InMemorySecureStorageBackend();
      final service = SecureStorageService(
        backend: backend,
        isWebOverride: false,
      );

      await expectLater(
        service.saveSessionCredentials(refreshToken: '   '),
        throwsArgumentError,
      );

      backend.store[SecureStorageService.sessionMetadataKey] = '{not-json';
      expect(await service.readSessionMetadata(), isNull);
    });
  });
}
