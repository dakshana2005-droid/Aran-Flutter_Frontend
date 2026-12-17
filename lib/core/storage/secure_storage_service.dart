import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Minimal non-secret metadata persisted alongside a mobile refresh token.
///
/// Never stores access tokens, passwords, OTPs, or reset tokens.
class StoredSessionMetadata {
  final String userId;
  final DateTime? absoluteExpiresAtUtc;

  const StoredSessionMetadata({
    required this.userId,
    this.absoluteExpiresAtUtc,
  });

  Map<String, dynamic> toJson() => {
    'userId': userId,
    if (absoluteExpiresAtUtc != null)
      'absoluteExpiresAtUtc': absoluteExpiresAtUtc!.toUtc().toIso8601String(),
  };

  static StoredSessionMetadata? fromJson(Map<String, dynamic> json) {
    final userId = json['userId'];
    if (userId is! String || userId.trim().isEmpty) {
      return null;
    }
    final rawExpiry = json['absoluteExpiresAtUtc'];
    DateTime? expiry;
    if (rawExpiry is String && rawExpiry.trim().isNotEmpty) {
      expiry = DateTime.tryParse(rawExpiry.trim())?.toUtc();
    }
    return StoredSessionMetadata(
      userId: userId.trim(),
      absoluteExpiresAtUtc: expiry,
    );
  }
}

/// Abstract key-value secure storage backend for dependency injection and testing.
abstract class SecureStorageBackend {
  Future<String?> read({required String key});
  Future<void> write({required String key, required String value});
  Future<void> delete({required String key});
}

/// Default native secure storage backend powered by `flutter_secure_storage`.
///
/// Security note on Web (`kIsWeb`):
/// `flutter_secure_storage_web` encrypts values with WebCrypto AES-GCM but
/// stores both the ciphertext and the encryption key in browser `localStorage`
/// (or `sessionStorage`), making both accessible to same-origin scripts/XSS.
/// Therefore, on Web the values are kept in `sessionStorage` only: they survive
/// a page refresh in the same tab and are cleared when the tab is closed.
class FlutterSecureStorageBackend implements SecureStorageBackend {
  final FlutterSecureStorage _storage;

  FlutterSecureStorageBackend({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
            webOptions: WebOptions(useSessionStorage: true),
          );

  @override
  Future<String?> read({required String key}) => _storage.read(key: key);

  @override
  Future<void> write({required String key, required String value}) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete({required String key}) => _storage.delete(key: key);
}

/// Secure credential persistence service for ARAN mobile sessions.
///
/// Responsibilities:
/// - Persist only the rotating `refreshToken` and minimal [StoredSessionMetadata]
///   on platforms with hardware/OS-backed secure storage.
/// - On Web, keep the session only for the browser tab (`sessionStorage`), as
///   browser storage cannot match native Keystore/Keychain guarantees.
/// - Never store passwords, OTPs, reset tokens, or JWT access tokens.
class SecureStorageService {
  static const String refreshTokenKey = 'aran_auth_refresh_token';
  static const String sessionMetadataKey = 'aran_auth_session_metadata';
  static const String guestTokenKey = 'aran_guest_session_token';
  static const String guestAgreementVersionKey = 'aran_guest_agreement_version';
  static String emergencyContactsKey(String userId) =>
      'aran_emergency_contacts_${userId.trim()}';

  final SecureStorageBackend _backend;
  final bool _allowPersistentStorage;

  /// In a real browser the session is kept in the tab's `sessionStorage`, so a
  /// page refresh does not sign the user out; closing the tab does. Passing
  /// [isWebOverride] `true` simulates Web without any storage (fail-closed).
  SecureStorageService({SecureStorageBackend? backend, bool? isWebOverride})
    : _backend = backend ?? FlutterSecureStorageBackend(),
      _allowPersistentStorage = !(isWebOverride ?? false);

  /// Whether persistent secure credential storage is supported on this platform.
  ///
  /// `true` on native platforms and in the browser (tab-scoped
  /// `sessionStorage`); `false` only when Web is simulated with
  /// `isWebOverride: true`.
  bool get isPersistentStorageSupported => _allowPersistentStorage;

  /// Reads the persisted refresh token, or `null` when absent or unsupported.
  Future<String?> readRefreshToken() async {
    if (!_allowPersistentStorage) {
      return null;
    }
    final value = await _backend.read(key: refreshTokenKey);
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    return value.trim();
  }

  /// Reads persisted non-secret session metadata, or `null` if absent/corrupt.
  Future<StoredSessionMetadata?> readSessionMetadata() async {
    if (!_allowPersistentStorage) {
      return null;
    }
    final raw = await _backend.read(key: sessionMetadataKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return StoredSessionMetadata.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  /// Saves a refresh token and optional session metadata.
  ///
  /// Returns `true` if persisted, or `false` if persistent storage is
  /// unavailable on this platform (fail-closed on Web).
  Future<bool> saveSessionCredentials({
    required String refreshToken,
    StoredSessionMetadata? metadata,
  }) async {
    final trimmedToken = refreshToken.trim();
    if (trimmedToken.isEmpty) {
      throw ArgumentError.value(
        refreshToken,
        'refreshToken',
        'Refresh token cannot be empty.',
      );
    }
    if (!_allowPersistentStorage) {
      return false;
    }

    await _backend.write(key: refreshTokenKey, value: trimmedToken);
    if (metadata != null) {
      await _backend.write(
        key: sessionMetadataKey,
        value: jsonEncode(metadata.toJson()),
      );
    }
    return true;
  }

  /// Atomically replaces a rotated refresh token (and updates metadata if given).
  ///
  /// Must be called under the caller's single-flight refresh lock so concurrent
  /// rotations never overwrite a newer token with an older one.
  Future<bool> replaceRefreshToken({
    required String newRefreshToken,
    StoredSessionMetadata? metadata,
  }) {
    return saveSessionCredentials(
      refreshToken: newRefreshToken,
      metadata: metadata,
    );
  }

  /// Deletes the stored refresh token only.
  Future<void> deleteRefreshToken() async {
    if (!_allowPersistentStorage) {
      return;
    }
    await _backend.delete(key: refreshTokenKey);
  }

  /// Clears all persisted session credentials and metadata for this session.
  Future<void> clearSession() async {
    if (!_allowPersistentStorage) {
      return;
    }
    final metadata = await readSessionMetadata();
    await Future.wait([
      _backend.delete(key: refreshTokenKey),
      _backend.delete(key: sessionMetadataKey),
      if (metadata != null)
        _backend.delete(key: emergencyContactsKey(metadata.userId)),
    ]);
  }

  Future<bool> saveEmergencyContacts({
    required String userId,
    required List<Map<String, dynamic>> contacts,
  }) async {
    if (!_allowPersistentStorage || userId.trim().isEmpty) return false;
    await _backend.write(
      key: emergencyContactsKey(userId),
      value: jsonEncode(contacts),
    );
    return true;
  }

  Future<List<Map<String, dynamic>>?> readEmergencyContacts({
    required String userId,
  }) async {
    if (!_allowPersistentStorage || userId.trim().isEmpty) return null;
    final raw = await _backend.read(key: emergencyContactsKey(userId));
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return decoded
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearEmergencyContacts({required String userId}) async {
    if (!_allowPersistentStorage || userId.trim().isEmpty) return;
    await _backend.delete(key: emergencyContactsKey(userId));
  }

  Future<String?> readGuestToken() async {
    if (!_allowPersistentStorage) return null;
    final value = await _backend.read(key: guestTokenKey);
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  Future<bool> saveGuestSession({
    required String guestToken,
    String agreementVersion = 'ARAN-GUEST-v1',
  }) async {
    if (!_allowPersistentStorage) return false;
    await _backend.write(key: guestTokenKey, value: guestToken.trim());
    await _backend.write(
      key: guestAgreementVersionKey,
      value: agreementVersion,
    );
    return true;
  }

  Future<String?> readGuestAgreementVersion() async {
    if (!_allowPersistentStorage) return null;
    return _backend.read(key: guestAgreementVersionKey);
  }

  Future<void> clearGuestSession() async {
    if (!_allowPersistentStorage) return;
    await Future.wait([
      _backend.delete(key: guestTokenKey),
      _backend.delete(key: guestAgreementVersionKey),
    ]);
  }
}
